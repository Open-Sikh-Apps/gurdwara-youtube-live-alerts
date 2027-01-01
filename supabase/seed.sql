-- Made-up sample rows for local development: the small world of the logical diagram
-- (docs/logical-data-model.md, "Tabular representation"), with times relative to now.
-- One block, so it is one transaction: a Gurdwara record and its channel need each other.
do $$
declare
  u1 constant uuid := '00000000-0000-4000-8000-000000000001';
  u2 constant uuid := '00000000-0000-4000-8000-000000000002';
  u3 constant uuid := '00000000-0000-4000-8000-000000000003';
  calgary constant int := 5913490;
  edmonton constant int := 5946768;
  north_east int;
  south_side int;
  channel_a int;
  channel_b int;
  channel_c int;
  channel_d int;
  approval bigint;
  approved_suggestion bigint;
  pending_suggestion bigint;
begin
  insert into public.place (place_id, latitude, longitude, population) values
    (calgary, 51.050110, -114.085290, 1019942),
    (edmonton, 53.550140, -113.468710, 712391);
  insert into public.place_details (place_id, language, place_name, region, country) values
    (calgary, 'en', 'Calgary', 'Alberta', 'Canada'),
    (calgary, 'pa', 'ਕੈਲਗਰੀ', 'ਅਲਬਰਟਾ', 'ਕੈਨੇਡਾ'),
    (edmonton, 'en', 'Edmonton', 'Alberta', 'Canada');

  -- The sign-up trigger adds the ACCOUNT and USER rows.
  insert into auth.users (id, is_anonymous, raw_user_meta_data) values
    (u1, false, '{"language": "pa"}'),
    (u2, false, '{"language": "en"}'),
    -- An anonymous account, with nothing saved: only registered accounts can suggest (FR-14).
    ('00000000-0000-4000-8000-000000000004', true, '{"language": "en"}'),
    (u3, false, '{"language": "en"}');
  update public.app_user set gps_latitude = 51.080, gps_longitude = -113.983 where account_id = u1;
  update public.app_user set search_radius = 50, place_id = edmonton where account_id = u2;
  insert into public.admin (account_id) values (u3);
  insert into public.client (client_id, push_id, registered_at, platform, account_id) values
    ('00000000-0000-4000-9000-000000000001', 'sample-push-id-1', now() - interval '1 day', 'ios', u1),
    ('00000000-0000-4000-9000-000000000002', 'sample-push-id-2', now() - interval '9 days', 'android', u1),
    ('00000000-0000-4000-9000-000000000003', 'sample-push-id-3', now() - interval '3 days', 'android', u3);

  insert into public.gurdwara (latitude, longitude, place_id)
    values (51.100500, -113.960200, calgary) returning gurdwara_id into north_east;
  insert into public.gurdwara (latitude, longitude, place_id)
    values (53.470300, -113.410800, edmonton) returning gurdwara_id into south_side;
  insert into public.gurdwara_details (gurdwara_id, language, gurdwara_name, street_address) values
    (north_east, 'en', 'Gurdwara Sahib North East', '100 Sample Way NE'),
    (north_east, 'pa', 'ਗੁਰਦੁਆਰਾ ਸਾਹਿਬ ਨੌਰਥ ਈਸਟ', '100 ਸੈਂਪਲ ਵੇ NE'),
    (south_side, 'en', 'Gurdwara Sahib South Side', '200 Example Rd SW');

  insert into public.channel (youtube_channel_id, youtube_title, youtube_handle, logo_url, gurdwara_id)
    values ('UCsampleAAAAAAAAAAAAAAAA', 'Gurdwara Sahib North East Calgary LIVE', 'gsnortheast',
      'https://yt3.ggpht.com/sample-a', north_east) returning channel_id into channel_a;
  insert into public.channel (youtube_channel_id, youtube_title, youtube_handle, logo_url, gurdwara_id)
    values ('UCsampleBBBBBBBBBBBBBBBB', 'GS North East Hall 2', 'gsnortheasthall2',
      'https://yt3.ggpht.com/sample-b', north_east) returning channel_id into channel_b;
  insert into public.channel (youtube_channel_id, youtube_title, youtube_handle, logo_url)
    values ('UCsampleCCCCCCCCCCCCCCCC', 'Daily Kirtan Live', 'dailykirtanlive',
      'https://yt3.ggpht.com/sample-c') returning channel_id into channel_c;
  insert into public.channel (youtube_channel_id, youtube_title, youtube_handle, logo_url, gurdwara_id)
    values ('UCsampleDDDDDDDDDDDDDDDD', 'Gurdwara South Side Edmonton', 'gssouthside',
      'https://yt3.ggpht.com/sample-d', south_side) returning channel_id into channel_d;
  insert into public.channel_display_name (channel_id, language, name) values
    (channel_a, 'en', 'GS North East'),
    (channel_a, 'pa', 'ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ'),
    (channel_b, 'en', 'North East Hall 2'),
    (channel_c, 'en', 'Daily Kirtan'),
    (channel_d, 'en', 'GS South Side');
  insert into public.websub_subscription (channel_id, lease_expiry, status) values
    (channel_a, now() + interval '3 days', 'active'),
    (channel_b, now() + interval '4 days', 'active'),
    (channel_c, null, 'pending');

  insert into public.saved_channel (account_id, channel_id, notify) values
    (u1, channel_a, true),
    (u1, channel_d, true),
    (u2, channel_c, false);
  -- Removed after u1 saved it: only an active channel can be saved.
  update public.channel set status = 'removed' where channel_id = channel_d;

  insert into public.stream
    (video_id, title, stop_reason, notified_at, scheduled_start, actual_start, actual_end,
     priority, next_check_at, last_checked_at, channel_id) values
    ('a1B2c3D4e5F', 'Sukhmani Sahib Path', null, now() - interval '20 minutes', now() - interval '20 minutes',
     now() - interval '21 minutes', null, 3, now() + interval '5 minutes', now(), channel_a),
    ('g6H7i8J9k0L', 'Rehras Sahib', null, null, now() + interval '11 hours',
     null, null, 4, now() + interval '15 minutes', now(), channel_a),
    ('m1N2o3P4q5R', 'Asa Di Vaar', null, now() - interval '25 hours', null,
     now() - interval '25 hours', now() - interval '22 hours', 3, null, now() - interval '22 hours', channel_c),
    ('s6T7u8V9w0X', 'Evening Kirtan', 'never_started', null, now() - interval '35 hours',
     null, null, 4, null, now() - interval '11 hours', channel_b);

  insert into public.admin_action (action_type, performed_at, details, admin_id, gurdwara_id)
    values ('add_gurdwara_record', now() - interval '28 days',
      'Sample admin added the Gurdwara record: Gurdwara Sahib South Side', u3, south_side);
  insert into public.admin_action (action_type, performed_at, details, admin_id)
    values ('approve_suggestion', now() - interval '28 days',
      'Sample admin approved the suggestions for GS South Side', u3) returning action_id into approval;
  insert into public.admin_action (action_type, performed_at, details, admin_id, channel_id)
    values ('remove_channel', now() - interval '9 days',
      'Sample admin removed GS South Side: channel no longer streams', u3, channel_d);

  insert into public.suggestion
    (channel_key, gurdwara_location_name, gurdwara_location_address, note, submitted_at,
     review_status, account_id, channel_id, action_id)
    values ('gssouthside', 'Gurdwara South Side', 'Edmonton', 'Daily Nitnem live', now() - interval '29 days',
      'approved', u1, channel_d, approval) returning suggestion_id into approved_suggestion;
  -- Asked for the same channel while the first was pending, so the approval marked it duplicate.
  insert into public.suggestion (channel_key, submitted_at, review_status, account_id, channel_id, action_id)
    values ('gssouthside', now() - interval '28 days 12 hours', 'duplicate', u2, channel_d, approval);
  insert into public.suggestion (channel_key, gurdwara_location_name, submitted_at, account_id)
    values ('newgurdwarayyc', 'Gurdwara in Airdrie', now() - interval '2 days', u2)
    returning suggestion_id into pending_suggestion;

  insert into public.notification (type, topic, sent_at, result, video_id) values
    ('go_live', 'ch_' || channel_a || '_en', now() - interval '20 minutes', 'sent', 'a1B2c3D4e5F'),
    ('go_live', 'ch_' || channel_a || '_pa', now() - interval '20 minutes', 'sent', 'a1B2c3D4e5F');
  insert into public.notification (type, topic, sent_at, result, suggestion_id) values
    ('suggestion_approved', null, now() - interval '28 days', 'sent', approved_suggestion),
    ('new_suggestion', 'admins', now() - interval '2 days', 'sent', pending_suggestion);

  insert into public.youtube_quota_usage (quota_date, units_used)
    values ((now() at time zone 'America/Los_Angeles')::date, 1800);
end
$$;
