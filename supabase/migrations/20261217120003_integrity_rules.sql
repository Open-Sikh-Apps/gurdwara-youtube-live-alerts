-- Rules that a column or check constraint can't hold (docs/logical-data-model.md,
-- "Integrity rules").

-- Every new sign-in, anonymous included, gets its ACCOUNT and USER rows. The app can
-- pass the phone's language as sign-up metadata ({"language": "pa"}); a language the app
-- doesn't have becomes English (FR-16).
create function private.create_account()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.account (account_id, language)
  values (
    new.id,
    case when new.raw_user_meta_data ->> 'language' = any (enum_range(null::public.app_language)::text[])
      then (new.raw_user_meta_data ->> 'language')::public.app_language
      else 'en'
    end
  );
  insert into public.app_user (account_id) values (new.id);
  return null;
end
$$;

create trigger create_account after insert on auth.users
  for each row execute function private.create_account();

-- Every account is a USER, so its USER row is deleted only together with the account.
create function private.keep_user_row()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select from public.account where account_id = old.account_id) then
    raise exception 'every_account_is_a_user' using errcode = 'check_violation',
      detail = 'A USER row is deleted only with its account';
  end if;
  return old;
end
$$;

create trigger keep_user_row before delete on public.app_user
  for each row execute function private.keep_user_row();

-- Admin rights are only for a registered account.
create function private.check_admin_is_registered()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select from auth.users where id = new.account_id and is_anonymous) then
    raise exception 'admin_needs_registered_account' using errcode = 'check_violation',
      detail = 'Only a registered account can be an admin';
  end if;
  return new;
end
$$;

create trigger check_admin_is_registered before insert or update on public.admin
  for each row execute function private.check_admin_is_registered();

-- Only a registered account can send a suggestion (FR-14). A suggestion never moves to
-- another account, so only an insert is checked.
create function private.check_suggester_is_registered()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select from auth.users where id = new.account_id and is_anonymous) then
    raise exception 'suggestion_needs_registered_account' using errcode = 'check_violation',
      detail = 'Only a registered account can suggest a channel (FR-14)';
  end if;
  return new;
end
$$;

create trigger check_suggester_is_registered before insert on public.suggestion
  for each row execute function private.check_suggester_is_registered();

-- NFR-27: at most 200 saved channels per account. Locking the app_user row makes two
-- saves at the same moment wait for each other, so together they can't pass the limit.
create function private.limit_saved_channels()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  perform from public.app_user where account_id = new.account_id for no key update;
  -- Already saved: an upsert that only changes the bell.
  if exists (
    select from public.saved_channel
    where account_id = new.account_id and channel_id = new.channel_id
  ) then
    return new;
  end if;
  if (select count(*) from public.saved_channel where account_id = new.account_id) >= 200 then
    raise exception 'saved_channel_limit' using errcode = 'P0001', detail = 'At most 200 saved channels (NFR-27)';
  end if;
  return new;
end
$$;

create trigger limit_saved_channels_insert before insert on public.saved_channel
  for each row execute function private.limit_saved_channels();
create trigger limit_saved_channels_move before update of account_id on public.saved_channel
  for each row when (old.account_id <> new.account_id)
  execute function private.limit_saved_channels();

-- Only an active channel can be saved; one already saved stays when its channel is removed
-- (FR-11). An upsert that only changes the bell inserts nothing, so it isn't checked.
create function private.check_saved_channel_is_active()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (
    select from public.channel where channel_id = new.channel_id and status = 'active'
  ) then
    raise exception 'saved_channel_not_active' using errcode = 'check_violation',
      detail = 'Only an active channel can be saved (FR-11)';
  end if;
  return null;
end
$$;

create trigger check_saved_channel_is_active after insert on public.saved_channel
  for each row execute function private.check_saved_channel_is_active();

-- NFR-27: at most 5 suggestions per account in any 24 hours. One for a channel that is
-- already active is never saved (FR-14), so every row counts.
create function private.limit_suggestions()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  perform from public.app_user where account_id = new.account_id for no key update;
  if (
    select count(*) from public.suggestion
    where account_id = new.account_id
      and submitted_at > now() - interval '24 hours'
  ) >= 5 then
    raise exception 'suggestion_limit' using errcode = 'P0001', detail = 'At most 5 suggestions in 24 hours (NFR-27)';
  end if;
  return new;
end
$$;

create trigger limit_suggestions before insert on public.suggestion
  for each row execute function private.limit_suggestions();

-- The checks below run at commit, so one transaction can add a Gurdwara record, its
-- details and its channel in any order.

-- A Gurdwara record always has at least one channel (FR-37). Locking its row makes two
-- transactions that each unlink a channel wait for each other, so together they can't
-- leave it with none.
create function private.check_gurdwara_has_channel()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  -- An insert is a new Gurdwara record; otherwise a channel left the old one.
  checked_id int := case when tg_op = 'INSERT' then new.gurdwara_id else old.gurdwara_id end;
begin
  perform from public.gurdwara where gurdwara_id = checked_id for no key update;
  if exists (select from public.gurdwara where gurdwara_id = checked_id)
    and not exists (select from public.channel where gurdwara_id = checked_id) then
    raise exception 'Gurdwara record % has no channel', checked_id using errcode = 'check_violation';
  end if;
  return null;
end
$$;

create constraint trigger gurdwara_has_channel after insert on public.gurdwara
  deferrable initially deferred
  for each row execute function private.check_gurdwara_has_channel();
-- Channels are never deleted (never_delete below), so only an unlink is checked.
create constraint trigger gurdwara_keeps_channel after update of gurdwara_id on public.channel
  deferrable initially deferred
  for each row when (old.gurdwara_id is not null)
  execute function private.check_gurdwara_has_channel();

-- Every Gurdwara record has its details in English.
create function private.check_gurdwara_has_english()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  checked_id int := case when tg_op = 'INSERT' then new.gurdwara_id else old.gurdwara_id end;
begin
  if exists (select from public.gurdwara where gurdwara_id = checked_id)
    and not exists (
      select from public.gurdwara_details where gurdwara_id = checked_id and language = 'en'
    ) then
    raise exception 'Gurdwara record % has no English details', checked_id using errcode = 'check_violation';
  end if;
  return null;
end
$$;

create constraint trigger gurdwara_has_english after insert on public.gurdwara
  deferrable initially deferred
  for each row execute function private.check_gurdwara_has_english();
create constraint trigger gurdwara_keeps_english after update or delete on public.gurdwara_details
  deferrable initially deferred
  for each row when (old.language = 'en')
  execute function private.check_gurdwara_has_english();

-- Every place has its details in English.
create function private.check_place_has_english()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  checked_id int := case when tg_op = 'INSERT' then new.place_id else old.place_id end;
begin
  if exists (select from public.place where place_id = checked_id)
    and not exists (
      select from public.place_details where place_id = checked_id and language = 'en'
    ) then
    raise exception 'Place % has no English details', checked_id using errcode = 'check_violation';
  end if;
  return null;
end
$$;

create constraint trigger place_has_english after insert on public.place
  deferrable initially deferred
  for each row execute function private.check_place_has_english();
create constraint trigger place_keeps_english after update or delete on public.place_details
  deferrable initially deferred
  for each row when (old.language = 'en')
  execute function private.check_place_has_english();

-- Every channel has a display name in English (FR-19): it is the channel's name in our own
-- records, whatever happens to its YouTube data.
create function private.check_channel_has_english_name()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  checked_id int := case when tg_op = 'INSERT' then new.channel_id else old.channel_id end;
begin
  -- Channels are never deleted (never_delete below), so the channel is still there.
  if not exists (
    select from public.channel_display_name where channel_id = checked_id and language = 'en'
  ) then
    raise exception 'channel_needs_english_name' using errcode = 'check_violation',
      detail = format('Channel %s has no English display name (FR-19)', checked_id);
  end if;
  return null;
end
$$;

create constraint trigger channel_has_english_name after insert on public.channel
  deferrable initially deferred
  for each row execute function private.check_channel_has_english_name();
create constraint trigger channel_keeps_english_name after update or delete on public.channel_display_name
  deferrable initially deferred
  for each row when (old.language = 'en')
  execute function private.check_channel_has_english_name();

-- Only an active channel has streams (FR-37). Removing a channel deletes its streams, and a
-- late ping can't add one. The two wait for each other when they happen at the same moment,
-- so no stream is left behind: the update that removes the channel locks its row, and adding
-- a stream locks the same row with "for share" below.
create function private.delete_streams_of_removed_channel()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.stream where channel_id = new.channel_id;
  return null;
end
$$;

create trigger delete_streams_of_removed_channel after update of status on public.channel
  for each row when (new.status = 'removed')
  execute function private.delete_streams_of_removed_channel();

create function private.check_stream_channel_is_active()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  perform from public.channel
  where channel_id = new.channel_id and status = 'active'
  for share;
  if not found then
    raise exception 'stream_channel_not_active' using errcode = 'check_violation',
      detail = 'Only an active channel has streams (FR-37)';
  end if;
  return new;
end
$$;

create trigger check_stream_channel_is_active before insert or update of channel_id on public.stream
  for each row execute function private.check_stream_channel_is_active();

-- Admin actions and notifications are never edited, except that a link is emptied when
-- the row it points to is deleted. The trigger's arguments name the links.
create function private.only_empty_links()
returns trigger language plpgsql set search_path = ''
as $$
declare
  link text;
begin
  if to_jsonb(new) - tg_argv <> to_jsonb(old) - tg_argv then
    raise exception 'Rows of % are never edited', tg_table_name using errcode = 'check_violation';
  end if;
  foreach link in array tg_argv loop
    if to_jsonb(new) -> link not in ('null'::jsonb, to_jsonb(old) -> link) then
      raise exception 'Links of % can only be emptied', tg_table_name using errcode = 'check_violation';
    end if;
  end loop;
  return new;
end
$$;

create trigger only_empty_links before update on public.admin_action
  for each row execute function private.only_empty_links('admin_id', 'gurdwara_id');
create trigger only_empty_links before update on public.notification
  for each row execute function private.only_empty_links('account_id', 'video_id', 'suggestion_id');

-- Checks allow these links to be empty, because deleting the row they point to empties
-- them, but a new row always has them. The other notifications have no such rule: an
-- account can be deleted while its alert is being sent, and the send is still logged.
-- The trigger's arguments are the error's name and detail.
create function private.refuse_row()
returns trigger language plpgsql set search_path = ''
as $$
begin
  raise exception '%', tg_argv[0] using errcode = 'check_violation', detail = tg_argv[1];
end
$$;

create trigger go_live_needs_stream after insert on public.notification
  for each row when (new.type = 'go_live' and new.video_id is null)
  execute function private.refuse_row('go_live_needs_stream', 'A new go-live notification links its stream');
create trigger gurdwara_action_needs_record after insert on public.admin_action
  for each row when (new.action_type in ('add_gurdwara_record', 'edit_gurdwara_record') and new.gurdwara_id is null)
  execute function private.refuse_row('gurdwara_action_needs_record', 'Adding or editing a Gurdwara record links that record');

create function private.never_delete()
returns trigger language plpgsql set search_path = ''
as $$
begin
  raise exception 'Rows of % are never deleted', tg_table_name using errcode = 'check_violation';
end
$$;

create trigger never_delete before delete on public.admin_action
  for each row execute function private.never_delete();
create trigger never_delete before delete on public.channel
  for each row execute function private.never_delete();
