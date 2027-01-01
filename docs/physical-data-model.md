# Physical data model

Dec 31, 2026

The physical model is the [Logical data model](logical-data-model.md) built in Supabase Postgres. The schema itself is the SQL in [`supabase/migrations`](../supabase/migrations), which is its only home; this page explains the choices behind it. How to run and test it locally is in the [database README](../supabase/README.md).

## Migrations

| File | Contents |
| --- | --- |
| `…01_setup` | Extensions (PostGIS, pg\_trgm, pg\_cron), the `private` schema, fixed-value types, domains for repeated column rules, the map point function |
| `…02_tables` | The 16 tables of the logical model and `youtube_quota_usage`, with their keys and checks |
| `…03_integrity_rules` | Triggers for the [integrity rules](logical-data-model.md#integrity-rules) that a key or check can't hold |
| `…04_indexes` | Foreign keys, the check schedule, distances and search |
| `…05_views` | Derived values |
| `…06_access_rules` | Row-level security and grants |
| `…07_live_updates` | Realtime topic policy and triggers |
| `…08_cleanup` | The daily cleanup of old rows |

## From the logical model to Postgres

| Topic | Choice | Why |
| --- | --- | --- |
| Names | Lowercase with underscores; USER is `app_user` | `USER` is a reserved word in Postgres |
| Values from a fixed list (Language, Status, Type and so on) | Postgres enum types | The generated TypeScript types list the exact values, and a new language is added in one place |
| Columns that share a rule | Domains: `latitude` and `longitude` (6 decimal places) for PLACE and GURDWARA, `gps_latitude` and `gps_longitude` (3 decimal places, NFR-31) for USER; `gurdwara_name` and `street_address` for GURDWARA_DETAILS and SUGGESTION; `youtube_channel_id`, `youtube_video_id` and `youtube_handle` wherever those appear; SUGGESTION's Channel_Key must fit `youtube_handle` or, when it starts with `UC`, `youtube_channel_id` | Each rule is written once, and the column types say what the columns hold |
| Search_Radius | 10, 25 or 50 km, 25 to start | The preset distances (FR-4) |
| ACCOUNT and USER rows | Added by a trigger when Supabase Auth creates the user, anonymous included; the app passes its language as sign-up metadata. A trigger refuses to delete a USER row while its account remains | Every account is a USER ([integrity rules](logical-data-model.md#integrity-rules)) |
| A CHANNEL row's YouTube data | Columns that can be empty, with one check that ties them to Status: all set for an active channel, and either all set or all empty for a removed one | The record outlives its YouTube data ([Live status checking](live-status-checking.md#refreshing-and-deleting-youtube-data)) |
| Streams only on an active channel | One trigger deletes a channel's streams when it is removed, and another refuses a stream for a removed channel. Both lock the channel's row | A ping that arrives while the channel is being removed can't leave a stream behind |
| Rules between a Gurdwara record, its details and its channel, and between a channel and its English display name | Checked at commit; the check that a record has a channel locks the record's row | One transaction can add them in any order, and two admins working at the same moment can't break a rule together |
| Limits in NFR-27 | Triggers that lock the account's row while counting | Two requests at the same moment can't pass the limit together |
| ADMIN_ACTION and NOTIFICATION | A trigger refuses edits other than emptying a link | They are logs |
| Distances | Indexes on `private.map_point(latitude, longitude)`, the point PostGIS needs, worked out from the two columns. It takes the `latitude` and `longitude` domains, so a point used only in a query is range-checked too | The point isn't stored a second time. A distance query must use the same function to use the index |

## A table outside the logical model

`youtube_quota_usage` (quota\_date, units\_used) is the counter of YouTube Data API units that [Live status checking](live-status-checking.md#adapting-to-load) compares with the time of day: one row per quota day, which starts at midnight Pacific. Only the server reads or writes it. It is bookkeeping with no link to any other table, so it isn't in the conceptual or logical model.

## Views

| View | Gives |
| --- | --- |
| `user_location` | Location_Source, the point distances are measured from (the GPS point, or else the chosen PLACE's centre), and the town's name, region and country, each in the account's language, or in English when it isn't known in that language. For a GPS point the town is the nearest PLACE |
| `stream_with_state` | Each stream with its State and Cover_URL |
| `channel_live` | Each channel's Is_Live and Next_Scheduled_Start. Only start times still ahead count, and a removed channel, which has no streams, is never live |

The apps read these values from the views and never work them out themselves. Each view runs with the reader's own access rules.

## Who can do what

Every device signs in, anonymously at first (FR-1), so the app always has an account, and a request without one can reach nothing. Each table is granted explicitly; a table with no grant is closed.

| Tables | A user | An admin, also | The server |
| --- | --- | --- | --- |
| ACCOUNT, USER | Reads own; changes own location and distance | Nothing: a location is read only by its user (NFR-31) | Full |
| SAVED_CHANNEL | Reads own | | Full |
| CLIENT | Reads own | | Full; adds a device when it first registers for alerts and deletes it when it unregisters, along with its topics |
| PLACE, GURDWARA, CHANNEL and their names and details | Reads all | | Full, but never deletes a channel |
| STREAM | Reads all but ordinary uploads, without the check schedule and Notified_At | | Full |
| SUGGESTION | Reads own | Reads all | Full |
| ADMIN | Reads own row | | Reads; only the owner adds or removes rows, in the Supabase dashboard |
| ADMIN_ACTION, NOTIFICATION | | Reads all | Reads and adds; deletes old notifications |
| WEBSUB_SUBSCRIPTION, `youtube_quota_usage` | | | Full |

**Changes that go through server functions,** never straight to the tables:

- admin changes, so each is always saved with its ADMIN_ACTION row;
- sending a suggestion;
- registering and unregistering a device for alerts, signing out included;
- saving or unsaving a channel, turning its bell on or off, and changing the language;
- merging an account at sign-in, and deleting an account.

Several of these also change FCM topics; which, and how, is in [Implementation notes](implementation-notes.md#topic-subscriptions). Only the location and distance are changed directly, since nothing outside the database depends on them. What server functions do about changes at the same moment is in [Implementation notes](implementation-notes.md#changes-at-the-same-moment). Each function is added with the feature that uses it.

**Triggers and scheduled jobs that call an Edge Function** (the `admins` topic, `checkStreams`, `rssBackup`, `syncSubscriptions` and deleting stale Clients) are added in a new migration along with that function. What they do is in [Implementation notes](implementation-notes.md#topic-subscriptions) and the [Tech stack](tech-stack.md#backend-supabase).

## Live updates

The topics, who can join them and what each message carries are in [Implementation notes: Live updates on screen](implementation-notes.md#live-updates-on-screen).
