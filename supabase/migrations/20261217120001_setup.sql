-- Extensions, the private schema and the fixed-value types.

create schema if not exists extensions;
create extension if not exists postgis with schema extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists pg_cron with schema pg_catalog;

-- Helper and trigger functions live here. The Data API doesn't expose this schema.
create schema private;

create type public.app_language as enum ('en', 'pa');
create type public.client_platform as enum ('ios', 'android', 'web');
create type public.location_source as enum ('gps', 'place');
create type public.channel_status as enum ('active', 'removed');
create type public.websub_status as enum ('pending', 'active', 'unsubscribing', 'failed');
create type public.stream_stop_reason as enum ('not_live', 'unavailable', 'never_started');
create type public.stream_state as enum ('upcoming', 'live', 'ended', 'stopped');
create type public.review_status as enum ('pending', 'approved', 'rejected', 'duplicate');
create type public.admin_action_type as enum (
  'add_channel', 'edit_channel', 'remove_channel', 'restore_channel',
  'add_gurdwara_record', 'edit_gurdwara_record', 'delete_gurdwara_record',
  'approve_suggestion', 'reject_suggestion'
);
create type public.notification_type as enum (
  'go_live', 'suggestion_approved', 'channel_restored', 'new_suggestion'
);
create type public.notification_result as enum ('sent', 'failed');

-- Coordinates. A GPS point keeps 3 decimal places, about 100 m (NFR-31): Postgres
-- rounds to that when it is saved.
create domain public.latitude as numeric(9, 6) check (value between -90 and 90);
create domain public.longitude as numeric(9, 6) check (value between -180 and 180);
create domain public.gps_latitude as numeric(5, 3) check (value between -90 and 90);
create domain public.gps_longitude as numeric(6, 3) check (value between -180 and 180);

-- A Gurdwara's name and street address, as the admin enters them and as a suggestion
-- gives them. An empty one is stored as null, never as ''.
create domain public.gurdwara_name as varchar(150) check (value <> '');
create domain public.street_address as varchar(200) check (value <> '');

-- YouTube's own IDs. Channel IDs start with UC; video IDs are 11 characters.
create domain public.youtube_channel_id as text check (value like 'UC%');
create domain public.youtube_video_id as char(11) check (value ~ '^[A-Za-z0-9_-]{11}$');
-- A channel's @handle, stored lowercase without the @. YouTube handles are 3 to 30
-- characters and not case-sensitive.
create domain public.youtube_handle as varchar(30)
  check (value = lower(value) and value not like '@%' and length(value) >= 3);

-- The map point PostGIS needs, worked out from a latitude and longitude. The place
-- and Gurdwara location indexes are built on this function, so every distance query
-- must use it too. Its inputs are the latitude and longitude domains, so a point that
-- only exists in a query is range-checked too; GPS points fit them as they are. It has no "set search_path", which would stop Postgres from
-- inlining it; every name in it is schema-qualified instead.
create function private.map_point(latitude public.latitude, longitude public.longitude)
returns extensions.geography
language sql immutable parallel safe
as $$
  select extensions.st_setsrid(
    extensions.st_makepoint(longitude::double precision, latitude::double precision), 4326
  )::extensions.geography
$$;
