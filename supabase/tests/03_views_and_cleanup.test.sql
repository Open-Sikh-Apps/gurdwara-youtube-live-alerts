begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

insert into place values (900000001, 10, 10, 5000), (900000002, 12, 12, 9000);
insert into place_details values
  (900000001, 'en', 'Testville', 'Test Region', 'Testland'), (900000001, 'pa', 'ਟੈਸਟਵਿਲ', null, 'ਟੈਸਟਲੈਂਡ'),
  (900000002, 'en', 'Farville', null, 'Testland');
insert into auth.users (id, is_anonymous) values
  ('11111111-1111-4111-8111-111111111111', true), ('22222222-2222-4222-8222-222222222222', true),
  ('33333333-3333-4333-8333-333333333333', true);
update account set language = 'pa' where account_id in ('11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222');
update app_user set gps_latitude = 10.2, gps_longitude = 10.1 where account_id = '11111111-1111-4111-8111-111111111111';
update app_user set place_id = 900000002 where account_id = '22222222-2222-4222-8222-222222222222';

create function pg_temp.town_of(id uuid) returns table (source text, latitude numeric, name text, region text)
language sql as $$
  select location_source::text, origin_latitude, town_name, town_region from public.user_location where account_id = id
$$;
select results_eq($$select * from pg_temp.town_of('11111111-1111-4111-8111-111111111111')$$,
  $$values ('gps', 10.2, 'ਟੈਸਟਵਿਲ', 'Test Region')$$, 'a GPS user: their own point, and the nearest place in Punjabi, with its region in English when it has no Punjabi name');
select results_eq($$select * from pg_temp.town_of('22222222-2222-4222-8222-222222222222')$$,
  $$values ('place', 12.000000, 'Farville', null::text)$$, 'a chosen place: its centre, in English when it has no Punjabi name');
select results_eq($$select * from pg_temp.town_of('33333333-3333-4333-8333-333333333333')$$,
  $$values (null::text, null::numeric, null::text, null::text)$$, 'no location set');

insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url, status, youtube_refreshed_at) overriding system value values
  (800000001, 'UC-test-1', 'Test 1', 'test1', 'https://x/1', 'active', now()),
  (800000002, 'UC-test-2', 'Test 2', 'test2', 'https://x/2', 'removed', now()),
  (800000003, 'UC-test-3', 'Test 3', 'test3', 'https://x/3', 'active', now() - interval '28 days'),
  -- YouTube stopped returning these two
  (800000004, 'UC-test-4', 'Test 4', 'test4', 'https://x/4', 'active', now() - interval '30 days'),
  (800000005, 'UC-test-5', 'Test 5', 'test5', 'https://x/5', 'removed', now() - interval '30 days');
insert into channel_display_name select 800000000 + n, 'en', 'Test ' || n from generate_series(1, 5) n;
insert into websub_subscription (channel_id) values (800000003), (800000004);
insert into stream (video_id, title, channel_id, scheduled_start, actual_start, actual_end, stop_reason, next_check_at, last_checked_at) values
  ('live_______', 't', 800000001, null, now(), null, null, now(), now()),
  ('late_______', 't', 800000001, now() - interval '1 hour', null, null, null, now(), now()),
  ('soon_______', 't', 800000001, now() + interval '1 hour', null, null, null, now(), now()),
  ('later______', 't', 800000001, now() + interval '2 hours', null, null, null, now(), now()),
  ('ended______', 't', 800000001, null, now() - interval '40 days', now() - interval '39 days', null, null, now() - interval '28 days'),
  ('ended_old__', 't', 800000001, null, now() - interval '40 days', now() - interval '39 days', null, null, now() - interval '30 days'),
  ('stopped_old', 't', 800000001, null, null, null, 'unavailable', null, now() - interval '30 days'),
  ('late_alone_', 't', 800000003, now() - interval '1 hour', null, null, null, now(), now()),
  ('gone_ch____', 't', 800000004, now() + interval '1 hour', null, null, null, now(), now());

select results_eq($$select is_live, next_scheduled_start from channel_live where channel_id = 800000001$$,
  $$values (true, now() + interval '1 hour')$$, 'a live channel and its next stream, future starts only');
select is((select is_live from channel_live where channel_id = 800000002), false, 'a removed channel never shows as live');
select results_eq($$select next_scheduled_start from channel_live where channel_id = 800000002$$,
  $$values (null::timestamptz)$$, 'a removed channel has no next stream');
select results_eq($$select is_live, next_scheduled_start from channel_live where channel_id = 800000003$$,
  $$values (false, null::timestamptz)$$, 'an active channel with no start time still ahead has no next stream');
select results_eq($$select distinct state::text from stream_with_state where channel_id = 800000001 order by 1$$,
  $$values ('ended'), ('live'), ('stopped'), ('upcoming')$$, 'every state is worked out');

insert into notification (type, topic, result, video_id, sent_at) values
  ('go_live', 'keep', 'sent', 'ended_old__', now() - interval '6 days'),
  ('go_live', 'drop', 'sent', 'live_______', now() - interval '8 days');
select lives_ok('select private.cleanup_old_rows()', 'the cleanup runs');
select results_eq($$select video_id::text from stream where video_id in ('ended______', 'ended_old__', 'stopped_old') order by 1$$,
  $$values ('ended______')$$, 'only finished streams last checked over 29 days ago are deleted');
select results_eq($$select channel_id from channel where channel_id between 800000001 and 800000005 and youtube_channel_id is not null order by 1$$,
  $$values (800000001), (800000002), (800000003)$$, 'a channel refreshed in the last 29 days keeps its YouTube data, removed or not');
select results_eq($$select status::text, youtube_title, youtube_handle::text, logo_url, youtube_refreshed_at from channel where channel_id in (800000004, 800000005)$$,
  $$values ('removed', null::text, null::text, null::text, null::timestamptz), ('removed', null, null, null, null)$$,
  'one YouTube stopped returning loses it all and counts as removed');
select results_eq($$select name::text from channel_display_name where channel_id = 800000004$$, $$values ('Test 4')$$, 'our record of it keeps its name');
select is_empty($$select 1 from stream where channel_id = 800000004$$, 'its streams are deleted');
select results_eq($$select channel_id from websub_subscription where channel_id in (800000003, 800000004)$$,
  $$values (800000003)$$, 'and so is its subscription, but no other');
select results_eq($$select topic::text, video_id::text from notification where topic in ('keep', 'drop')$$,
  $$values ('keep', null::text)$$, 'old notifications are deleted, and links to deleted streams emptied');
select is((select count(*)::int from cron.job where jobname = 'cleanup'), 1, 'the cleanup is scheduled once');

-- The map point takes GPS points and place coordinates, and refuses impossible ones
select is(extensions.st_astext(private.map_point(u.gps_latitude, u.gps_longitude)::extensions.geometry), 'POINT(10.1 10.2)',
  'a GPS point becomes a map point') from app_user u where account_id = '11111111-1111-4111-8111-111111111111';
select is(extensions.st_astext(private.map_point(p.latitude, p.longitude)::extensions.geometry), 'POINT(12 12)',
  'a place becomes a map point') from place p where place_id = 900000002;
select throws_ok('select private.map_point(91, 0)', '23514', null, 'a latitude above 90 is refused');
select throws_ok('select private.map_point(0, -181)', '23514', null, 'a longitude below -180 is refused');

-- The distance index is used for the nearest place
set local enable_seqscan = off;
create function pg_temp.nearest_plan() returns text language plpgsql as $$
declare line text; plan text := '';
begin
  for line in execute 'explain select place_id from public.place order by private.map_point(latitude, longitude)
    operator(extensions.<->) private.map_point(51.08, -113.983) limit 1' loop
    plan := plan || line;
  end loop;
  return plan;
end $$;
select matches(pg_temp.nearest_plan(), 'place_map_point', 'the nearest place comes from the index');

select * from finish();
rollback;
