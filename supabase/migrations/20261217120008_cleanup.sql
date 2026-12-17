-- The daily cleanup of old rows (docs/tech-stack.md, "Scheduled jobs"). Links to a
-- deleted row in NOTIFICATION are emptied by its foreign keys.

create function private.cleanup_old_rows()
returns void language sql security definer set search_path = ''
as $$
  delete from public.notification where sent_at < now() - interval '7 days';
  -- Ended and stopped streams have no next check; their last one is when they finished.
  delete from public.stream
  where next_check_at is null and last_checked_at < now() - interval '30 days';
$$;

revoke all on function private.cleanup_old_rows() from public;

-- 09:17 UTC, the middle of the night in Alberta.
select cron.schedule('cleanup', '17 9 * * *', 'select private.cleanup_old_rows()');
