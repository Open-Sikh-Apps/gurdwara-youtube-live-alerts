-- The daily cleanup of old rows (docs/tech-stack.md, "Scheduled jobs"). Links to a
-- deleted row in NOTIFICATION are emptied by its foreign keys.
-- YouTube data is kept 29 days at most since YouTube last returned it. The job runs once a
-- day, so nothing passes the 30 days YouTube allows (docs/live-status-checking.md,
-- "Refreshing and deleting YouTube data").

create function private.cleanup_old_rows()
returns void language sql security definer set search_path = ''
as $$
  delete from public.notification where sent_at < now() - interval '7 days';
  -- Ended and stopped streams have no next check; their last one is when they finished.
  delete from public.stream
  where next_check_at is null and last_checked_at < now() - interval '29 days';
  -- A channel YouTube no longer returns loses its YouTube data and counts as removed, which
  -- also deletes its streams. Our own record of it stays.
  update public.channel
  set status = 'removed', youtube_channel_id = null, youtube_title = null,
    youtube_handle = null, logo_url = null, youtube_refreshed_at = null
  where youtube_refreshed_at < now() - interval '29 days';
  -- Without its YouTube ID a channel can't be subscribed or unsubscribed; the lease runs out.
  delete from public.websub_subscription
  where channel_id in (select channel_id from public.channel where youtube_channel_id is null);
$$;

revoke all on function private.cleanup_old_rows() from public;

-- 09:17 UTC, the middle of the night in Alberta.
select cron.schedule('cleanup', '17 9 * * *', 'select private.cleanup_old_rows()');
