# Initial discussion (history)

> **Out of date.** These are the first notes from Dec 1, 2026, kept as a record only. The current design is in the other files in this folder: see [Tech stack](tech-stack.md) and [Live status checking](live-status-checking.md).

*Early notes from Dec 1, kept as a record. The design has moved on: the current stack is in the Tech stack tab (Supabase, not Firestore or Cloud Functions), and check intervals are in the Live status checking tab.*

The server finds new streams cheaply, watches only the upcoming ones, and pushes an alert the moment one goes live.

```mermaid
flowchart TD
    YT[YouTube channels - ~50, linked to locations] -->|WebSub ping: new video / scheduled stream| HOOK[Cloud Function: WebSub callback]
    YT -->|RSS feeds, every 5-10 min, backup| RSS[Scheduled Function: RSS backup check]
    HOOK --> DB[(Firestore: upcoming stream video IDs)]
    RSS --> DB
    CRON[Scheduled Function: every 1 min] -->|reads saved IDs| DB
    CRON -->|1 batched videos.list call, up to 50 IDs = 1 unit| API[YouTube Data API v3]
    API -->|liveStreamingDetails: actualStartTime?| CRON
    CRON -->|went live: remove ID| DB
    CRON -->|went live| FCM[Firebase Cloud Messaging]
    FCM -->|push filtered by user's location & channels| APP[Users' app]
    RENEW[Scheduled Function: renew WebSub subscriptions every few days] --> YT
```

## How it works

1. **Discovery (free):** WebSub pings the server when a channel posts or schedules a stream. RSS feeds checked every 5–10 minutes catch any missed pings.
2. **Watch list:** Each upcoming stream's video ID is saved in Firestore. If a stream is already live when found, notify immediately.
3. **Go-live check (every minute):** One batched `videos.list` call with `part=liveStreamingDetails` for all saved IDs. Covers early and late starts.
4. **Notify:** When `actualStartTime` appears, send a push via FCM to users subscribed to that channel/location, then drop the ID.

## Key numbers

- Default quota: 10,000 units/day, resets midnight Pacific.
- `videos.list` batch of up to 50 IDs = 1 unit → once a minute ≈ 1,440 units/day.
- Avoid `search.list` with `eventType=live`: 100 units per call.
- Firebase Cloud Functions need the Blaze (pay-as-you-go) plan.

**Corrections (checked Dec 1, 2026):**

- `search.list` now has its own bucket: 100 calls/day, 1 unit each (no longer 100 units per call). Still far too few to poll 50 channels every minute, so the design is unchanged.
- Quota above the default 10,000 units/day requires a free YouTube API compliance audit, not just a request.
- Cloud Scheduler: $0.10/job/month, 3 jobs free per Google account; our 3 scheduled functions (1-min check, RSS backup, WebSub renewal) fit in that.

## RSS backup: how many channels?

YouTube publishes no quota for RSS feeds; the real limit is undocumented throttling (429/403 errors).

- **\~1 request per second:** about 600 channels per 10-minute cycle. Very safe.
- **A few requests in parallel:** a few thousand channels is realistic; slow down if 429s appear in the logs.

**Spread-out plan:**

1. Fetch feeds evenly across the 10-minute window instead of all at once; bursts are what trigger throttling.
2. A scheduled function runs up to about 9 minutes, so for large lists split channels into groups and check a different group each run.
3. Cloud Functions share outbound IP addresses with other users, so treat a failed fetch as normal and retry on the next run.
4. As the list grows, check busy channels more often and quiet ones every 30–60 minutes; RSS is only a backup to WebSub.

## WebSub: how many channels?

Google's push notification guide documents no cap on subscriptions, and developers report YouTube's WebSub as unlimited in practice (anecdotal, not official). The real limits are on our side:

- **Renewals:** each channel needs a subscribe request plus a hub verification every few days. Spread these out like the RSS checks; thousands at once could be throttled.
- **Callback:** must answer every ping quickly. Cloud Functions scale automatically, so thousands of channels are fine.
- **Reliability:** pings can occasionally go missing, which is why the RSS backup exists.

**RSS 404s:** developers have reported YouTube RSS feeds randomly returning 404 for active, public channels. The RSS backup should treat a 404 as a temporary failure and retry on the next run, never as a deleted channel.
