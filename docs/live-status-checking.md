# Live status checking strategy

Dec 3, 2026 · @Jasdeep Singh

Go-live alerts are checked every minute, and everything else is checked as often as the daily quota allows. The scheduler spends about 6 batched `videos.list` calls per minute and slows down low-priority checks first when demand is high.

## What each YouTube source can tell us

| Source | Quota cost | Tells us | Can't tell us |
| --- | --- | --- | --- |
| WebSub (push) | Free | A video was posted, updated or deleted, within seconds | Whether it is live, when it goes live, when it ends |
| RSS feed (poll) | Free | The same entries as WebSub; backup for missed pings | Live status of any kind |
| `videos.list` with `liveStreamingDetails` | 1 unit per call of up to 50 IDs | `scheduledStartTime`, `actualStartTime`, `actualEndTime`; missing video = deleted or private | Nothing new on its own: it needs the video IDs |
| `search.list` | Own bucket of 100 calls/day | Live videos per channel | Too limited for polling; not used |

WebSub and RSS find video IDs. Only `videos.list` gives the real status: `actualStartTime` set and no `actualEndTime` = live now; `actualEndTime` set = ended.

## Budget

- Default quota: 10,000 units/day, reset at midnight Pacific (1 a.m. Edmonton time).
- 10,000 ÷ 1,440 minutes ≈ 6.9 units/minute.
- About 10–15% is kept in reserve for ping-triggered checks, retries and channel lookups.
- Working budget: about 6 calls/minute, or 300 video checks/minute.

Checking videos one at a time would cost 1,000 units/minute with 1,000 live videos (1.44 million/day), so every check is batched.

## Check intervals by state

| Video state | Check every | Priority (1 = highest) |
| --- | --- | --- |
| Just discovered (WebSub or RSS) | Early batch \~15 s after the ping if under budget; otherwise the next minute's batch | 1 |
| Upcoming, scheduled start has passed, not live yet | 1 min | 1 |
| Upcoming, starts within \~2 h | 1 min | 2 |
| Live now | 5 min | 3 |
| Upcoming, starts in 2–24 h | 10–15 min | 4 |
| Upcoming, starts in more than 24 h | 60 min | 5 |

The go-live moment drives the notification, so priorities 1–2 come first. Detecting the end only clears the "Live now" badge, so a few minutes' delay is acceptable.

**New videos from WebSub or RSS** never get a separate call each. Many Gurdwaras go live without scheduling, and then the ping arrives at about the moment the stream starts, so these get a faster path:

1. The first ping queues one early batch for about 15 seconds later (a delayed job, since the regular check runs only once a minute). Pings in the meantime join that same batch.
2. When it runs, the early batch checks every new ID at once, plus spare slots as in step 3 below.
3. It runs only if today's quota is under budget (see Adapting to load). Otherwise the new IDs wait for the next minute's batch.
4. Only one early batch is queued at a time, and IDs it checked are skipped by the minute batch.

For an unscheduled stream this cuts the alert delay from up to about a minute to about 15 seconds.

## What the scheduler does each minute

1. Get every tracked video whose `nextCheckAt` is now or earlier, sorted by priority.
2. Split them into batches of 50, up to this minute's budget.
3. Fill the empty slots in the last batch with the upcoming videos checked longest ago, whatever their priority. A call costs 1 unit whether it holds 3 IDs or 50, so these checks are free.
4. Update each video from the response:
   - `actualStartTime` appears → send the notification and move it to "live".
   - `actualEndTime` appears → mark it ended and stop tracking it.
   - Video missing from the response → deleted or private, so drop it.
   - `scheduledStartTime` changed → reschedule it.
5. Set each checked video's next `nextCheckAt` from its new state.

## Adapting to load

The scheduler compares the units used so far today with how much of the quota day has passed. Usage is tracked with our own counter in the database: +1 per API call, reset at midnight Pacific, because YouTube gives no quick live reading of quota used. Example: at 6 a.m. Pacific, a quarter of the day has passed, so about 2,500 units is on budget; 1,800 used is under budget, 3,000 is ahead.

- **Ahead of budget:** stretch low-priority intervals in this order: far-off upcoming (60 → 120 min), then live (5 → 10 → 15 min).
- **Under budget:** tighten them again; live can drop to 2–3 min so badges clear sooner.
- **Never stretched:** priorities 1–2, the go-live checks.

## Edge cases

- **Streams that never start:** if a stream is still not live several hours after its scheduled time, back off to every 15 min, then drop it after about 24 h.
- **Duplicate pings:** WebSub can ping more than once for the same video; add a video only if its ID isn't already tracked.
- **Peaks:** Gurdwara streams cluster around Nitnem and Rehras times, so plan for those peaks, not the daily average.
- **Early starts:** a stream can go live hours before its scheduled time. The spare slots in step 3 recheck far-off upcoming streams for free, so at today's scale every upcoming stream is still checked about once a minute; the 60-minute interval only bites when the quota is tight.

## Worst-case example

With 1,000 live videos, 40 about to start and 200 far off:

| Group | Checks per minute | Calls per minute |
| --- | --- | --- |
| Live (every 5 min) | 200 | 4 |
| About to start (every 1 min) | 40 | 1 (10 spare slots filled) |
| Far off (every 60 min) | \~3 | 0 (covered by spare slots) |
| **Total** | \~243 | **\~5 (\~7,200 units/day)** |

This fits the 10,000 default. If demand grows past it, live and far-off checks slow down before any go-live alert is missed.

## Getting more quota

- Extra quota is free but requires passing a YouTube API compliance audit; requests that don't meet the requirements may be denied.
- The request form asks for expected growth, the arithmetic behind the quota needed, and daily call and peak patterns. Google publishes no review timeline.
- Plan: launch on the 10,000 default, then apply once the app is live with a privacy policy, using the numbers above.
- Not allowed: spreading calls across several Google Cloud projects to get more quota. It breaks YouTube's terms and can get the app banned.

## Sources

- [YouTube Data API: Quota costs](https://developers.google.com/youtube/v3/determine_quota_cost)
- [YouTube Data API: Quota and compliance audits](https://developers.google.com/youtube/v3/guides/quota_and_compliance_audits)
- [Audited developer quota request form](https://support.google.com/youtube/contact/yt_api_audited_developer_requests_form)
