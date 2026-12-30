-- Derived values, worked out when read. Each view runs with the reader's own access
-- rules (security_invoker).

-- Where each user's distances are measured from, and the town to name. Empty
-- location_source: no location is set. Each name is in the account's language, or in
-- English when it isn't known in that language (FR-16).
create view public.user_location with (security_invoker = on) as
select
  u.account_id,
  case
    when u.gps_latitude is not null then 'gps'
    when u.place_id is not null then 'place'
  end::public.location_source as location_source,
  coalesce(u.gps_latitude, chosen.latitude) as origin_latitude,
  coalesce(u.gps_longitude, chosen.longitude) as origin_longitude,
  town.place_id as town_place_id,
  coalesce(own_language.place_name, english.place_name) as town_name,
  coalesce(own_language.region, english.region) as town_region,
  coalesce(own_language.country, english.country) as town_country
from public.app_user u
join public.account a on a.account_id = u.account_id
left join public.place chosen on chosen.place_id = u.place_id
left join lateral (
  select p.place_id
  from public.place p
  order by private.map_point(p.latitude, p.longitude)
    operator(extensions.<->) private.map_point(u.gps_latitude, u.gps_longitude)
  limit 1
) nearest on u.gps_latitude is not null
cross join lateral (select coalesce(u.place_id, nearest.place_id) as place_id) town
left join public.place_details own_language
  on own_language.place_id = town.place_id and own_language.language = a.language
left join public.place_details english
  on english.place_id = town.place_id and english.language = 'en';

-- Each stream with its State and Cover_URL.
create view public.stream_with_state with (security_invoker = on) as
select
  s.video_id,
  s.channel_id,
  s.title,
  case
    when s.stop_reason is not null then 'stopped'
    when s.actual_end is not null then 'ended'
    when s.actual_start is not null then 'live'
    else 'upcoming'
  end::public.stream_state as state,
  s.scheduled_start,
  s.actual_start,
  s.actual_end,
  'https://i.ytimg.com/vi/' || s.video_id || '/hqdefault.jpg' as cover_url
from public.stream s;

-- Each channel's Is_Live and Next_Scheduled_Start. A removed channel's videos are no
-- longer checked, so it never shows as live.
create view public.channel_live with (security_invoker = on) as
select
  c.channel_id,
  c.status = 'active' and exists (
    select from public.stream s
    where s.channel_id = c.channel_id
      and s.actual_start is not null and s.actual_end is null and s.stop_reason is null
  ) as is_live,
  case when c.status = 'active' then (
    select min(s.scheduled_start) from public.stream s
    where s.channel_id = c.channel_id
      and s.actual_start is null and s.stop_reason is null
      and s.scheduled_start > now()
  ) end as next_scheduled_start
from public.channel c;
