-- Who can read and change what (NFR-14). Every device signs in, anonymously at first
-- (FR-1), so the app always uses the authenticated role and the anon role gets nothing.
-- Edge Functions use service_role, which skips row-level security but still needs grants.

revoke all on all tables in schema public from anon, authenticated, service_role;
revoke all on all functions in schema private from public;
grant usage on schema private to authenticated, service_role;
grant execute on function private.map_point(numeric, numeric) to authenticated, service_role;

create function private.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select from public.admin where account_id = (select auth.uid()))
$$;
revoke all on function private.is_admin() from public;
grant execute on function private.is_admin() to authenticated;

alter table public.account enable row level security;
alter table public.app_user enable row level security;
alter table public.admin enable row level security;
alter table public.client enable row level security;
alter table public.place enable row level security;
alter table public.place_details enable row level security;
alter table public.gurdwara enable row level security;
alter table public.gurdwara_details enable row level security;
alter table public.channel enable row level security;
alter table public.channel_display_name enable row level security;
alter table public.websub_subscription enable row level security;
alter table public.saved_channel enable row level security;
alter table public.stream enable row level security;
alter table public.admin_action enable row level security;
alter table public.suggestion enable row level security;
alter table public.notification enable row level security;
alter table public.youtube_quota_usage enable row level security;

-- The user's own rows ------------------------------------------------------------------

grant select, update (language) on public.account to authenticated;
create policy "Read own account" on public.account for select to authenticated
  using (account_id = (select auth.uid()));
create policy "Change own language" on public.account for update to authenticated
  using (account_id = (select auth.uid()))
  with check (account_id = (select auth.uid()));

-- Nobody else reads a user's location, admins included (NFR-31).
grant select, update (gps_latitude, gps_longitude, search_radius, place_id)
  on public.app_user to authenticated;
create policy "Read own settings" on public.app_user for select to authenticated
  using (account_id = (select auth.uid()));
create policy "Change own settings" on public.app_user for update to authenticated
  using (account_id = (select auth.uid()))
  with check (account_id = (select auth.uid()));

-- Lets the app know whether to show the admin screens.
grant select on public.admin to authenticated;
create policy "Read own admin row" on public.admin for select to authenticated
  using (account_id = (select auth.uid()));

-- A device adds itself. Its Push_ID is set and cleared by the server, together with its
-- FCM topics.
grant select, insert (client_id, platform, account_id) on public.client to authenticated;
create policy "Read own devices" on public.client for select to authenticated
  using (account_id = (select auth.uid()));
create policy "Add own device" on public.client for insert to authenticated
  with check (account_id = (select auth.uid()));

grant select, insert (account_id, channel_id, notify), update (notify), delete
  on public.saved_channel to authenticated;
create policy "Read own saved channels" on public.saved_channel for select to authenticated
  using (account_id = (select auth.uid()));
create policy "Save an active channel" on public.saved_channel for insert to authenticated
  with check (
    account_id = (select auth.uid())
    and exists (
      select from public.channel c
      where c.channel_id = saved_channel.channel_id and c.status = 'active'
    )
  );
create policy "Change own bells" on public.saved_channel for update to authenticated
  using (account_id = (select auth.uid()))
  with check (account_id = (select auth.uid()));
create policy "Unsave own channels" on public.saved_channel for delete to authenticated
  using (account_id = (select auth.uid()));

-- The community list, read by everyone ---------------------------------------------------

grant select on public.place, public.place_details, public.gurdwara, public.gurdwara_details,
  public.channel, public.channel_display_name to authenticated;
create policy "Everyone reads places" on public.place for select to authenticated using (true);
create policy "Everyone reads place details" on public.place_details for select to authenticated using (true);
create policy "Everyone reads Gurdwara records" on public.gurdwara for select to authenticated using (true);
create policy "Everyone reads Gurdwara details" on public.gurdwara_details for select to authenticated using (true);
-- Removed channels too: saved lists show them as no longer tracked (FR-11).
create policy "Everyone reads channels" on public.channel for select to authenticated using (true);
create policy "Everyone reads display names" on public.channel_display_name for select to authenticated using (true);

-- The check schedule and Notified_At stay on the server, and so do ordinary uploads.
grant select (video_id, title, stop_reason, scheduled_start, actual_start, actual_end, channel_id)
  on public.stream to authenticated;
create policy "Everyone reads live streams" on public.stream for select to authenticated
  using (stop_reason is distinct from 'not_live');

-- Suggestions and logs --------------------------------------------------------------------
-- Sending a suggestion and every admin change go through server functions, so the app has
-- no insert or update here.

grant select on public.suggestion, public.admin_action, public.notification to authenticated;
create policy "Read own suggestions, admins all" on public.suggestion for select to authenticated
  using (account_id = (select auth.uid()) or (select private.is_admin()));
create policy "Admins read the activity log" on public.admin_action for select to authenticated
  using ((select private.is_admin()));
create policy "Admins read the notification log" on public.notification for select to authenticated
  using ((select private.is_admin()));

grant select on public.user_location, public.stream_with_state, public.channel_live
  to authenticated, service_role;

-- The server --------------------------------------------------------------------------------

grant select, insert, update, delete on
  public.account, public.app_user, public.client, public.place, public.place_details,
  public.gurdwara, public.gurdwara_details, public.channel_display_name,
  public.websub_subscription, public.saved_channel, public.stream, public.suggestion,
  public.youtube_quota_usage
  to service_role;
grant select, insert, update on public.channel to service_role; -- never deleted
grant select, insert on public.admin_action to service_role;
grant select, insert, delete on public.notification to service_role;
grant select on public.admin to service_role; -- only the owner adds admins, in the dashboard
