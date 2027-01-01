-- Indexes beyond the primary keys and unique columns.

-- Foreign keys, which Postgres doesn't index by itself. One that can be empty
-- indexes only the rows that have it.
create index on public.app_user (place_id) where place_id is not null;
create index on public.client (account_id);
create index on public.gurdwara (place_id);
create index on public.channel (gurdwara_id) where gurdwara_id is not null;
create index on public.saved_channel (channel_id);
create index on public.stream (channel_id);
create index on public.suggestion (account_id, submitted_at); -- also the daily limit
create index on public.suggestion (channel_id) where channel_id is not null;
create index on public.suggestion (action_id) where action_id is not null;
create index on public.admin_action (admin_id) where admin_id is not null;
create index on public.admin_action (channel_id) where channel_id is not null;
create index on public.admin_action (gurdwara_id) where gurdwara_id is not null;
create index on public.notification (account_id) where account_id is not null;
create index on public.notification (video_id) where video_id is not null;
create index on public.notification (suggestion_id) where suggestion_id is not null;
create index on public.notification (channel_id) where channel_id is not null;

-- An account has at most one pending suggestion per channel (FR-14). Starting with
-- channel_key, it also finds a whole pending group (FR-20).
create unique index suggestion_one_pending_per_channel
  on public.suggestion (channel_key, account_id) where review_status = 'pending';

-- checkStreams: what is due now, what is live, and the upcoming streams checked longest ago.
create index stream_due on public.stream (next_check_at) where next_check_at is not null;
create index stream_live on public.stream (channel_id)
  where actual_start is not null and actual_end is null and stop_reason is null;
create index stream_upcoming on public.stream (last_checked_at nulls first)
  where actual_start is null and stop_reason is null;

-- The logs, newest first, and their cleanup.
create index on public.admin_action (performed_at);
create index on public.notification (sent_at);

-- Distances and the nearest place, through private.map_point().
create index place_map_point on public.place
  using gist (private.map_point(latitude, longitude));
create index gurdwara_map_point on public.gurdwara
  using gist (private.map_point(latitude, longitude));

-- Search that allows for spelling mistakes (FR-3, FR-13).
create index place_details_search on public.place_details
  using gin (place_name extensions.gin_trgm_ops);
create index place_details_region_search on public.place_details
  using gin (region extensions.gin_trgm_ops) where region is not null;
create index place_details_country_search on public.place_details
  using gin (country extensions.gin_trgm_ops);
create index gurdwara_details_search on public.gurdwara_details
  using gin (gurdwara_name extensions.gin_trgm_ops);
create index channel_display_name_search on public.channel_display_name
  using gin (name extensions.gin_trgm_ops);
create index channel_title_search on public.channel
  using gin (youtube_title extensions.gin_trgm_ops);
