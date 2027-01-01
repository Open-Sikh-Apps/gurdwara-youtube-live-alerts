begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

insert into auth.users (id, is_anonymous) values ('44444444-4444-4444-8444-444444444444', true);
create function pg_temp.sent(want_topic text, want_event text, filter jsonb default '{}')
returns bigint language sql as $$
  select count(*) from realtime.messages
  where topic = want_topic and event = want_event and payload @> filter
$$;

-- Admin edits go to everyone on `live`
insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url) overriding system value
  values (800000001, 'UC-live-1', 'Live 1', 'live1', 'https://x/l1');
select is(pg_temp.sent('live', 'channel', '{"operation": "insert", "record": {"channel_id": 800000001}}'), 1::bigint,
  'a new channel is sent to everyone');
update channel set youtube_title = youtube_title where channel_id = 800000001;
select is(pg_temp.sent('live', 'channel', '{"operation": "update", "record": {"channel_id": 800000001}}'), 0::bigint,
  'an update that changes nothing sends nothing');
update channel set youtube_refreshed_at = now() + interval '1 day' where channel_id = 800000001;
select is(pg_temp.sent('live', 'channel', '{"operation": "update", "record": {"channel_id": 800000001}}'), 0::bigint,
  'nor does a refresh from YouTube that finds nothing new');
update channel set youtube_title = 'Live 1 renamed' where channel_id = 800000001;
select is(pg_temp.sent('live', 'channel', '{"operation": "update", "record": {"youtube_title": "Live 1 renamed"}}'), 1::bigint,
  'a real change is sent');

-- The account's own changes go only to its own topic
update app_user set search_radius = 10 where account_id = '44444444-4444-4444-8444-444444444444';
select is(pg_temp.sent('user:44444444-4444-4444-8444-444444444444', 'app_user', '{"location_changed": false, "record": {"search_radius": 10}}'), 1::bigint,
  'a new distance goes to the account''s topic');
update app_user set gps_latitude = 51.080, gps_longitude = -113.983 where account_id = '44444444-4444-4444-8444-444444444444';
select is(pg_temp.sent('user:44444444-4444-4444-8444-444444444444', 'app_user', '{"location_changed": true}'), 1::bigint,
  'a new location is sent only as "the location changed"');
select is_empty($$select 1 from realtime.messages
  where topic like 'user:%' and (payload -> 'record' ? 'gps_latitude' or payload -> 'record' ? 'gps_longitude' or payload -> 'record' ? 'place_id')$$,
  'no message ever carries a location (NFR-31)');
insert into saved_channel (account_id, channel_id, notify) values ('44444444-4444-4444-8444-444444444444', 800000001, true);
select is(pg_temp.sent('user:44444444-4444-4444-8444-444444444444', 'saved_channel', '{"operation": "insert"}'), 1::bigint,
  'a saved channel goes to the account''s topic');
select is(pg_temp.sent('live', 'saved_channel'), 0::bigint, 'and never to everyone');

-- Deleting an account sends nothing for the rows deleted with it
create temp table before_delete as select count(*) as n from realtime.messages where topic like 'user:4444%';
delete from auth.users where id = '44444444-4444-4444-8444-444444444444';
select is((select count(*) from realtime.messages where topic like 'user:4444%'), (select n from before_delete),
  'deleting an account sends no message per row');

select * from finish();
rollback;
