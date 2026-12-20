begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

insert into auth.users (id, is_anonymous, raw_user_meta_data) values
  ('11111111-1111-4111-8111-111111111111', true, '{"language": "pa"}'),
  ('22222222-2222-4222-8222-222222222222', false, '{"language": "xx"}'),
  ('33333333-3333-4333-8333-333333333333', true, null);

-- Every check that uses case has an else, so no row can fall through to null and pass.
-- A branch per value ends with "else false": a new value is refused until its rule is written
select is_empty($$select conrelid::regclass || '.' || conname from pg_constraint
  where contype = 'c' and connamespace = 'public'::regnamespace
    -- Postgres writes a missing else as "ELSE NULL"
    and pg_get_constraintdef(oid) ~* 'else null'$$,
  'every case check has an else');

-- Accounts
select results_eq(
  $$select language::text, search_radius::int from account join app_user using (account_id)
    where account_id = '11111111-1111-4111-8111-111111111111'$$,
  $$values ('pa', 25)$$, 'a new sign-in gets ACCOUNT and USER rows, in its language');
select is((select language::text from account where account_id = '22222222-2222-4222-8222-222222222222'),
  'en', 'an unknown language falls back to English');
select throws_ok($$insert into admin values ('11111111-1111-4111-8111-111111111111')$$,
  '23514', null, 'an anonymous account can''t be an admin');
select lives_ok($$insert into admin values ('22222222-2222-4222-8222-222222222222')$$,
  'a registered account can be an admin');
select throws_ok($$delete from auth.users where id = '22222222-2222-4222-8222-222222222222'$$,
  '23503', null, 'an admin account can''t be deleted');

-- Places, a Gurdwara record and channels
insert into place values (900000001, 10, 10, 5000);
select throws_ok('set constraints all immediate', '23514', null, 'a place needs English details');
insert into place_details values (900000001, 'en', 'Testville', null, 'Testland');
select lives_ok('set constraints all immediate', 'a place with English details is fine');
set constraints all deferred;

create temp table made as
  with g as (insert into gurdwara (latitude, longitude, place_id) values (10.1, 10.1, 900000001) returning gurdwara_id)
  select gurdwara_id from g;
select throws_ok('set constraints public.gurdwara_has_channel immediate', '23514', null, 'a Gurdwara record needs a channel');
insert into channel select 'UCtest1', 'Test 1', 'test1', 'https://x/1', 'active', gurdwara_id from made;
select lives_ok('set constraints public.gurdwara_has_channel immediate', 'a Gurdwara record with a channel is fine');
select throws_ok('set constraints public.gurdwara_has_english immediate', '23514', null, 'a Gurdwara record needs English details');
insert into gurdwara_details select gurdwara_id, 'en', 'Test Gurdwara', '1 Test St' from made;
select lives_ok('set constraints all immediate', 'the finished Gurdwara record is fine');

select throws_ok($$update channel set gurdwara_id = null where channel_id = 'UCtest1'$$,
  '23514', null, 'the last channel can''t leave a Gurdwara record that stays');
set constraints all deferred;
insert into admin_action (action_type, details, admin_id, gurdwara_id)
  select 'edit_gurdwara_record', 'test', '22222222-2222-4222-8222-222222222222', gurdwara_id from made;
select lives_ok($$update channel set gurdwara_id = null where channel_id = 'UCtest1'$$, 'unlink the channel');
select lives_ok($$delete from gurdwara where gurdwara_id = (select gurdwara_id from made)$$, 'delete the Gurdwara record');
select lives_ok('set constraints all immediate', 'the last channel can leave when the Gurdwara record is deleted too');
select is((select gurdwara_id from admin_action where details = 'test'), null, 'the log''s link to it is emptied');

select throws_ok($$insert into channel_display_name values ('UCtest1', 'pa', 'ਟੈਸਟ')$$,
  '23514', null, 'a Punjabi display name needs an English one');
select throws_ok($$update channel set youtube_handle = 'Test1'$$, '23514', null, 'handles are lowercase');
select throws_ok($$insert into channel values ('XYtest9', 'T', 'test9', 'https://x/9', 'active', null)$$, '23514', null, 'a channel ID starts with UC');
select throws_ok($$insert into suggestion (channel_key, account_id, gurdwara_location_name) values ('eee', '11111111-1111-4111-8111-111111111111', '')$$,
  '23514', null, 'an empty Gurdwara name in a suggestion is stored as null, not ''''');
select throws_ok($$delete from channel where channel_id = 'UCtest1'$$, '23514', null, 'channels are never deleted');

-- Location
select throws_ok($$update app_user set gps_latitude = 10 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '23514', null, 'latitude and longitude are set together');
select lives_ok($$update app_user set place_id = 900000001 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  'a user can choose a place');
select throws_ok($$update app_user set gps_latitude = 10, gps_longitude = 10 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '23514', null, 'never a GPS point and a place together');
select throws_ok($$delete from place where place_id = 900000001$$, '23503', null, 'a chosen place can''t be deleted');

-- Saved channels: at most 200
insert into channel
  select 'UCmany' || n, 'Many ' || n, 'many' || n, 'https://x/' || n, 'active', null from generate_series(1, 201) n;
select lives_ok($$insert into saved_channel (account_id, channel_id)
  select '11111111-1111-4111-8111-111111111111', 'UCmany' || n from generate_series(1, 200) n$$, '200 saved channels are fine');
select throws_ok($$insert into saved_channel (account_id, channel_id) values ('11111111-1111-4111-8111-111111111111', 'UCmany201')$$,
  'P0001', 'saved_channel_limit', 'the 201st is refused');
select lives_ok($$insert into saved_channel (account_id, channel_id, notify) values ('11111111-1111-4111-8111-111111111111', 'UCmany1', true)
  on conflict (account_id, channel_id) do update set notify = true$$, 'a bell can still be turned on at the limit');
insert into saved_channel (account_id, channel_id) values ('33333333-3333-4333-8333-333333333333', 'UCmany201');
select throws_ok($$update saved_channel set account_id = '11111111-1111-4111-8111-111111111111'
  where account_id = '33333333-3333-4333-8333-333333333333'$$, 'P0001', 'saved_channel_limit', 'a merge keeps to the limit too');
select throws_ok($$insert into saved_channel (account_id, channel_id)
  select '33333333-3333-4333-8333-333333333333', 'UCmany' || n from generate_series(1, 200) n$$,
  'P0001', 'saved_channel_limit', 'one large insert can''t pass the limit');

-- Suggestions: 5 in 24 hours, one pending per channel
insert into suggestion (channel_key, account_id, review_status, channel_id)
  values ('test1', '33333333-3333-4333-8333-333333333333', 'duplicate', 'UCtest1');
insert into suggestion (channel_key, account_id, submitted_at)
  values ('old', '33333333-3333-4333-8333-333333333333', now() - interval '25 hours');
select lives_ok($$insert into suggestion (channel_key, account_id)
  select 'new' || n, '33333333-3333-4333-8333-333333333333' from generate_series(1, 5) n$$,
  'five suggestions are fine: old ones and ones for active channels don''t count');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('new6', '33333333-3333-4333-8333-333333333333')$$,
  'P0001', 'suggestion_limit', 'the sixth is refused');
select throws_ok($$insert into suggestion (channel_key, account_id, submitted_at)
  values ('ppp', '11111111-1111-4111-8111-111111111111', now()), ('ppp', '11111111-1111-4111-8111-111111111111', now())$$,
  '23505', null, 'one pending suggestion per channel and account');
select throws_ok($$update suggestion set review_status = 'approved' where channel_key = 'new1'$$,
  '23514', null, 'an approved suggestion needs its channel and action');

-- Channel_Key is a handle or a channel ID
select lives_ok($$insert into suggestion (channel_key, account_id) values ('UCsomeChannelId', '11111111-1111-4111-8111-111111111111')$$,
  'a channel ID is a Channel_Key');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('GurdwaraNE', '11111111-1111-4111-8111-111111111111')$$,
  '23514', null, 'a handle is lowercase');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('@gurdwarane', '11111111-1111-4111-8111-111111111111')$$,
  '23514', null, 'a handle has no @');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('ab', '11111111-1111-4111-8111-111111111111')$$,
  '23514', null, 'a handle has at least 3 characters');
select throws_ok($$update channel set youtube_handle = 'ab' where channel_id = 'UCtest1'$$,
  '23514', null, 'so does a channel''s handle');

-- Streams
select throws_ok($$insert into stream (video_id, title, channel_id, next_check_at) values ('aaaaaaaaaaa', 't', 'UCtest1', null)$$,
  '23514', null, 'a watched stream always has a next check');
select throws_ok($$insert into stream (video_id, title, channel_id) values ('short', 't', 'UCtest1')$$,
  '23514', null, 'a video ID has 11 characters');
select throws_ok($$insert into stream (video_id, title, channel_id, actual_end, next_check_at, last_checked_at)
  values ('aaaaaaaaaaa', 't', 'UCtest1', now(), null, now())$$, '23514', null, 'a stream can''t end before it starts');

-- Admin actions link only what their type records
select throws_ok($$insert into admin_action (action_type, details) values ('remove_channel', 'x')$$,
  '23514', null, 'a channel action needs its channel');
select throws_ok($$insert into admin_action (action_type, details, channel_id) values ('add_gurdwara_record', 'x', 'UCtest1')$$,
  '23514', null, 'a Gurdwara action links no channel');
select throws_ok($$insert into admin_action (action_type, details, channel_id) values ('approve_suggestion', 'x', 'UCtest1')$$,
  '23514', null, 'a suggestion action links no channel');
select lives_ok($$insert into admin_action (action_type, details) values ('delete_gurdwara_record', 'x')$$,
  'a Gurdwara action may have its link emptied');

-- Logs
insert into notification (type, topic, result, suggestion_id)
  select 'new_suggestion', 'admins', 'sent', suggestion_id from suggestion where channel_key = 'new1';
select throws_ok($$insert into notification (type, topic, result, channel_id) values ('go_live', 't', 'sent', 'UCtest1')$$,
  '23514', null, 'a notification stores only what its type records');
select throws_ok($$update notification set result = 'failed'$$, '23514', null, 'notifications are never edited');
select throws_ok($$update admin_action set details = 'changed'$$, '23514', null, 'admin actions are never edited');
select throws_ok($$delete from admin_action$$, '23514', null, 'admin actions are never deleted');

-- Deleting accounts and admin rights
select lives_ok($$delete from auth.users where id = '33333333-3333-4333-8333-333333333333'$$, 'a user account can be deleted');
select is_empty($$select 1 from account where account_id = '33333333-3333-4333-8333-333333333333'
  union all select 1 from suggestion where account_id = '33333333-3333-4333-8333-333333333333'
  union all select 1 from saved_channel where account_id = '33333333-3333-4333-8333-333333333333'$$, 'everything linked to it is deleted');
select is((select count(*)::int from notification where topic = 'admins' and suggestion_id is null), 1, 'the notification stays, with its link emptied');
select lives_ok($$delete from admin where account_id = '22222222-2222-4222-8222-222222222222'$$, 'admin rights can be removed');
select is((select admin_id from admin_action where details = 'test'), null, 'the log''s link to the admin is emptied');
select lives_ok($$delete from auth.users where id = '22222222-2222-4222-8222-222222222222'$$, 'then the account can be deleted');

select * from finish();
rollback;
