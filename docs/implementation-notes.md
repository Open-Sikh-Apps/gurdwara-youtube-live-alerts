# Implementation notes

Dec 31, 2026

How we plan to build things that the requirements leave open. What the app must do is in the [functional](functional-requirements.md) and [non-functional requirements](non-functional-requirements.md), and the tools are in the [Tech stack](tech-stack.md); each note here links to the requirement it serves.

## Alerts and push IDs

These notes carry out FR-10 (when a device asks for permission, registers and unregisters) and the CLIENT entity in the [Conceptual ERD](conceptual-erd.md).

- **When the check runs:** FR-10's check runs when the app starts, when it comes back to the foreground, and when it is opened from one of its alerts. On the website, the service worker can run it when an alert is clicked.
- **Permission first, then FCM:** the app registers with FCM only after notifications are allowed. On the website this order matters most, since asking the Firebase JS SDK for a token shows the browser's permission prompt if the user hasn't answered it yet.
- **"Not now":** the app keeps this answer on the device and asks again only when the user taps a bell or sends a suggestion (FR-10).
- **Installation IDs:** React Native Firebase sends to Firebase installation IDs only when this is turned on in its messaging settings; it is off by default. Until every platform uses installation IDs, the server accepts a registration token as the Push_ID as well.
- **Sending the Push_ID:** the app keeps the last Push_ID it sent to the server and the date it sent it. It sends the Push_ID again only when it has changed or when the interval in NFR-24 has passed (NFR-24's one exception), and clears both values when the device unregisters. A server function receives it: it adds the device's Client the first time, taking the account from the sign-in, and otherwise updates its Push_ID and Registered_At. The app never writes CLIENT itself.
- **Topics:** the server subscribes and unsubscribes push IDs through FCM's topic subscription API, as the Tech stack says, never through the older Instance ID endpoints. When it does so is in [Topic subscriptions](#topic-subscriptions).
- **Old alerts** (FR-12, FR-15, FR-31): alerts can stay in the phone's notification list for days, while ended streams and notification log entries are deleted after a while ([Tech stack](tech-stack.md#backend-supabase)). So each alert carries the IDs it needs to open its screen without the log: a go-live alert its Video_ID and Channel_ID, an approved or restored alert its Channel_ID, and a new-suggestion alert its Suggestion_ID. On a tap, the app looks the stream, channel or suggestion up first, and falls back as the FR says when it has ended, been removed or is gone.
- **Install ID:** the app makes its Client_ID once and keeps it. After the device leaves its account (FR-34), it makes a new one, since the old Client was deleted with the old account's devices.
- **Push IDs FCM rejects:** when a send reports a Push_ID as unregistered or invalid, the server takes it off its topics and deletes its Client. If that was a mistake, the device registers again the next time the app opens (FR-10).
- **Notification settings button** (FR-10, when alerts are off on the phone): on iOS, `Linking.openSettings()` opens the app's page in Settings, which can't open the notification screen directly. On Android, expo-intent-launcher opens the app's own notification settings with `ActivityAction.APP_NOTIFICATION_SETTINGS` and the app's package name as an extra. The website shows short steps for the browser instead.

## Topic subscriptions

Go-live and new-suggestion alerts go to FCM topics (Push_Topics and `admins` in the [Conceptual ERD](conceptual-erd.md)). Which push IDs belong on which topics follows from the account's bells (Notify on SAVES), its Language and its ADMIN row, so nothing in the database records topic state. Repeating a call is safe: when a push ID is already on a topic, FCM's API answers `409`, which the server treats as success, and the server unsubscribes with `allowMissing`, so a push ID that isn't on the topic is no error either ([Firebase: manage topic subscriptions](https://firebase.google.com/docs/cloud-messaging/manage-topic-subscriptions), [delete reference](https://firebase.google.com/docs/reference/fcm/fcmtopics/rest/v1/projects.registrations.topicSubscriptions/delete)). The server keeps FCM in step at the moments below; who can make each of these changes is in the [Physical data model](physical-data-model.md#who-can-do-what).

- **A new or changed Push_ID** (FR-10): subscribed to the topics of the account's bell-on channels in the account's language, plus `admins` for an admin account. When it replaces an old Push_ID, the old one is taken off all of its topics before the new one is saved and subscribed ([No duplicate alerts](#no-duplicate-alerts)).
- **A bell turned on or off** (FR-9), including when a channel is saved by turning its bell on or unsaved with its bell on: every push ID of the account is subscribed to, or unsubscribed from, that channel's topic in the account's language.
- **A channel removed or restored** (FR-37): nothing changes. Push IDs stay on a removed channel's topics, which get no alerts since it has no streams, so its bells work again as soon as it is restored (FR-15).
- **A language change** (FR-16): every push ID of the account is unsubscribed from the topics of its bell-on channels in all languages, then subscribed in the new one. This works for any number of languages and reaches phones that are offline.
- **An account merge at sign-in** (FR-1): the moved device's push ID is first unsubscribed from the topics of all the bell-on channels it had while anonymous, including any channel the merge had no room for. It is then subscribed to the topics of all the account's bell-on channels after the merge, in the account's language, plus `admins` for an admin account. The account's other devices keep their subscriptions and are added only to the topics of bells the merge turned on: those of channels moved to the account with their bell on, and of channels saved in both whose bell was on only in the anonymous account. The steps before this are in [Account merge at sign-in](#account-merge-at-sign-in).
- **Admin rights added or removed:** when the owner adds or deletes an ADMIN row, a database trigger calls an Edge Function through pg\_net that subscribes or unsubscribes every push ID of that account on `admins` ([Tech stack](tech-stack.md#backend-supabase)).
- **Unregistering** (FR-10), including signing out (FR-34): the device's push ID is taken off all of its topics and its Client is deleted. Deleting an account does this for every device first ([Deleting an account](#deleting-an-account)).

## No duplicate alerts

A device should show each alert once (NFR-9). These rules keep it so:

- **Leave before joining:** when a push ID moves from one topic to another (a language change or an account merge), or a device's Push_ID changes, the server unsubscribes first, retries if that fails, and subscribes only once it has succeeded. Otherwise the device could be on a channel's English and Punjabi topics at once, or be reached through both its old and its new Push_ID. If FCM says the old Push_ID is no longer valid, there is nothing left to take off.
- **No automatic retries of a send:** in [Live status checking](live-status-checking.md#go-live-alerts), rule 4.
- **One alert per account when a channel is restored:** in FR-15.
- **Safety net:** each go-live alert carries its Video_ID as its identifier on every platform, the same in every language, so that a second copy replaces the first instead of showing beside it: [`tag` on Android](https://firebase.google.com/docs/reference/fcm/rest/v1/projects.messages), [`apns-collapse-id` on iOS](https://developer.apple.com/documentation/usernotifications/sending-notification-requests-to-apns) and [`tag` on the website](https://developer.mozilla.org/en-US/docs/Web/API/Notification/tag), where [`renotify`](https://developer.mozilla.org/en-US/docs/Web/API/Notification/renotify) stays off so the replacement is silent. This only backs up the rules above: on phones a second copy may still sound or show. Before launch, test it on a real iPhone and a real Android phone, both locked and unlocked.

## Changes at the same moment

Two requests can touch the same rows at once. The database itself protects its [integrity rules](logical-data-model.md#integrity-rules), with keys and locks ([Physical data model](physical-data-model.md#from-the-logical-model-to-postgres)). Server functions protect the rest, with each lock and the change it protects in one transaction:

| At the same moment | What the server does |
| --- | --- |
| Two check runs see the same stream go live | Sets Notified_At only if it is still empty, in one statement; only the run that set it sends the alert ([Live status checking](live-status-checking.md#go-live-alerts), rule 4) |
| Two streams of one channel go live in different check runs | Locks the channel's row while deciding whether the channel was already live (rule 3) |
| Two admins decide the same suggestions (FR-20) | Locks the pending suggestions first; the second admin is told they are already decided |
| A suggestion is sent while its channel is being added, approved or restored | Both take a lock on the Channel_Key. The admin's side locks the channel's handle and its YouTube channel ID, since a suggestion can use either |
| An account changes during its merge (FR-1) | Locks both accounts' USER rows first, always in the order of their Account_IDs, so two merges can't block each other |
| The daily cleanup deletes a channel's YouTube data while a refresh is saving it | The refresh finds the channel by its YouTube_Channel_ID, in one statement. If the refresh is first, the cleanup skips the channel; if the cleanup is first, the refresh changes nothing |
| Two runs add to the YouTube quota counter | Adds in one statement (`units_used = units_used + n`), never by reading the number and writing it back |
| Bell, language or device changes overlap, so their FCM calls arrive out of order | Holds no lock while waiting for FCM. After its calls it reads the database again, and repeats them if the account's topics have changed since |

## Live updates on screen

Live updates on screen (NFR-25) use Supabase Realtime Broadcast ([Tech stack](tech-stack.md)), so no table is needed for them:

- Every app joins a shared private `live` topic, open to any signed-in account, anonymous included, and its account's private `user:<Account ID>` topic. Policies on `realtime.messages` allow this and let an account join only its own `user:` topic. Apps can listen but never send. "Allow public access" is turned off in the hosted project ([Hosted project settings](#hosted-project-settings)), so that only private topics exist.
- Each `checkStreams` run that finds channels going live or going offline sends one message on `live` covering all of them, then the go-live alerts; a run with no changes sends nothing. Why in that order is in [Live status checking](live-status-checking.md#go-live-alerts), rule 8.
- Triggers on CHANNEL, CHANNEL_DISPLAY_NAME, GURDWARA and GURDWARA_DETAILS send admin edits to `live`, and triggers on SAVED_CHANNEL, USER and ACCOUNT send the account's own changes to its `user:` topic, with `realtime.send`. Each message carries the changed row, and an update that changes nothing sends nothing. A location change is sent only as "the location changed", without the location, because Realtime keeps messages for about 3 days and a location is deleted with its account (NFR-31); the other devices then read it from the database. After an account merge (FR-1), the server sends one reload message to the account's topic.

## Account merge at sign-in

What a merge keeps is in FR-1. One server function does it, with steps 1 to 4 in one transaction, in this order so that no step runs into a database rule:

1. For channels saved in both accounts, update the bell on the account's row, then delete the device's row, since an account can't have the same channel twice.
2. Move the device's other saved channels to the account up to the limit (NFR-27), delete the rest, and return their number for the app's message.
3. Move this device's Client, if it has one, to the account. This comes before step 4, which would delete it.
4. Delete the anonymous account; its USER row goes with it.
5. After the transaction, update the topics of all the account's devices, not only this one ([Topic subscriptions](#topic-subscriptions)). FCM calls can't be rolled back, so they wait until the merge is saved. The function reads the anonymous account's language and bell-on channels before step 1, since they are gone by now, and notes in steps 1 and 2 which bells the merge turned on for the account.

An anonymous account never has suggestions (FR-14), so a merge moves none.

## Deleting an account

Deleting an account (FR-34) is one server function, because FCM keeps topic subscriptions on its side and deleting rows doesn't remove them:

1. Unsubscribe every Client's Push_ID from all of its topics.
2. Delete the account and everything linked to it.
3. Tell the account's open devices on its private `user:<Account ID>` topic ([Live updates on screen](#live-updates-on-screen)), so they reset at once.

A device that was closed finds out the next time it opens, when its sign-in fails; it then resets and calls the FCM SDK's own unregister as a safety net. Clients that are never cleaned up this way are deleted by the daily `cleanup` job (Tech stack).

## Search

What each search lists, and in what order, is in FR-3 (towns) and FR-13 (channels). Both run on a button tap and match English and Punjabi names with `pg_trgm`, so spelling mistakes still match.

| The name typed is | How it is found |
| --- | --- |
| A town, region or country (FR-3) | The spelling indexes on Place_Name, Region and Country in PLACE_DETAILS. Towns with Gurdwara channels are the matches that have a Gurdwara with an active channel |
| A channel or Gurdwara (FR-13) | The spelling indexes on YouTube_Title, Display_Name and Gurdwara_Name |
| A channel's @handle (FR-13) | What was typed, in lowercase and without a leading `@`, is compared with the start of YouTube_Handle. Spelling mistakes aren't matched, since handles run words together and loose matches would add unrelated channels. It needs no index: with 1,000 channels (NFR-11), checking every handle took under 0.2 ms on a local database, and with 10,000 under 1.5 ms. If two active channels have the same handle stored (FR-14), both are listed |
| A Gurdwara's town, region or country (FR-13) | From the Gurdwara records to their places by key, since there are few of them |

- **Groups in FR-3:** the search first finds the closest spelling among all matching town, region and country names. Names with that spelling fill groups 1 to 3, and the other matches go in group 4.
- **Distance:** measured from the point in the `user_location` view ([Physical data model](physical-data-model.md)), or from the Gurdwara's exact location when the admin picks its place (FR-35). It is worked out only for the matches, so sorting by it needs no index.
- **Speed:** search times and index sizes, measured on a local database, are in [Tech stack: Place list](tech-stack.md#place-list). Before launch, time a search for a large country on Supabase itself.

## Lists on screen

Every query behind a list on screen sets its own limit and a fixed sort order ending in a unique key, so rows with the same name or distance always come in the same order. A list that can grow loads in pages, with more on request:

| List | How it loads |
| --- | --- |
| Every channel (FR-28) | In pages of the size FR-28 gives |
| Nearby channels (FR-5), channel search (FR-13) and saved channels (FR-11) | In pages of the same size |
| Place search (FR-3) | A short first page, then more on request, since a large country can match thousands of towns ([Tech stack: Place list](tech-stack.md#place-list)) |
| Suggestions to review (FR-20) and the activity log (FR-29) | In pages, suggestions grouped by channel before they are split into pages |

- **Sorting and grouping:** done in the database, before the limit; sorting only the rows already loaded would put them in the wrong order.
- **Saved channel counts:** the numbers FR-11 shows are counted in the database, since the app may have loaded only the first page.
- **Live channels between pages:** a channel that goes live moves to the top of its list, so the next page can repeat a channel or skip one. The app shows each channel once, and reloads the list from the start when live statuses change.
- **`max_rows`:** `supabase/config.jsonc` caps every Data API response at 100 rows ([PostgREST: db-max-rows](https://docs.postgrest.org/en/stable/references/configuration.html#db-max-rows)). It is only a safety net: no list relies on it. The hosted project gets the same value ([Hosted project settings](#hosted-project-settings)).
- **Server functions:** the cap applies to them too when they use `supabase-js` ([Database access from server functions](#database-access-from-server-functions)).

## Database access from server functions

| Way in | Used for |
| --- | --- |
| `supabase-js` | Simple reads and writes of a few rows. It goes through the Data API, so `max_rows` ([Lists on screen](#lists-on-screen)) cuts its results without an error, even with the admin key |
| A direct Postgres connection ([Supabase: connect to Postgres](https://supabase.com/docs/guides/functions/connect-to-postgres)) | Jobs that need every row, such as `rssBackup` over every channel, and changes that need several steps or locks in one transaction ([Changes at the same moment](#changes-at-the-same-moment)) |

A direct connection follows these rules:

- **Only the server's access:** each transaction starts with `set local role service_role`, so the server's grants apply ([Physical data model](physical-data-model.md#who-can-do-what)). Without it, the function would act as `postgres`, which owns the tables and isn't held to those grants.
- **Few connections:** it goes through the pooler in transaction mode, with prepared statements turned off, since the database allows only a limited number of connections ([Supabase: connecting to Postgres](https://supabase.com/docs/guides/database/connecting-to-postgres)). The client is created once, at the top of the function's file, with a pool of one connection, so all requests on one function instance share it.
- **Nothing kept between transactions:** the pooler can give each transaction a different connection, so settings and locks last for one transaction only (`set local`, `pg_advisory_xact_lock`).
- **Encrypted:** on the hosted project, the client requires SSL, and the database refuses connections without it ([Hosted project settings](#hosted-project-settings)).
- **The pooler's address:** functions read it from our own secret, `DB_POOLER_URL`, never from the built-in `SUPABASE_DB_URL`, which goes straight to Postgres and skips the pooler. Locally it holds the address of the local pooler, which `supabase/config.jsonc` turns on; its user name is `postgres.pooler-dev`, since the pooler refuses plain `postgres`.
- **Values as parameters:** values are always passed as query parameters, never joined into the SQL text.

Either way in, `service_role` skips the row-level access rules. So a function that acts for a user first checks who is calling, and takes the account from the sign-in, never from the request's contents.

## Hosted project settings

What to set up when the hosted Supabase project is created. The tables, extensions and access rules come from the migrations. Settings that `supabase/config.jsonc` holds are sent with `npx supabase config push`, which shows every difference and asks before it changes anything; `npx supabase config diff` shows them without changing anything. A push leaves alone any setting the file doesn't declare.

**Where each update comes from,** so that every part of the hosted project has one place it is changed from:

| What | Updated from | How |
| --- | --- | --- |
| Tables, access rules and other migrations | GitHub Actions, after a merge to `main` | `supabase db push --remote=<project-ref> --yes` ([Deploying migrations](#deploying-migrations)) |
| Settings in `config.jsonc`, with the Google and Apple secrets | The maintainer's computer | `npx supabase config diff`, then `npx supabase config push` ([The `remotes` block](#the-remotes-block)) |
| Settings `config.jsonc` doesn't hold | The Supabase dashboard | The "By hand" table below |
| Place list | The maintainer's computer, about once a year | The script in [Tech stack: Place list](tech-stack.md#place-list) |
| Sample rows (`seed.sql`) | Never loaded into the hosted project | Local development and tests only |

Tables are never changed in the dashboard: the hosted database would no longer match the migrations.

**From `config.jsonc`,** to check in the diff before pushing:

| Setting | Value | Why |
| --- | --- | --- |
| Max rows | 100 | [Lists on screen](#lists-on-screen) |
| Automatically expose new tables | Off | Each table is granted explicitly ([Physical data model](physical-data-model.md#who-can-do-what)) |
| Anonymous sign-ins, and their hourly limit | On, with the limit in NFR-28 | FR-1, NFR-28 |
| Email sign-in | Off | The app has only anonymous, Google and Apple sign-in (FR-1) |
| Manual identity linking | On | An anonymous account can be linked to Google or Apple ([Tech stack](tech-stack.md)) |
| Site URL and redirect URLs | The website's address, and the app's own link for coming back from browser sign-in | The file's own values are for local development, so the hosted ones go in [the `remotes` block](#the-remotes-block), never in the shared part |
| SSL enforcement | On, in [the `remotes` block](#the-remotes-block) | The database and its pooler [refuse unencrypted connections](https://supabase.com/docs/guides/platform/ssl-enforcement), whichever client connects. Set when the project is created, since changing it closes every connection through the shared pooler |
| Network restrictions | Not used (`enabled` is `false`, so a push leaves them alone) | An allowlist of IP addresses would [cut off Edge Functions' direct access to the database](https://supabase.com/docs/guides/platform/network-restrictions), which [server functions need](#database-access-from-server-functions) |
| Google and Apple sign-in | On, with the IDs and secrets from Google and Apple, in [the `remotes` block](#the-remotes-block) | FR-1. The shared part declares Apple as off for local development, so a push would turn off an Apple sign-in that was turned on in the dashboard |

**By hand,** in the Supabase dashboard unless the table says otherwise:

| Setting | Value | Why |
| --- | --- | --- |
| Realtime: [Allow public access](https://supabase.com/docs/guides/realtime/settings) | Off (it starts on) | [Live updates on screen](#live-updates-on-screen) |
| Auth: [CAPTCHA protection](https://supabase.com/docs/guides/auth/auth-captcha) | Turnstile, with the secret key from Cloudflare | NFR-28 |
| Edge Function secrets | The ones listed in the [Tech stack](tech-stack.md#backend-supabase) | NFR-15, NFR-16 |
| Edge Function secret `DB_POOLER_URL` | The transaction pooler's address, from the project's connection details | [Database access from server functions](#database-access-from-server-functions) |
| ADMIN rows | One for each admin, once they have signed in with Google or Apple | [Conceptual ERD](conceptual-erd.md) |
| Google Cloud console: budget alert | On | NFR-26 |

Secrets are never written in this repository.

### The `remotes` block

A [`remotes` block](https://supabase.com/docs/guides/local-development/cli/config) in `supabase/config.jsonc` holds only what differs on the hosted project; everything else comes from the shared part of the file. It is added once the project exists. The values in `<…>` are placeholders:

```jsonc
"remotes": {
  "production": {
    // Not a secret: it is part of the project's URL.
    "project_id": "<project-ref>",
    "auth": {
      "site_url": "https://<website>",
      "additional_redirect_urls": ["https://<website>", "<app-scheme>://<path>"],
      "external": {
        "google": {
          "enabled": true,
          // The web client ID first, then the iOS and Android ones.
          "client_id": "<web-client-id>,<ios-client-id>,<android-client-id>",
          "secret": "env(SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET)"
        },
        "apple": {
          "enabled": true,
          // The Services ID first: browser sign-in uses the first one. Then the iOS app's bundle ID.
          "client_id": "<services-id>,<bundle-id>",
          "secret": "env(SUPABASE_AUTH_EXTERNAL_APPLE_SECRET)"
        }
      }
    },
    "db": {
      // Local connections don't use SSL, so this is set only here.
      "ssl_enforcement": { "enabled": true },
      // Sample rows are never loaded into the hosted project.
      "seed": { "enabled": false, "sql_paths": [] }
    }
  }
}
```

A secret is always an `env(…)` reference. Its value is in `supabase/.env.local` on the maintainer's computer, which git ignores:

| Variable | What it is |
| --- | --- |
| `SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET` | The client secret of the Google web client |
| `SUPABASE_AUTH_EXTERNAL_APPLE_SECRET` | The secret generated from Apple's `.p8` signing key; it expires ([Renewing Apple's secret](#renewing-apples-secret)) |

A push sends a secret whenever it differs from the hosted one, and `config diff` can't show that, since it never reads secret values. So these two are changed only in this file and then pushed, never in the dashboard, or a later push would put the old one back.

### Renewing Apple's secret

Apple's secret [lasts at most 6 months](https://supabase.com/docs/guides/auth/social-login/auth-apple). If it expires, Apple sign-in stops on Android and the website, which use Apple's browser sign-in; on iOS it keeps working, since native sign-in doesn't use the secret. A calendar reminder at 5 months leaves time to renew it:

1. Generate a new secret from the `.p8` signing key.
2. Put it in `supabase/.env.local` as `SUPABASE_AUTH_EXTERNAL_APPLE_SECRET`.
3. Run `npx supabase config push`.
4. Sign in with Apple on the website to check it, and set the next reminder.

The `.p8` key is kept in a password manager, never in this repository.

### Deploying migrations

A GitHub Actions job, added when the hosted project is created, applies new migrations after a merge to `main` that changes them, once the database lint and tests pass. It needs `--yes`, since the CLI can't ask for confirmation there and would stop without changing anything.

Its secrets are in a GitHub [environment](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments) named `production`, open only to `main` and with the maintainer as required reviewer, so a job can't read them until the maintainer approves it:

| Secret | What it is |
| --- | --- |
| `SUPABASE_ACCESS_TOKEN` | Signs the CLI in to Supabase |
| `SUPABASE_DB_PASSWORD` | The hosted database's password |

## Settings that come with the code

Some settings in `supabase/config.jsonc` are added together with the code that needs them. They go in the shared part of the file:

| Setting | Added with | Value |
| --- | --- | --- |
| `functions`: the WebSub callback's `verify_jwt` | The callback function | `false`. Edge Functions [refuse requests without a valid sign-in token](https://supabase.com/docs/guides/functions/function-configuration) by default, and YouTube's hub doesn't send one. The function checks the hub's signature (`X-Hub-Signature`) itself instead and ignores pings that fail it (NFR-16; [WebSub: signature validation](https://www.w3.org/TR/websub/#signature-validation)). It applies to the hosted project too, when the function is deployed |
| `auth.external.google` | Google sign-in | `enabled` is `true`, with the client IDs and the secret as in [the `remotes` block](#the-remotes-block), and `skip_nonce_check` is `false` |
| `auth.external.apple` | Apple sign-in on iOS | `enabled` is `true`, with the iOS app's bundle ID as `client_id`. Native sign-in needs no secret |

**Testing sign-in locally** (anonymous sign-in works without any of this):

- **Google in a browser:** `http://127.0.0.1:54321/auth/v1/callback` is added to the web client's authorized redirect URIs in Google Cloud ([Supabase: Google sign-in](https://supabase.com/docs/guides/auth/social-login/auth-google)).
- **Google's nonce check:** it is skipped only if the sign-in library turns out not to handle the nonce, which the tests on real phones will show ([Tech stack](tech-stack.md)). If it has to be skipped locally only, the `remotes` block sets it back to `false`.
- **Apple on iOS:** works with the local stack, since native sign-in has no return address.
- **Apple on Android and the website:** tested on the hosted project, since Apple's browser sign-in [returns only to an HTTPS address with a domain name](https://developer.apple.com/documentation/signinwithapplerestapi/request-an-authorization-to-the-sign-in-with-apple-server.), not `localhost` or an IP address. To test it against the local stack, an HTTPS tunnel gives the stack such an address; it runs only during the test, since it opens the local stack to the internet.
- **On a real phone:** the app uses the computer's address on the local network, since `127.0.0.1` on a phone is the phone itself.

The functions' own local secrets, such as `DB_POOLER_URL`, are in `supabase/functions/.env`, which git ignores ([Supabase: function secrets](https://supabase.com/docs/guides/functions/secrets)).

## Hosting

- **Supabase Free plan pausing:** Supabase pauses a Free plan project that has too little database activity over a week. The every-minute `checkStreams` job queries the database, which should count as activity, but only a paid plan is never paused. Check this on the Free plan before launch.
