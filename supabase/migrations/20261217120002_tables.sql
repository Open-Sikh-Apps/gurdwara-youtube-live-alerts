-- The 16 tables of docs/logical-data-model.md, and the YouTube quota counter.
-- Every foreign key says what deleting its parent row does: cascade, set null, or
-- restrict (refused while this row points to it).
-- USER is a reserved word in Postgres, so its table is app_user.

create table public.account (
  account_id uuid primary key references auth.users (id) on delete cascade,
  language public.app_language not null default 'en'
);

create table public.place (
  place_id int primary key, -- GeoNames ID
  latitude public.latitude not null,
  longitude public.longitude not null,
  population int not null check (population >= 0)
);

create table public.place_details (
  place_id int not null references public.place on delete cascade,
  language public.app_language not null,
  place_name text not null,
  region text,
  country text not null,
  primary key (place_id, language)
);

create table public.app_user (
  account_id uuid primary key references public.account on delete cascade,
  gps_latitude public.gps_latitude,
  gps_longitude public.gps_longitude,
  search_radius smallint not null default 25 check (search_radius in (10, 25, 50)), -- km
  place_id int references public.place on delete restrict,
  constraint app_user_gps_set_together check (
    case
      when gps_latitude is null then
        gps_longitude is null      -- no latitude: no longitude either
      when gps_latitude is not null then
        gps_longitude is not null  -- a latitude: needs a longitude
      else false
    end
  ),
  constraint app_user_gps_or_place check (
    case
      when gps_latitude is not null then
        place_id is null  -- a GPS point and a place are never both set
      else true
    end
  )
);

-- An account with admin rights can't be deleted (FR-34).
create table public.admin (
  account_id uuid primary key references public.account on delete restrict
);

create table public.client (
  client_id uuid primary key, -- made by the app
  push_id text not null unique check (push_id <> ''),
  registered_at timestamptz not null default now(),
  platform public.client_platform not null,
  account_id uuid not null references public.account on delete cascade
);

create table public.gurdwara (
  gurdwara_id int generated always as identity primary key,
  latitude public.latitude not null,
  longitude public.longitude not null,
  place_id int not null references public.place on delete restrict
);

create table public.gurdwara_details (
  gurdwara_id int not null references public.gurdwara on delete cascade,
  language public.app_language not null,
  gurdwara_name public.gurdwara_name not null,
  street_address public.street_address not null,
  primary key (gurdwara_id, language)
);

-- The channel is our own record, with our own ID, so it can outlive its YouTube data. That
-- data may be kept only while it is refreshed (docs/live-status-checking.md, "Refreshing
-- and deleting YouTube data").
create table public.channel (
  channel_id int generated always as identity primary key,
  youtube_channel_id public.youtube_channel_id unique,
  youtube_title text,
  youtube_handle public.youtube_handle, -- not unique: an old copy can match another channel's new one
  logo_url text check (logo_url like 'https://%'),
  youtube_refreshed_at timestamptz default now(), -- when YouTube last returned the channel
  status public.channel_status not null default 'active',
  gurdwara_id int references public.gurdwara on delete restrict,
  constraint channel_youtube_data_matches_status check (
    case
      when status = 'active' then
        youtube_channel_id is not null and youtube_title is not null and youtube_handle is not null
        and logo_url is not null and youtube_refreshed_at is not null
      when status = 'removed' and youtube_channel_id is not null then
        youtube_title is not null and youtube_handle is not null  -- still refreshed: has all of it
        and logo_url is not null and youtube_refreshed_at is not null
      when status = 'removed' and youtube_channel_id is null then
        youtube_title is null and youtube_handle is null          -- deleted: none of it is left
        and logo_url is null and youtube_refreshed_at is null
      else false
    end
  )
);

create table public.channel_display_name (
  channel_id int not null references public.channel on delete restrict,
  language public.app_language not null,
  name varchar(100) not null check (name <> ''),
  primary key (channel_id, language)
);

-- Server only.
create table public.websub_subscription (
  channel_id int primary key references public.channel on delete restrict,
  lease_expiry timestamptz,
  status public.websub_status not null default 'pending',
  constraint websub_active_has_lease check (
    case
      when status = 'active' then
        lease_expiry is not null
      else true
    end
  )
);

create table public.saved_channel (
  account_id uuid not null references public.app_user on delete cascade,
  channel_id int not null references public.channel on delete restrict,
  notify boolean not null default false,
  saved_at timestamptz not null default now(),
  primary key (account_id, channel_id)
);

create table public.stream (
  video_id public.youtube_video_id primary key,
  title text not null,
  stop_reason public.stream_stop_reason,
  notified_at timestamptz,
  scheduled_start timestamptz,
  actual_start timestamptz,
  actual_end timestamptz,
  priority smallint not null default 1 check (priority between 1 and 5),
  next_check_at timestamptz default now(),
  last_checked_at timestamptz,
  channel_id int not null references public.channel on delete restrict,
  constraint stream_end_after_start check (
    case
      when actual_end is not null then
        actual_start is not null and actual_end >= actual_start  -- ended: it started, and earlier
      else true
    end
  ),
  -- A stream still being watched always has a next check, so none is forgotten (NFR-8).
  constraint stream_next_check_while_watched check (
    case
      when stop_reason is null and actual_end is null then
        next_check_at is not null  -- still watched: always has a next check
      when stop_reason is not null or actual_end is not null then
        next_check_at is null      -- ended or stopped: never checked again
      else false
    end
  ),
  -- The daily cleanup counts its 29 days from the last check.
  constraint stream_finished_was_checked check (
    case
      when next_check_at is null then
        last_checked_at is not null  -- finished: it was checked at least once
      else true
    end
  )
);

create table public.admin_action (
  action_id bigint generated always as identity primary key,
  action_type public.admin_action_type not null,
  performed_at timestamptz not null default now(),
  details text not null,
  admin_id uuid references public.admin on delete set null,
  channel_id int references public.channel on delete restrict,
  gurdwara_id int references public.gurdwara on delete set null,
  -- Which rows each action type links to (Conceptual ERD). A Gurdwara action can't require
  -- its link: it is emptied when the record is deleted.
  constraint admin_action_links_match_type check (
    case
      when action_type in ('add_channel', 'edit_channel', 'remove_channel', 'restore_channel') then
        channel_id is not null and gurdwara_id is null
      when action_type in ('add_gurdwara_record', 'edit_gurdwara_record', 'delete_gurdwara_record') then
        channel_id is null  -- its Gurdwara link may already be emptied
      when action_type in ('approve_suggestion', 'reject_suggestion') then
        channel_id is null and gurdwara_id is null  -- the suggestions point to the action
      else false  -- a new action type is refused until its rule is written here
    end
  )
);

create table public.suggestion (
  suggestion_id bigint generated always as identity primary key,
  channel_key text not null,
  gurdwara_location_name public.gurdwara_name,
  gurdwara_location_address public.street_address,
  note varchar(300),
  submitted_at timestamptz not null default now(),
  review_status public.review_status not null default 'pending',
  account_id uuid not null references public.app_user on delete cascade,
  channel_id int references public.channel on delete restrict,
  action_id bigint references public.admin_action on delete restrict,
  -- The tidied @handle, or the channel ID for a /channel/ link. pg_input_is_valid asks
  -- whether the key fits a domain, without raising that domain's own error.
  constraint suggestion_channel_key_is_handle_or_id check (
    case
      when pg_input_is_valid(channel_key, 'public.youtube_channel_id') then
        true   -- a /channel/ link
      when pg_input_is_valid(channel_key, 'public.youtube_handle') then
        true   -- an @handle link
      else
        false  -- neither: not a key we can work out
    end
  ),
  constraint suggestion_links_match_status check (
    case review_status
      when 'pending' then
        channel_id is null and action_id is null
      when 'approved' then
        channel_id is not null and action_id is not null
      when 'rejected' then
        action_id is not null
      when 'duplicate' then
        channel_id is not null and action_id is not null
      else false -- a new status is refused until its rule is written here
    end
  )
);

create table public.notification (
  notification_id bigint generated always as identity primary key,
  type public.notification_type not null,
  topic varchar(100),
  sent_at timestamptz not null default now(),
  result public.notification_result not null,
  account_id uuid references public.account on delete set null,
  video_id public.youtube_video_id references public.stream on delete set null,
  suggestion_id bigint references public.suggestion on delete set null,
  channel_id int references public.channel on delete restrict,
  -- A link that belongs to a type may be empty, because it is emptied when its row is deleted.
  constraint notification_stores_what_its_type_records check (
    case type
      when 'go_live' then
        topic is not null and account_id is null and suggestion_id is null and channel_id is null
      when 'new_suggestion' then
        topic is not null and account_id is null and video_id is null and channel_id is null
      when 'suggestion_approved' then
        topic is null and account_id is null and video_id is null and channel_id is null
      when 'channel_restored' then
        channel_id is not null and topic is null and video_id is null and suggestion_id is null
      else false -- a new type is refused until its rule is written here
    end
  )
);

-- Server only. YouTube Data API units used per quota day, which starts at midnight
-- Pacific (docs/live-status-checking.md, "Adapting to load").
create table public.youtube_quota_usage (
  quota_date date primary key,
  units_used int not null default 0 check (units_used >= 0)
);
