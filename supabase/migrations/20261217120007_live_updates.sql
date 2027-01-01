-- Live updates on screen over Supabase Realtime Broadcast (docs/implementation-notes.md,
-- "Live updates on screen"). checkStreams sends live-status changes itself, so STREAM
-- has no trigger here.

-- Any signed-in account can listen to `live`, and only the account itself to its
-- `user:<Account ID>` topic. With no insert policy, apps can listen but never send.
create policy "Listen to live and own topic" on realtime.messages for select to authenticated
  using (
    extension = 'broadcast'
    and (select realtime.topic()) in ('live', 'user:' || (select auth.uid())::text)
  );

-- Admin edits to channel, channel_display_name, gurdwara and gurdwara_details. Everyone
-- can read these tables, so the whole row is sent. The event is the table's name.
create function private.send_live_update()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  perform realtime.send(
    jsonb_build_object(
      'operation', lower(tg_op),
      'record', case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end
    ),
    tg_table_name, 'live', true
  );
  return null;
end
$$;

-- The account's own changes to saved_channel, app_user and account, for its other devices.
-- The location itself is left out and only `location_changed` is sent, because Realtime
-- keeps messages for a few days (NFR-31).
create function private.send_account_update()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  location_fields constant text[] := array['gps_latitude', 'gps_longitude', 'place_id'];
  record jsonb := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  payload jsonb;
begin
  -- Rows deleted together with their account need no message each. The server function
  -- that deletes the account sends one message itself (docs/implementation-notes.md,
  -- "Deleting an account").
  if not exists (
    select from public.account where account_id = (record ->> 'account_id')::uuid
  ) then
    return null;
  end if;
  payload := jsonb_build_object('operation', lower(tg_op), 'record', record - location_fields);
  if tg_table_name = 'app_user' then
    payload := payload || jsonb_build_object(
      'location_changed',
      (old.gps_latitude, old.gps_longitude, old.place_id)
        is distinct from (new.gps_latitude, new.gps_longitude, new.place_id)
    );
  end if;
  perform realtime.send(payload, tg_table_name, 'user:' || (record ->> 'account_id'), true);
  return null;
end
$$;

revoke all on function private.send_live_update(), private.send_account_update() from public;

-- Updates that change nothing send nothing. Neither does a refresh from YouTube that finds
-- nothing new: it only moves youtube_refreshed_at.
create trigger live_update after insert or delete on public.channel
  for each row execute function private.send_live_update();
create trigger live_update_changed after update on public.channel
  for each row when (
    to_jsonb(old) - 'youtube_refreshed_at' is distinct from to_jsonb(new) - 'youtube_refreshed_at'
  ) execute function private.send_live_update();
create trigger live_update after insert or delete on public.channel_display_name
  for each row execute function private.send_live_update();
create trigger live_update_changed after update on public.channel_display_name
  for each row when (old.* is distinct from new.*) execute function private.send_live_update();
create trigger live_update after insert or delete on public.gurdwara
  for each row execute function private.send_live_update();
create trigger live_update_changed after update on public.gurdwara
  for each row when (old.* is distinct from new.*) execute function private.send_live_update();
create trigger live_update after insert or delete on public.gurdwara_details
  for each row execute function private.send_live_update();
create trigger live_update_changed after update on public.gurdwara_details
  for each row when (old.* is distinct from new.*) execute function private.send_live_update();

create trigger account_update after insert or delete on public.saved_channel
  for each row execute function private.send_account_update();
create trigger account_update_changed after update on public.saved_channel
  for each row when (old.* is distinct from new.*) execute function private.send_account_update();
create trigger account_update_changed after update on public.app_user
  for each row when (old.* is distinct from new.*) execute function private.send_account_update();
create trigger account_update_changed after update on public.account
  for each row when (old.* is distinct from new.*) execute function private.send_account_update();
