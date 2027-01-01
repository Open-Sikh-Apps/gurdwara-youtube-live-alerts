begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

-- Nothing is open by accident
select is_empty($$select relname::text from pg_class
  where relnamespace = 'public'::regnamespace and relkind = 'r' and not relrowsecurity$$,
  'every table has row-level security');
select is_empty($$select table_name::text from information_schema.role_table_grants
  where table_schema = 'public' and grantee in ('anon', 'PUBLIC')$$, 'the anon role can reach nothing');
select is_empty($$select relname::text from pg_class
  where relnamespace = 'public'::regnamespace and relkind = 'v'
    and not coalesce(reloptions @> '{security_invoker=on}', false)$$, 'every view uses the reader''s own access rules');
select is_empty($$select relname::text from pg_class
  where relname in ('websub_subscription', 'youtube_quota_usage')
    and has_any_column_privilege('authenticated', oid, 'select')$$, 'server tables are closed to the app');
select ok(not has_table_privilege('service_role', 'public.admin', 'insert'), 'the server can''t make admins');
select ok(not has_table_privilege('service_role', 'public.app_user', 'delete'), 'the server deletes a USER row only with its account');
select is_empty($$select p.oid::regprocedure::text from pg_proc p
  where p.pronamespace = 'private'::regnamespace
    and has_function_privilege('authenticated', p.oid, 'execute')
    and p.proname not in ('is_admin', 'map_point')$$,
  'apps can run only is_admin() and map_point() in private');
select is_empty($$select p.oid::regprocedure::text from pg_proc p
  where p.pronamespace = 'private'::regnamespace
    and has_function_privilege('anon', p.oid, 'execute')$$,
  'the anon role can run nothing in private');

insert into auth.users (id, is_anonymous) values
  ('11111111-1111-4111-8111-111111111111', false),
  ('22222222-2222-4222-8222-222222222222', false),
  ('33333333-3333-4333-8333-333333333333', false);
insert into admin values ('33333333-3333-4333-8333-333333333333');
insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url, status) overriding system value values
  (800000001, 'UC-test-1', 'Test 1', 'test1', 'https://x/1', 'active'),
  (800000002, 'UC-test-2', 'Test 2', 'test2', 'https://x/2', 'removed');
insert into stream (video_id, title, channel_id) values ('aaaaaaaaaaa', 'Upcoming', 800000001);
insert into stream (video_id, title, channel_id, stop_reason, next_check_at, last_checked_at)
  values ('bbbbbbbbbbb', 'Upload', 800000001, 'not_live', null, now());
insert into suggestion (channel_key, account_id) values
  ('aaa', '11111111-1111-4111-8111-111111111111'), ('bbb', '22222222-2222-4222-8222-222222222222');
insert into saved_channel (account_id, channel_id) values
  ('11111111-1111-4111-8111-111111111111', 800000001), ('22222222-2222-4222-8222-222222222222', 800000001);
insert into admin_action (action_type, details) values ('reject_suggestion', 'test');

-- As the server
set local role service_role;
select lives_ok($$insert into saved_channel (account_id, channel_id) values ('33333333-3333-4333-8333-333333333333', 800000001)$$, 'the server saves a channel');
select lives_ok($$update saved_channel set notify = true where account_id = '33333333-3333-4333-8333-333333333333'$$, 'and changes its bell');
select lives_ok($$delete from saved_channel where account_id = '33333333-3333-4333-8333-333333333333'$$, 'and unsaves it');
select lives_ok($$update account set language = 'pa' where account_id = '33333333-3333-4333-8333-333333333333'$$, 'and changes a language');
reset role;

-- As user 1
set local role authenticated;
set local "request.jwt.claims" = '{"sub": "11111111-1111-4111-8111-111111111111", "role": "authenticated"}';

select results_eq('select account_id from app_user', $$values ('11111111-1111-4111-8111-111111111111'::uuid)$$, 'a user reads only their own settings');
select lives_ok($$update app_user set gps_latitude = 51.0801, gps_longitude = -113.9834$$, 'a user sets their location');
select results_eq('select gps_latitude::numeric, gps_longitude::numeric from app_user', 'values (51.080, -113.983)', 'it is kept to 3 decimal places');
select throws_ok($$update account set language = 'pa'$$, '42501', null, 'the language is changed through the server');
select results_eq('select account_id from account', $$values ('11111111-1111-4111-8111-111111111111'::uuid)$$, 'a user reads only their own account');
select throws_ok($$update app_user set account_id = '22222222-2222-4222-8222-222222222222'$$, '42501', null, 'but not their account ID');

select throws_ok($$insert into saved_channel (account_id, channel_id) values ('11111111-1111-4111-8111-111111111111', 800000001)$$, '42501', null, 'channels are saved through the server');
select throws_ok('update saved_channel set notify = false', '42501', null, 'so are bells changed');
select throws_ok('delete from saved_channel', '42501', null, 'and channels unsaved');
select results_eq('select account_id from saved_channel', $$values ('11111111-1111-4111-8111-111111111111'::uuid)$$, 'a user reads only their own saved channels');

select throws_ok($$insert into client (client_id, push_id, platform, account_id) values (gen_random_uuid(), 'x', 'ios', '11111111-1111-4111-8111-111111111111')$$, '42501', null, 'only the server adds a device');
select throws_ok($$update client set push_id = 'x'$$, '42501', null, 'only the server changes a Push_ID');
select throws_ok($$delete from client$$, '42501', null, 'only the server deletes a device');

select is((select count(*)::int from channel where channel_id in (800000001, 800000002)), 2, 'everyone reads channels, removed ones too');
select throws_ok($$update channel set status = 'removed'$$, '42501', null, 'the app never edits channels directly');
select throws_ok('select next_check_at from stream', '42501', null, 'the check schedule stays on the server');
select is((select count(*)::int from stream_with_state where channel_id = 800000001), 1, 'ordinary uploads are hidden');
select throws_ok('select * from websub_subscription', '42501', null, 'subscriptions are closed to the app');

select results_eq('select channel_key from suggestion', $$values ('aaa')$$, 'a user reads only their own suggestions');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('ccc', '11111111-1111-4111-8111-111111111111')$$, '42501', null, 'suggestions are sent through the server');
select is_empty('select 1 from admin_action', 'a user can''t read the activity log');
select is_empty('select 1 from notification', 'a user can''t read the notification log');
select throws_ok($$insert into admin values ('11111111-1111-4111-8111-111111111111')$$, '42501', null, 'a user can''t make themselves an admin');

-- As the admin
set local "request.jwt.claims" = '{"sub": "33333333-3333-4333-8333-333333333333", "role": "authenticated"}';
select ok((select count(*) from suggestion where channel_key in ('aaa', 'bbb')) = 2, 'an admin reads every suggestion');
select isnt_empty('select 1 from admin_action', 'an admin reads the activity log');
select results_eq('select account_id from app_user', $$values ('33333333-3333-4333-8333-333333333333'::uuid)$$, 'an admin can''t read other users'' locations');
select throws_ok($$insert into admin_action (action_type, details) values ('reject_suggestion', 'x')$$, '42501', null, 'the activity log is written only by the server');

-- Realtime topics
reset role;
select policies_are('realtime', 'messages', array['Listen to live and own topic'], 'apps can listen to Realtime, never send');

select * from finish();
rollback;
