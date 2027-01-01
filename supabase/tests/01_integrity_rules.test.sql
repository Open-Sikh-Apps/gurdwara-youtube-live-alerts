begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select no_plan();

insert into auth.users (id, is_anonymous, raw_user_meta_data) values
  ('11111111-1111-4111-8111-111111111111', false, '{"language": "pa"}'),
  ('22222222-2222-4222-8222-222222222222', false, '{"language": "xx"}'),
  ('33333333-3333-4333-8333-333333333333', false, null),
  ('55555555-5555-4555-8555-555555555555', true, null);

-- Every check that uses case has an else, so no row can fall through to null and pass.
-- A branch per value ends with "else false": a new value is refused until its rule is written
select is_empty($$select conrelid::regclass || '.' || conname from pg_constraint
  where contype = 'c' and connamespace = 'public'::regnamespace
    -- Postgres writes a missing else as "ELSE NULL"
    and pg_get_constraintdef(oid) ~* 'else null'$$,
  'every case check has an else');
select is_empty($$select conrelid::regclass || '.' || conname from pg_constraint
  where contype = 'c' and connamespace = 'public'::regnamespace
    and pg_get_constraintdef(oid) ~* '\melse\M\s+(?!(true|false)\M)'$$,
  'every case check''s else is only true or false');

-- Accounts
select results_eq(
  $$select language::text, search_radius::int from account join app_user using (account_id)
    where account_id = '11111111-1111-4111-8111-111111111111'$$,
  $$values ('pa', 25)$$, 'a new sign-in gets ACCOUNT and USER rows, in its language');
select throws_like($$delete from app_user where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '%every_account_is_a_user%', 'a USER row isn''t deleted while its account remains');
select is((select language::text from account where account_id = '22222222-2222-4222-8222-222222222222'),
  'en', 'an unknown language falls back to English');
select throws_like($$insert into admin values ('55555555-5555-4555-8555-555555555555')$$,
  '%admin_needs_registered_account%', 'an anonymous account can''t be an admin');
select throws_like($$insert into suggestion (channel_key, account_id) values ('anonkey', '55555555-5555-4555-8555-555555555555')$$,
  '%suggestion_needs_registered_account%', 'an anonymous account can''t suggest a channel');
select lives_ok($$insert into suggestion (channel_key, account_id) values ('regkey', '22222222-2222-4222-8222-222222222222')$$,
  'a registered account can suggest a channel');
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
insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url, gurdwara_id)
  overriding system value select 800000001, 'UC-test-1', 'Test 1', 'test1', 'https://x/1', gurdwara_id from made;
select lives_ok('set constraints public.gurdwara_has_channel immediate', 'a Gurdwara record with a channel is fine');
select throws_ok('set constraints public.gurdwara_has_english immediate', '23514', null, 'a Gurdwara record needs English details');
insert into gurdwara_details select gurdwara_id, 'en', 'Test Gurdwara', '1 Test St' from made;
select lives_ok('set constraints public.gurdwara_has_english immediate', 'the finished Gurdwara record is fine');

-- Every channel has an English display name
select throws_like('set constraints public.channel_has_english_name immediate',
  '%channel_needs_english_name%', 'a channel needs an English display name');
insert into channel_display_name values (800000001, 'pa', 'ਟੈਸਟ');
select throws_like('set constraints public.channel_has_english_name immediate',
  '%channel_needs_english_name%', 'a Punjabi one isn''t enough');
insert into channel_display_name values (800000001, 'en', 'Test');
select lives_ok('set constraints all immediate', 'a channel with an English display name is fine');
select throws_like($$delete from channel_display_name where channel_id = 800000001$$,
  '%channel_needs_english_name%', 'the English display name can''t be deleted');
select throws_like($$update channel_display_name set language = 'pa' where channel_id = 800000001 and language = 'en'$$,
  '%channel_display_name_pkey%', 'nor turned into a second Punjabi one');
select lives_ok($$delete from channel_display_name where channel_id = 800000001 and language = 'pa'$$,
  'the Punjabi one can be deleted');
select throws_like($$update channel_display_name set language = 'pa' where channel_id = 800000001$$,
  '%channel_needs_english_name%', 'nor can the English one become Punjabi');
select lives_ok($$update channel_display_name set name = 'Test renamed' where channel_id = 800000001$$,
  'an English display name can be changed');

select throws_ok($$update channel set gurdwara_id = null where channel_id = 800000001$$,
  '23514', null, 'the last channel can''t leave a Gurdwara record that stays');
set constraints all deferred;
insert into admin_action (action_type, details, admin_id, gurdwara_id)
  select 'edit_gurdwara_record', 'test', '22222222-2222-4222-8222-222222222222', gurdwara_id from made;
select lives_ok($$update channel set gurdwara_id = null where channel_id = 800000001$$, 'unlink the channel');
select lives_ok($$delete from gurdwara where gurdwara_id = (select gurdwara_id from made)$$, 'delete the Gurdwara record');
select lives_ok('set constraints all immediate', 'the last channel can leave when the Gurdwara record is deleted too');
select is((select gurdwara_id from admin_action where details = 'test'), null, 'the log''s link to it is emptied');

select throws_like($$update channel set youtube_handle = 'Test1'$$,
  '%youtube_handle%', 'handles are lowercase');
select throws_like($$update channel set youtube_channel_id = 'XYtest9' where channel_id = 800000001$$,
  '%youtube_channel_id%', 'a YouTube channel ID starts with UC');
-- YouTube data: all of it, or none once the channel is removed
select throws_like($$insert into channel (youtube_channel_id, youtube_title, youtube_handle, logo_url) values ('UC-test-1', 'T', 'other', 'https://x/9')$$,
  '%channel_youtube_channel_id_key%', 'one YouTube channel is never added twice');
savepoint shared_handle;
select lives_ok($$with added as (
    insert into channel (youtube_channel_id, youtube_title, youtube_handle, logo_url)
    values ('UC-test-shared', 'T', 'test1', 'https://x/9') returning channel_id)
  insert into channel_display_name (channel_id, language, name) select channel_id, 'en', 'T' from added$$,
  'two channels can have the same handle stored');
select is((select count(*)::int from channel where youtube_handle = 'test1'), 2, 'and both keep it');
rollback to savepoint shared_handle;
select throws_like($$update channel set youtube_channel_id = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'an active channel has its youtube_channel_id');
select throws_like($$update channel set youtube_title = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'an active channel has its youtube_title');
select throws_like($$update channel set youtube_handle = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'an active channel has its youtube_handle');
select throws_like($$update channel set logo_url = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'an active channel has its logo_url');
select throws_like($$update channel set youtube_refreshed_at = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'an active channel has its youtube_refreshed_at');
savepoint removed_channel;
select lives_ok($$update channel set status = 'removed' where channel_id = 800000001$$,
  'a removed channel can keep its YouTube data');
select throws_like($$update channel set youtube_channel_id = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'but the rest never stays without the YouTube ID');
select throws_like($$update channel set youtube_title = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'but not without its youtube_title');
select throws_like($$update channel set youtube_handle = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'but not without its youtube_handle');
select throws_like($$update channel set logo_url = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'but not without its logo_url');
select throws_like($$update channel set youtube_refreshed_at = null where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'but not without its youtube_refreshed_at');
select lives_ok($$update channel set youtube_channel_id = null, youtube_title = null, youtube_handle = null,
  logo_url = null, youtube_refreshed_at = null where channel_id = 800000001$$, 'or lose all of it');
select throws_like($$update channel set status = 'active' where channel_id = 800000001$$,
  '%channel_youtube_data_matches_status%', 'it can''t be restored without it');
select lives_ok($$update channel set status = 'active', youtube_channel_id = 'UC-test-1', youtube_title = 'Test 1',
  youtube_handle = 'test1', logo_url = 'https://x/1', youtube_refreshed_at = now() where channel_id = 800000001$$,
  'but can once it is looked up again');
rollback to savepoint removed_channel;

select throws_ok($$insert into suggestion (channel_key, account_id, gurdwara_location_name) values ('eee', '11111111-1111-4111-8111-111111111111', '')$$,
  '23514', null, 'an empty Gurdwara name in a suggestion is stored as null, not ''''');
select throws_like($$insert into suggestion (channel_key, account_id, gurdwara_location_address) values ('eee', '11111111-1111-4111-8111-111111111111', '')$$,
  '%street_address%', 'an empty street address in a suggestion is stored as null, not ''''');
select throws_ok($$delete from channel where channel_id = 800000001$$, '23514', null, 'channels are never deleted');

-- Location
select throws_like($$update app_user set gps_latitude = 10 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '%app_user_gps_set_together%', 'latitude and longitude are set together');
select throws_like($$update app_user set gps_longitude = 10 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '%app_user_gps_set_together%', 'nor a longitude without a latitude');
select lives_ok($$update app_user set place_id = 900000001 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  'a user can choose a place');
select throws_like($$update app_user set gps_latitude = 10, gps_longitude = 10 where account_id = '11111111-1111-4111-8111-111111111111'$$,
  '%app_user_gps_or_place%', 'never a GPS point and a place together');
select throws_ok($$delete from place where place_id = 900000001$$, '23503', null, 'a chosen place can''t be deleted');

-- Saved channels: at most 200
set constraints all deferred;
insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url) overriding system value
  select 810000000 + n, 'UC-many-' || n, 'Many ' || n, 'many' || n, 'https://x/' || n from generate_series(1, 201) n;
insert into channel_display_name select 810000000 + n, 'en', 'Many ' || n from generate_series(1, 201) n;
set constraints all immediate;
select lives_ok($$insert into saved_channel (account_id, channel_id)
  select '11111111-1111-4111-8111-111111111111', 810000000 + n from generate_series(1, 200) n$$, '200 saved channels are fine');
select throws_ok($$insert into saved_channel (account_id, channel_id) values ('11111111-1111-4111-8111-111111111111', 810000201)$$,
  'P0001', 'saved_channel_limit', 'the 201st is refused');
select lives_ok($$insert into saved_channel (account_id, channel_id, notify) values ('11111111-1111-4111-8111-111111111111', 810000001, true)
  on conflict (account_id, channel_id) do update set notify = true$$, 'a bell can still be turned on at the limit');
insert into saved_channel (account_id, channel_id) values ('33333333-3333-4333-8333-333333333333', 810000201);
select throws_ok($$update saved_channel set account_id = '11111111-1111-4111-8111-111111111111'
  where account_id = '33333333-3333-4333-8333-333333333333'$$, 'P0001', 'saved_channel_limit', 'a merge keeps to the limit too');
select throws_ok($$insert into saved_channel (account_id, channel_id)
  select '33333333-3333-4333-8333-333333333333', 810000000 + n from generate_series(1, 200) n$$,
  'P0001', 'saved_channel_limit', 'one large insert can''t pass the limit');

-- Only an active channel can be saved
update channel set status = 'removed' where channel_id in (810000003, 810000201);
select throws_like($$insert into saved_channel (account_id, channel_id) values ('22222222-2222-4222-8222-222222222222', 810000003)$$,
  '%saved_channel_not_active%', 'a removed channel can''t be saved');
select lives_ok($$insert into saved_channel (account_id, channel_id, notify) values ('33333333-3333-4333-8333-333333333333', 810000201, true)
  on conflict (account_id, channel_id) do update set notify = true$$, 'one saved before it was removed stays, and its bell can change');

-- An account merge relies on these: a channel saved in both accounts can't simply be moved
insert into saved_channel (account_id, channel_id) values
  ('55555555-5555-4555-8555-555555555555', 810000002), ('22222222-2222-4222-8222-222222222222', 810000002);
select throws_like($$update saved_channel set account_id = '22222222-2222-4222-8222-222222222222'
  where account_id = '55555555-5555-4555-8555-555555555555' and channel_id = 810000002$$,
  '%saved_channel_pkey%', 'a channel saved in both accounts isn''t moved twice');

-- Suggestions: 5 in 24 hours, one pending per channel
insert into suggestion (channel_key, account_id, submitted_at)
  values ('old', '33333333-3333-4333-8333-333333333333', now() - interval '25 hours');
select lives_ok($$insert into suggestion (channel_key, account_id)
  select 'new' || n, '33333333-3333-4333-8333-333333333333' from generate_series(1, 5) n$$,
  'five suggestions are fine: ones older than 24 hours don''t count');
select throws_ok($$insert into suggestion (channel_key, account_id) values ('new6', '33333333-3333-4333-8333-333333333333')$$,
  'P0001', 'suggestion_limit', 'the sixth is refused');
select throws_ok($$insert into suggestion (channel_key, account_id, submitted_at)
  values ('ppp', '11111111-1111-4111-8111-111111111111', now()), ('ppp', '11111111-1111-4111-8111-111111111111', now())$$,
  '23505', null, 'one pending suggestion per channel and account');
select lives_ok($$insert into suggestion (channel_key, account_id) values ('sharedkey', '11111111-1111-4111-8111-111111111111'), ('sharedkey', '22222222-2222-4222-8222-222222222222')$$,
  'two accounts can each have one pending for the same channel');
select throws_ok($$update suggestion set review_status = 'approved' where channel_key = 'new1'$$,
  '23514', null, 'an approved suggestion needs its channel and action');

-- Channel_Key is a handle or a channel ID
select lives_ok($$insert into suggestion (channel_key, account_id) values ('UCsomeChannelId', '11111111-1111-4111-8111-111111111111')$$,
  'a channel ID is a Channel_Key');
select throws_like($$insert into suggestion (channel_key, account_id) values ('GurdwaraNE', '11111111-1111-4111-8111-111111111111')$$,
  '%suggestion_channel_key_is_handle_or_id%', 'a handle is lowercase');
select throws_like($$insert into suggestion (channel_key, account_id) values ('@gurdwarane', '11111111-1111-4111-8111-111111111111')$$,
  '%suggestion_channel_key_is_handle_or_id%', 'a handle has no @');
select throws_like($$insert into suggestion (channel_key, account_id) values ('ab', '11111111-1111-4111-8111-111111111111')$$,
  '%suggestion_channel_key_is_handle_or_id%', 'a handle has at least 3 characters');
select throws_like($$update channel set youtube_handle = 'ab' where channel_id = 800000001$$,
  '%youtube_handle%', 'so does a channel''s handle');

-- Suggestion links match their status
insert into admin_action (action_type, details) values ('reject_suggestion', 'test reject'), ('approve_suggestion', 'test approve');
select lives_ok($$insert into suggestion (channel_key, account_id, review_status, action_id)
  values ('rejected1', '11111111-1111-4111-8111-111111111111', 'rejected', (select action_id from admin_action where details = 'test reject'))$$,
  'a rejected suggestion links the action that decided it');
select throws_like($$insert into suggestion (channel_key, account_id, review_status) values ('rejected2', '11111111-1111-4111-8111-111111111111', 'rejected')$$,
  '%suggestion_links_match_status%', 'a rejected suggestion needs its action');
select lives_ok($$insert into suggestion (channel_key, account_id, review_status, channel_id, action_id)
  values ('approved1', '11111111-1111-4111-8111-111111111111', 'approved', 800000001, (select action_id from admin_action where details = 'test approve'))$$,
  'an approved suggestion links its channel and action');
select lives_ok($$insert into suggestion (channel_key, account_id, review_status, channel_id, action_id)
  values ('duplicate1', '11111111-1111-4111-8111-111111111111', 'duplicate', 800000001, (select action_id from admin_action where details = 'test approve'))$$,
  'a duplicate links its channel and the approval that marked it');
select throws_like($$insert into suggestion (channel_key, account_id, review_status, channel_id) values ('duplicate3', '22222222-2222-4222-8222-222222222222', 'duplicate', 800000001)$$,
  '%suggestion_links_match_status%', 'a duplicate needs the action that marked it');
select throws_like($$insert into suggestion (channel_key, account_id, review_status) values ('duplicate2', '22222222-2222-4222-8222-222222222222', 'duplicate')$$,
  '%suggestion_links_match_status%', 'a duplicate needs its channel');
select throws_like($$insert into suggestion (channel_key, account_id, channel_id) values ('pending1', '22222222-2222-4222-8222-222222222222', 800000001)$$,
  '%suggestion_links_match_status%', 'a pending suggestion links nothing yet');

-- Streams
select throws_ok($$insert into stream (video_id, title, channel_id, next_check_at) values ('aaaaaaaaaaa', 't', 800000001, null)$$,
  '23514', null, 'a watched stream always has a next check');
select throws_ok($$insert into stream (video_id, title, channel_id) values ('short', 't', 800000001)$$,
  '23514', null, 'a video ID has 11 characters');
select throws_ok($$insert into stream (video_id, title, channel_id, actual_end, next_check_at, last_checked_at)
  values ('aaaaaaaaaaa', 't', 800000001, now(), null, now())$$, '23514', null, 'a stream can''t end before it starts');
select lives_ok($$insert into stream (video_id, title, channel_id) values ('eeeeeeeeeee', 't', 800000001)$$,
  'a just-discovered stream gets a next check');
select lives_ok($$insert into stream (video_id, title, channel_id, actual_start, actual_end, next_check_at, last_checked_at)
  values ('ccccccccccc', 't', 800000001, now() - interval '2 hours', now() - interval '1 hour', null, now())$$,
  'an ended stream, checked, with no next check');
select throws_like($$insert into stream (video_id, title, channel_id, actual_start, actual_end, next_check_at, last_checked_at)
  values ('ddddddddddd', 't', 800000001, now() - interval '2 hours', now() - interval '1 hour', now(), now())$$,
  '%stream_next_check_while_watched%', 'an ended stream has no next check');
select throws_like($$insert into stream (video_id, title, channel_id, stop_reason, last_checked_at)
  values ('ddddddddddd', 't', 800000001, 'never_started', now())$$,
  '%stream_next_check_while_watched%', 'a stopped stream has no next check');
select throws_like($$insert into stream (video_id, title, channel_id, actual_start, actual_end, next_check_at, last_checked_at)
  values ('ddddddddddd', 't', 800000001, now() - interval '2 hours', now() - interval '1 hour', null, null)$$,
  '%stream_finished_was_checked%', 'a finished stream was checked at least once');

-- Only an active channel has streams
savepoint removing;
select lives_ok($$update channel set status = 'removed' where channel_id = 800000001$$, 'a channel with streams can be removed');
select is_empty($$select 1 from stream where channel_id = 800000001$$, 'its streams are deleted with the removal, finished ones too');
select throws_like($$insert into stream (video_id, title, channel_id) values ('fffffffffff', 't', 800000001)$$,
  '%stream_channel_not_active%', 'a late ping can''t add a stream to a removed channel');
insert into stream (video_id, title, channel_id) values ('ggggggggggg', 't', 810000005);
select throws_like($$update stream set channel_id = 800000001 where video_id = 'ggggggggggg'$$,
  '%stream_channel_not_active%', 'nor can one move to it');
select lives_ok($$update channel set status = 'active' where channel_id = 800000001$$, 'the channel can be restored');
select lives_ok($$insert into stream (video_id, title, channel_id) values ('fffffffffff', 't', 800000001)$$, 'and then has streams again');
rollback to savepoint removing;

-- WebSub subscriptions
select lives_ok($$insert into websub_subscription (channel_id) values (810000001)$$, 'a pending subscription needs no lease');
select lives_ok($$insert into websub_subscription (channel_id, lease_expiry, status) values (800000001, now() + interval '5 days', 'active')$$,
  'an active subscription with a lease');
select throws_like($$update websub_subscription set lease_expiry = null where channel_id = 800000001$$,
  '%websub_active_has_lease%', 'an active subscription needs a lease');

-- Admin actions link only what their type records
select throws_like($$insert into admin_action (action_type, details) values ('remove_channel', 'x')$$,
  '%admin_action_links_match_type%', 'a channel action needs its channel');
select throws_like($$insert into admin_action (action_type, details, channel_id) values ('add_gurdwara_record', 'x', 800000001)$$,
  '%admin_action_links_match_type%', 'a Gurdwara action links no channel');
select throws_like($$insert into admin_action (action_type, details, channel_id) values ('approve_suggestion', 'x', 800000001)$$,
  '%admin_action_links_match_type%', 'a suggestion action links no channel');
select lives_ok($$insert into admin_action (action_type, details) values ('delete_gurdwara_record', 'x')$$,
  'deleting a Gurdwara record may have no link, since the record is gone');
select lives_ok($$insert into admin_action (action_type, details, channel_id) values ('edit_channel', 'x', 800000001)$$,
  'a channel action with its channel');

-- English details are kept, and places in use are kept
set constraints all deferred;
insert into place values (900000002, 11, 11, 3000), (900000003, 12, 12, 2000);
insert into place_details values
  (900000002, 'en', 'Keepville', null, 'Testland'), (900000002, 'pa', 'ਕੀਪਵਿਲ', null, 'ਟੈਸਟਲੈਂਡ'),
  (900000003, 'en', 'Unusedville', null, 'Testland');
create temp table kept as
  with g as (insert into gurdwara (latitude, longitude, place_id) values (11.1, 11.1, 900000002) returning gurdwara_id)
  select gurdwara_id from g;
insert into channel (channel_id, youtube_channel_id, youtube_title, youtube_handle, logo_url, gurdwara_id)
  overriding system value select 800000002, 'UC-test-2', 'Test 2', 'test2', 'https://x/2', gurdwara_id from kept;
insert into channel_display_name values (800000002, 'en', 'Test 2');
insert into gurdwara_details select gurdwara_id, l, 'Kept Gurdwara', '2 Test St' from kept, (values ('en'::app_language), ('pa')) v(l);
set constraints all immediate;
select throws_like($$delete from gurdwara_details where language = 'en' and gurdwara_id = (select gurdwara_id from kept)$$,
  '%has no English details%', 'a Gurdwara record keeps its English details');
select throws_like($$delete from place_details where place_id = 900000002 and language = 'en'$$,
  '%has no English details%', 'a place keeps its English details');
select throws_like($$delete from place where place_id = 900000002$$,
  '%gurdwara_place_id_fkey%', 'a place with a Gurdwara record isn''t deleted');
select lives_ok($$delete from place where place_id = 900000003$$, 'an unused place can be deleted');

-- Admin actions: the other ways to break the links rule
select lives_ok($$insert into admin_action (action_type, details, gurdwara_id) select 'edit_gurdwara_record', 'kept', gurdwara_id from kept$$,
  'a Gurdwara action with its record');
select throws_like($$insert into admin_action (action_type, details) values ('add_gurdwara_record', 'x')$$,
  '%gurdwara_action_needs_record%', 'adding a Gurdwara record links it');
select throws_like($$insert into admin_action (action_type, details) values ('edit_gurdwara_record', 'x')$$,
  '%gurdwara_action_needs_record%', 'so does editing one');
select lives_ok($$insert into admin_action (action_type, details) values ('reject_suggestion', 'x')$$, 'a suggestion action with no links');
select throws_like($$insert into admin_action (action_type, details, channel_id, gurdwara_id) select 'edit_channel', 'x', 800000002, gurdwara_id from kept$$,
  '%admin_action_links_match_type%', 'a channel action links no Gurdwara record');
select throws_like($$insert into admin_action (action_type, details, gurdwara_id) select 'approve_suggestion', 'x', gurdwara_id from kept$$,
  '%admin_action_links_match_type%', 'a suggestion action links no Gurdwara record');

-- Devices
select lives_ok($$insert into client (client_id, push_id, platform, account_id) values (gen_random_uuid(), 'push-test-1', 'android', '11111111-1111-4111-8111-111111111111')$$,
  'a device with its Push_ID');
select throws_like($$insert into client (client_id, platform, account_id) values (gen_random_uuid(), 'ios', '11111111-1111-4111-8111-111111111111')$$,
  '%"push_id"%not-null%', 'a device needs a Push_ID');
select throws_like($$insert into client (client_id, push_id, platform, account_id) values (gen_random_uuid(), 'push-test-1', 'ios', '11111111-1111-4111-8111-111111111111')$$,
  '%client_push_id_key%', 'two devices never share a Push_ID');

-- Logs
insert into notification (type, topic, result, suggestion_id)
  select 'new_suggestion', 'admins', 'sent', suggestion_id from suggestion where channel_key = 'new1';
select throws_like($$insert into notification (type, topic, result, channel_id) values ('go_live', 't', 'sent', 800000001)$$,
  '%notification_stores_what_its_type_records%', 'a go-live notification links no channel');
select lives_ok($$insert into notification (type, topic, result, video_id) values ('go_live', 'ch_800000001_en', 'sent', 'eeeeeeeeeee')$$,
  'a go-live notification: a topic and its stream');
select throws_like($$insert into notification (type, topic, result) values ('go_live', 'ch_800000001_en', 'sent')$$,
  '%go_live_needs_stream%', 'a go-live notification needs its stream');
select throws_like($$insert into notification (type, result, video_id) values ('go_live', 'sent', 'eeeeeeeeeee')$$,
  '%notification_stores_what_its_type_records%', 'a go-live notification needs its topic');
select lives_ok($$insert into notification (type, topic, result, suggestion_id)
  values ('new_suggestion', 'admins', 'sent', (select suggestion_id from suggestion where channel_key = 'rejected1'))$$,
  'a new-suggestion notification: a topic and its suggestion');
select throws_like($$insert into notification (type, result) values ('new_suggestion', 'sent')$$,
  '%notification_stores_what_its_type_records%', 'a new-suggestion notification needs its topic');
select lives_ok($$insert into notification (type, result, suggestion_id)
  values ('suggestion_approved', 'sent', (select suggestion_id from suggestion where channel_key = 'approved1'))$$,
  'an approved notification: only its suggestion');
select throws_like($$insert into notification (type, topic, result) values ('suggestion_approved', 'admins', 'sent')$$,
  '%notification_stores_what_its_type_records%', 'an approved notification has no topic');
select lives_ok($$insert into notification (type, result, account_id, channel_id) values ('channel_restored', 'sent', '11111111-1111-4111-8111-111111111111', 800000001)$$,
  'a restored notification: its account and channel');
select throws_like($$insert into notification (type, result, account_id) values ('channel_restored', 'sent', '11111111-1111-4111-8111-111111111111')$$,
  '%notification_stores_what_its_type_records%', 'a restored notification needs its channel');
select throws_ok($$update notification set result = 'failed'$$, '23514', null, 'notifications are never edited');
select throws_like($$update notification set video_id = 'ccccccccccc' where video_id = 'eeeeeeeeeee'$$,
  '%can only be emptied%', 'a notification''s link is never pointed elsewhere');
select throws_like($$update admin_action set admin_id = '22222222-2222-4222-8222-222222222222' where details = 'kept'$$,
  '%can only be emptied%', 'an admin action''s link is never filled in later');
select throws_ok($$update admin_action set details = 'changed'$$, '23514', null, 'admin actions are never edited');
select throws_ok($$delete from admin_action$$, '23514', null, 'admin actions are never deleted');

-- Deleting accounts and admin rights
insert into client (client_id, push_id, platform, account_id) values (gen_random_uuid(), 'push-test-3', 'ios', '33333333-3333-4333-8333-333333333333');
insert into notification (type, result, account_id, channel_id) values ('channel_restored', 'sent', '33333333-3333-4333-8333-333333333333', 800000002);
select lives_ok($$delete from auth.users where id = '33333333-3333-4333-8333-333333333333'$$, 'a user account can be deleted');
select is_empty($$select 1 from account where account_id = '33333333-3333-4333-8333-333333333333'
  union all select 1 from suggestion where account_id = '33333333-3333-4333-8333-333333333333'
  union all select 1 from saved_channel where account_id = '33333333-3333-4333-8333-333333333333'
  union all select 1 from client where account_id = '33333333-3333-4333-8333-333333333333'$$, 'everything linked to it is deleted');
select is((select count(*)::int from notification where topic = 'admins' and suggestion_id is null), 1, 'the notification stays, with its link emptied');
select is((select account_id from notification where channel_id = 800000002), null, 'so does a restored notification');
select lives_ok($$delete from admin where account_id = '22222222-2222-4222-8222-222222222222'$$, 'admin rights can be removed');
select is((select admin_id from admin_action where details = 'test'), null, 'the log''s link to the admin is emptied');
select lives_ok($$delete from auth.users where id = '22222222-2222-4222-8222-222222222222'$$, 'then the account can be deleted');

select * from finish();
rollback;
