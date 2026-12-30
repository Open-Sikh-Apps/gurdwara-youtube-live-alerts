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

insert into channel values
  ('UCtest1', 'Test 1', 'test1', 'https://x/1', 'active', null),
  ('UCtest2', 'Test 2', 'test2', 'https://x/2', 'removed', null),
  ('UCtest3', 'Test 3', 'test3', 'https://x/3', 'active', null);
insert into stream (video_id, title, channel_id, scheduled_start, actual_start, actual_end, stop_reason, next_check_at, last_checked_at) values
  ('live_______', 't', 'UCtest1', null, now(), null, null, now(), now()),
  ('late_______', 't', 'UCtest1', now() - interval '1 hour', null, null, null, now(), now()),
  ('soon_______', 't', 'UCtest1', now() + interval '1 hour', null, null, null, now(), now()),
  ('later______', 't', 'UCtest1', now() + interval '2 hours', null, null, null, now(), now()),
  ('ended______', 't', 'UCtest1', null, now() - interval '40 days', now() - interval '39 days', null, null, now() - interval '29 days'),
  ('ended_old__', 't', 'UCtest1', null, now() - interval '40 days', now() - interval '39 days', null, null, now() - interval '31 days'),
  ('stopped_old', 't', 'UCtest1', null, null, null, 'unavailable', null, now() - interval '31 days'),
  ('removed_ch_', 't', 'UCtest2', null, now(), null, null, now(), now() - interval '31 days'),
  ('removed_up_', 't', 'UCtest2', now() + interval '1 hour', null, null, null, now(), now()),
  ('late_alone_', 't', 'UCtest3', now() - interval '1 hour', null, null, null, now(), now());

select results_eq($$select is_live, next_scheduled_start from channel_live where channel_id = 'UCtest1'$$,
  $$values (true, now() + interval '1 hour')$$, 'a live channel and its next stream, future starts only');
select is((select is_live from channel_live where channel_id = 'UCtest2'), false, 'a removed channel never shows as live');
select results_eq($$select next_scheduled_start from channel_live where channel_id = 'UCtest2'$$,
  $$values (null::timestamptz)$$, 'a removed channel has no next stream, even with one scheduled');
select results_eq($$select is_live, next_scheduled_start from channel_live where channel_id = 'UCtest3'$$,
  $$values (false, null::timestamptz)$$, 'an active channel with no start time still ahead has no next stream');
select results_eq($$select distinct state::text from stream_with_state where channel_id = 'UCtest1' order by 1$$,
  $$values ('ended'), ('live'), ('stopped'), ('upcoming')$$, 'every state is worked out');

insert into notification (type, topic, result, video_id, sent_at) values
  ('go_live', 'keep', 'sent', 'ended_old__', now() - interval '6 days'),
  ('go_live', 'drop', 'sent', 'live_______', now() - interval '8 days');
select lives_ok('select private.cleanup_old_rows()', 'the cleanup runs');
select results_eq($$select video_id::text from stream where video_id in ('ended______', 'ended_old__', 'stopped_old', 'removed_ch_') order by 1$$,
  $$values ('ended______'), ('removed_ch_')$$, 'only finished streams last checked over 30 days ago are deleted');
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
