# Live status checking strategy

Dec 29, 2026

Go-live alerts are checked every minute, and everything else is checked as often as the daily quota allows. The scheduler spends about 6 batched `videos.list` calls per minute and slows down low-priority checks first when demand is high.

This page is the one place for how YouTube is watched and when a go-live alert is sent. The requirements (FR-21 to FR-27) and the [Conceptual ERD](conceptual-erd.md) point here rather than repeating these rules.

![Live status checking: rssBackup, the WebSub callback and syncSubscriptions keep the tracked videos up to date; checkStreams checks them with videos.list, then sends a live update over Realtime Broadcast and go-live alerts through FCM](../diagrams/live-status-checking.drawio.svg)

The editable source is [live-status-checking.drawio.svg](../diagrams/live-status-checking.drawio.svg); open it in draw.io to change it.

## What each YouTube source can tell us

| Source | Quota cost | Tells us | Can't tell us |
| --- | --- | --- | --- |
| WebSub (push) | Free | A video was posted, updated or deleted, within seconds | Whether it is live, when it goes live, when it ends |
| RSS feed (poll) | Free | The same entries as WebSub; backup for missed pings | Live status of any kind |
| `videos.list` with `liveStreamingDetails` | 1 unit per call of up to 50 IDs | `scheduledStartTime`, `actualStartTime`, `actualEndTime`; missing video = deleted or private | Nothing new on its own: it needs the video IDs |
| `search.list` | Own bucket of 100 calls/day | Live videos per channel | Too limited for polling; not used |

WebSub and RSS find video IDs. Only `videos.list` gives the real status: `actualStartTime` set and no `actualEndTime` = live now; `actualEndTime` set = ended.

## WebSub subscriptions and channel details

- **Lease:** YouTube's hub (`pubsubhubbub.appspot.com`) grants 5-day leases (432,000 seconds) and reports the lease it granted in its verification request. We ask for 5 days and store whatever lease the hub reports, so a change on YouTube's side doesn't break renewals.
- **Subscriptions:** `syncSubscriptions` sends every request to the hub. Each hourly run subscribes channels with no active lease (added, restored, or whose lease lapsed or failed), renews every lease that ends within about 2 days, and unsubscribes removed channels that are still subscribed. When the admin adds, restores or removes a channel (approving a suggestion included), it also runs straight away for just that channel. With 5-day leases, each channel renews about every 3 days, and because channels were added at different times, renewals are spread across the day. A failed request is retried the next hour; a failed renewal still has about 2 days to spare.
- **Channel details:** each run also refreshes the YouTube title, @handle and logo URL of the channels it subscribed or renewed, with one `channels.list` call per 50 channels (1 unit each, added to the quota counter like every other call; see [Adapting to load](#adapting-to-load)). Stored YouTube data is therefore never more than about 3 days old, well within the 30 days YouTube's developer policies allow before it must be refreshed or deleted.
- **Removed channels:** a removed channel (FR-37) is unsubscribed as above, its feed is no longer read and its videos are no longer checked. Restoring it subscribes it again, with a first read.
- **First read:** WebSub only reports future uploads, so a channel that is added or restored, or re-subscribed after its subscription lapsed or failed, also has its RSS feed read once straight away: `syncSubscriptions` has `rssBackup` read just that channel's feed; those videos are checked like any other newly found video: in an early batch unless today's quota is ahead of budget, otherwise in the next minute run (see [Check intervals by state](#check-intervals-by-state)).
- **RSS backup:** every active channel's feed is read every 10 minutes, with requests spread evenly across the window; a 404 is retried next run. Entries for unknown videos published more than 30 days ago are skipped (see [Check intervals by state](#check-intervals-by-state)).

## Budget

- Default quota: 10,000 units/day, reset at midnight Pacific (1 a.m. Edmonton time). Every YouTube Data API call we make costs 1 unit: `videos.list` for status checks and `channels.list` for channel details and lookups. `videos.list`, and `channels.list` by channel ID, take up to 50 IDs per call; a lookup by @handle takes one.
- 10,000 ÷ 1,440 minutes ≈ 6.9 units/minute.
- About 10–15% is kept in reserve for early batches (`videos.list`), retries, channel lookups and the channel-details refresh (both `channels.list`).
- Working budget for the minute checks: about 6 `videos.list` calls/minute of up to 50 IDs each, or 300 video checks/minute.

Checking videos one at a time (one `videos.list` call per video) would cost 1,000 units/minute with 1,000 live videos (1.44 million/day), so every check is batched. The channel-details refresh is batched the same way: one `channels.list` call covers up to 50 channels.

## Check intervals by state

| Video state | Check every | Priority (1 = highest) |
| --- | --- | --- |
| Just discovered (WebSub or RSS) | Early batch \~15 s after it is found, unless ahead of budget; otherwise the next minute run | 1 |
| Upcoming, scheduled start passed less than 2 h ago, not live yet | 1 min | 1 |
| Upcoming, starts within \~2 h | 1 min | 2 |
| Live now | 5 min | 3 |
| Upcoming, starts in 2–24 h | 15 min | 4 |
| Upcoming, scheduled start passed 2–24 h ago, not live yet | 15 min | 4 |
| Upcoming, starts in more than 24 h | 60 min | 5 |

The go-live moment drives the notification, so priorities 1–2 come first. Detecting the end only takes the channel out of "Live now" and removes its Watch live button, so a few minutes' delay is acceptable.

**Which found videos are tracked:** a WebSub ping or RSS entry is handled like this:

- **Deleted (WebSub's deleted-entry ping) for a tracked video:** its Next_Check_At is set to now, so the next check run finds it missing and stops watching it (Stop_Reason: unavailable). A deleted-entry ping for an unknown video is ignored.
- **Already tracked (any other ping or entry):** not added again. WebSub can ping more than once for the same video, and the RSS feed repeats entries the pings already gave.
- **Unknown, published more than 30 days ago:** ignored. That is the same 30 days that ended and stopped rows are kept ([Go-live alerts](#go-live-alerts), rule 6), so a video whose row was deleted isn't checked again every month. A channel's first read is the exception: it checks every entry, because an upcoming stream scheduled long ago may be among them.
- **Any other unknown video:** added as just discovered.

**Newly found videos** (from WebSub or RSS) never get a separate call each. Many Gurdwaras go live without scheduling, and then the ping arrives at about the moment the stream starts, so these get a faster path:

1. The first newly found video, from a WebSub ping or an RSS read, queues one early batch for about 15 seconds later (a delayed job, since the regular check runs only once a minute). Videos found in the meantime join that same batch.
2. When it runs, the early batch checks every new ID at once and fills the spare slots in its calls as in [What each check run does](#what-each-check-run-does).
3. It runs unless today's quota is ahead of budget (see [Adapting to load](#adapting-to-load)). Otherwise the new IDs wait for the next minute run.
4. Only one early batch is queued at a time, and IDs it checked are skipped by the next minute run.

For an unscheduled stream this cuts the alert delay from up to about a minute to about 15 seconds.

## What each check run does

`checkStreams` runs every minute, and an early batch (above) runs the same steps for newly found videos. Only steps 1 and 2 differ.

1. Pick the videos to check. The minute run takes every tracked video whose Next_Check_At is now or earlier, sorted by priority. An early batch takes the newly found IDs, then those same due videos by priority, but only as many as fit in the calls its new IDs need. Either run also adds, for every channel with a stream in the run that could go live (upcoming or newly found), that channel's streams marked live that aren't in it yet, so the go-live decision has their fresh status ([Go-live alerts](#go-live-alerts), rule 2).
2. Split them into `videos.list` calls of up to 50 IDs. The minute run stops at this minute's budget; an early batch makes only the calls its new IDs need. The live streams added in step 1 go into empty slots first and need a call of their own only when every call is full. Each call adds 1 to the quota counter (see [Adapting to load](#adapting-to-load)).
3. Fill the empty slots in the last call with the upcoming videos checked longest ago (by Last_Checked_At), whatever their priority. A call costs 1 unit whether it holds 3 IDs or 50, so these checks are free.
4. Update each video from the response:
   - No `liveStreamingDetails` → an ordinary upload: stop watching it (Stop_Reason: not a live stream).
   - `actualStartTime` appears → it is live; decide whether to alert by the rules in [Go-live alerts](#go-live-alerts).
   - `actualEndTime` appears → mark it ended and stop checking it.
   - Video missing from the response → deleted or made private (YouTube doesn't say which): stop watching it (Stop_Reason: unavailable).
   - `scheduledStartTime` changed → reschedule it.
5. Set each checked video's Last_Checked_At to now, and its next Next_Check_At from its new state.

A stopped video keeps its row, like an ended one, so a later ping or feed entry for it is recognised and not checked again.

## Go-live alerts

1. A go-live alert is sent when a **channel** goes from not live to live. That includes a channel that went offline and came back, which YouTube treats as a new video.
2. A check run decides alerts only after all its calls have returned. The channel's other streams marked live were checked in the same run (step 1 of [What each check run does](#what-each-check-run-does)), so a stream that already ended but isn't marked ended yet can't block the alert. The alert's stream title comes from the call that saw the stream go live.
3. A second stream going live while another on the same channel is live sends no alert; followers already know the channel is live, and the app shows both streams.
4. Each stream alerts at most once: its Notified_At is set before the alert is sent, and cleared only if FCM clearly rejects the send (NFR-9). A send that times out may still have been delivered, so it is not sent again, and automatic retries are turned off in any library used to send. What else prevents duplicates is in [Implementation notes](implementation-notes.md#no-duplicate-alerts).
5. A video first seen after it has ended is stored as ended and never alerts. One first seen already live alerts only if it started in the last 30 minutes.
6. Ended and stopped streams are kept 30 days, then deleted. Until then the row marks the video as already seen, because WebSub can ping late or twice and a channel's RSS feed always lists its latest 15 videos, however old. After that, the age rule in [Check intervals by state](#check-intervals-by-state) keeps the video from being checked again, and rule 5 keeps it from alerting if it is.
7. One alert is sent per language topic of the channel. Tapping it opens the stream that triggered it, by its video ID.
8. The check run (minute run or early batch) that sees the change does the sending itself, in this order: first one live update for open apps covering every channel whose live state changed in that run (NFR-25), then the go-live alerts. Sending the live update first means screens usually show the channel as live before the alert arrives. A run in which nothing changed sends nothing.

## Adapting to load

The scheduler compares the units used so far today with how much of the quota day has passed. Usage is tracked with our own counter in the database ([Physical data model](physical-data-model.md#a-table-outside-the-logical-model)): +1 per YouTube Data API call, whoever makes it (`videos.list` in `checkStreams` and the early batch, `channels.list` in `syncSubscriptions` and channel lookups), reset at midnight Pacific, because YouTube gives no quick live reading of quota used. Example: at 6 a.m. Pacific, a quarter of the day has passed, so about 2,500 units is on budget; 1,800 used is under budget, 3,000 is ahead.

- **Ahead of budget:** stretch lower-priority intervals, lowest priority first: far-off upcoming (priority 5, 60 → 120 min), then priority 4 (15 → 30 min), then live (priority 3, 5 → 10 → 15 min). No early batches run: newly found videos wait for the next minute run, still within a minute.
- **Under budget:** tighten them again; live can drop to 2–3 min so ended streams leave "Live now" sooner.
- **Never stretched:** priorities 1–2, the go-live checks. They lose only the early batch when ahead of budget.

## Edge cases

- **Streams that never start:** a stream that isn't live after its scheduled start is checked less often as time passes (see [Check intervals by state](#check-intervals-by-state)), and 24 h after its scheduled start it is no longer watched (Stop_Reason: never started). A stream the channel cancels without deleting it ends up here too.
- **Peaks:** Gurdwara streams cluster around the morning programme (Nitnem and Asa di Var, early morning) and the evening programme (Rehras Sahib, around sunset), in each Gurdwara's own time zone. In those hours many streams are about to start or live at once, so a peak minute can need more calls than the per-minute average. That is fine because [Adapting to load](#adapting-to-load) compares units used with time passed: quiet hours run under budget and leave room for the peaks. The [worst-case example](#worst-case-example) treats every minute as a peak minute, so its daily total is an upper bound.
- **Early starts:** a stream can go live hours before its scheduled time. The spare slots in step 3 of [What each check run does](#what-each-check-run-does) recheck upcoming streams for free, longest-checked first. While there are fewer upcoming streams than spare slots each minute, each is still checked about once a minute. With more, the gap grows: in the worst-case example, 200 far-off streams share 10 spare slots, so each is checked about every 20 minutes. It is never longer than its interval in the table (stretched when ahead of budget).

## Worst-case example

With 1,000 live videos, 40 about to start and 200 far off:

| Group | Checks per minute | Calls per minute |
| --- | --- | --- |
| Live (every 5 min) | 200 | 4 |
| About to start (every 1 min) | 40 | 1 (10 spare slots filled) |
| Far off (every 60 min) | \~3 | 0 (covered by spare slots) |
| **Total** | \~243 | **\~5 (\~7,200 units/day if every minute were like this)** |

This fits the 10,000 default. If demand grows past it, priorities 3–5 (live, 2–24 h and far-off checks) slow down before any go-live alert is missed.

## Getting more quota

- Extra quota is free but requires passing a YouTube API compliance audit; requests that don't meet the requirements may be denied.
- The request form asks for expected growth, the arithmetic behind the quota needed, and daily call and peak patterns. Google publishes no review timeline.
- Plan: launch on the 10,000 default, then apply once the app is live with a privacy policy, using the numbers above.
- Not allowed: spreading calls across several Google Cloud projects to get more quota. It breaks YouTube's terms and can get the app banned.

## Sources

- [YouTube Data API: Subscribe to push notifications](https://developers.google.com/youtube/v3/guides/push_notifications)
- [W3C WebSub](https://www.w3.org/TR/websub/) (leases and renewal)
- [YouTube API Services: Developer Policies](https://developers.google.com/youtube/terms/developer-policies)

- [YouTube Data API: Quota costs](https://developers.google.com/youtube/v3/determine_quota_cost)
- [YouTube Data API: Quota and compliance audits](https://developers.google.com/youtube/v3/guides/quota_and_compliance_audits)
- [Audited developer quota request form](https://support.google.com/youtube/contact/yt_api_audited_developer_requests_form)
