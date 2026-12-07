# Tech stack

TypeScript end to end: one React Native (Expo) codebase for the iOS app, the Android app and the website, with Supabase for the database, sign-in and backend functions, Firebase Cloud Messaging for push notifications, and Cloudflare Pages for the website.

## App: React Native (Expo) for iOS, Android and web

- **React Native with Expo** and TypeScript: one codebase builds the iOS app, the Android app and the website (React Native Web). Expo Router for navigation and links.
- **EAS Build and Submit** build the store apps in the cloud (no Mac needed). Push is tested on development builds, since Expo Go can't receive push. Over-the-air updates come from our own update server, using the open-source expo-updates library: a Supabase Edge Function serves the update manifest and Cloudflare Pages serves the bundles. Updates are code-signed, sent only to builds with a matching runtime version, and can be rolled back. Each release ships to the website and the apps together, so they stay identical; changes to native code still go through the stores.
- **Supabase Auth** (supabase-js) in the apps and on the website: sign-in starts anonymous and can later be linked to phone, Google or Apple; iOS requires Sign in with Apple whenever Google sign-in is offered. **Firebase** stays only for push: @react-native-firebase/messaging in the native apps and the Firebase JS SDK on the website.
- **Location:** expo-location in the apps and the browser Geolocation API on the website; results sorted by exact distance.
- **Languages:** i18next + react-i18next with English and Punjabi translation files; Noto Sans Gurmukhi font.
- **Live streams** open with a normal `youtube.com/watch?v=` link, which opens the YouTube app on most phones.
- **Phone browsers:** a large "Get the app" button that sends iPhone users to the App Store and Android users to Google Play, plus Apple's Smart App Banner.
- **Universal links (iOS) and app links (Android)** so a shared link opens the app for people who have it.
- **Admin section:** protected pages in the website, for accounts that have an ADMIN row (see the [conceptual ERD](conceptual-erd.md)).
- **Cloudflare Pages** serves the website (free plan: unlimited bandwidth, 500 builds a month).

## Data: Supabase (Postgres)

**Decided Dec 6.** Supabase for the database, sign-in and backend functions; Firebase is kept only for push notifications (FCM). The comparison with Firebase SQL Connect is under Options considered.

- **Supabase Postgres**, used through supabase-js with TypeScript types generated from the schema; the same client runs in the iOS app, the Android app and the website.
- Main tables (from the conceptual ERD; detailed in the logical model): User, Admin (both subclasses of Account), Client, Channel (optional link to a Gurdwara), Gurdwara (location, with name and address per language), SavedChannel (user, channel, notify flag), Stream (every video being watched: upcoming, live, ended or stopped), Suggestion, WebSubSubscription, AdminAction (audit log), Notification (send log), plus the LiveStatus row.
- **Access rules:** row-level security policies in the database, based on the signed-in user's ID; admin rights come from the account's ADMIN row, which the owner adds by hand.
- **Nearby search:** a latitude/longitude range filter in SQL; the app then sorts by exact distance.
- **Realtime:** the app subscribes to the single LiveStatus row (a version number) with Supabase Realtime. When it changes, the app re-runs one query: which of my channels have a live Stream.
- **Cost:** Free plan to start: 500 MB database, 5 GB egress a month, no automatic backups. Free projects pause after a week of inactivity, which the every-minute checks should prevent. Pro is $25 a month (1 GB memory, 8 GB disk, 250 GB egress, daily backups) once the app outgrows the free plan.
- **Backups:** a weekly GitHub Actions job exports the database with pg\_dump.

## Backend: Supabase Edge Functions and scheduled jobs

- Edge Function `websubCallback`: answers hub challenges (GET), verifies the HMAC signature and records video IDs (POST).
- `checkStreams` every minute (pg\_cron calls the Edge Function): batched `videos.list` calls of up to 50 IDs, picked by the priorities in [Live status checking](live-status-checking.md); marks go-live and stream end, updates Stream and LiveStatus, and sends notifications through the FCM HTTP v1 API.
- `rssBackup` every 10 minutes, requests spread across the window, channels split into groups as the list grows.
- `renewSubscriptions` hourly, renewing only leases that end within about 2 days, so each channel renews about once a day and renewals are spread out.
- **Edge Functions called from the app** for actions that touch more than the database: admin channel changes (database + WebSub), suggestion approval, and bell toggles on the website (database + push topic).
- **Supabase secrets** for the YouTube API key, the WebSub secret and the Firebase service account used to send push; plain `fetch` for YouTube, the hub and FCM; **fast-xml-parser** for Atom/RSS.

## Notifications

- **Firebase Cloud Messaging for every platform:** @react-native-firebase/messaging in the iOS and Android apps (FCM delivers to iPhones through APNs, so an APNs key is added in Firebase), and the Firebase JS SDK for web push in desktop browsers.
- **Topics:** one per channel per language, for example `ch_<channelId>_pa`. The native apps join a topic directly when a bell is turned on; web tokens are added by an Edge Function. On a language change, an Edge Function unsubscribes all of the user's push tokens from their bell-on channels' topics in every language, then subscribes them in the new language.
- **Alert tone (FR-33):** Android pushes go to a "Live alerts" notification channel created with our bundled tone; iOS pushes name one sound file, which the app replaces with the user's chosen tone (or removes for the iPhone default).
- **One send per stream per language** reaches every follower. The stream is marked as notified before sending, so it is never sent twice.
- **Permission:** asked the first time a bell is turned on. The iOS and Android apps show one normal system prompt; a phone's web browser offers the app instead.

## Quality and operations

- **Supabase CLI** local stack (Postgres, Auth, Edge Functions) for backend testing; **Jest + React Native Testing Library for the app; Maestro for end-to-end flows in the native apps and Playwright for the website**.
- **GitHub Actions** for CI: lint, test, run database migrations, deploy Edge Functions and the website; plus the weekly database backup.
- **Supabase logs** for Edge Functions and scheduled jobs, with an alert when scheduled checks fail repeatedly; usage checked from day one.

## Options considered

- **PWA only:** set aside on Dec 2. Push on iPhone needs the app added to the home screen first, which elderly users find hard; native apps need one system prompt.
- **Firestore:** free to start and very flexible realtime, but no joins or enforced schema, which the relational ER model needs.
- **Firebase SQL Connect:** set aside on Dec 6. Its smallest Postgres server (0.6 GB memory) costs about $8 to $10 a month after a 3-month trial, and $25 doesn't reach the next size up (1.7 GB, about $26 on its own). Supabase starts free, and its $25 Pro plan includes 1 GB memory, 8 GB disk, 250 GB egress and daily backups.
- **Firebase Hosting:** set aside on Dec 6. 10 GB a month of free data transfer, then $0.15 per GB; Cloudflare Pages has unlimited bandwidth on its free plan.
- **Neon:** Postgres only; the every-minute checks would use up its free compute each month.
- **Free Oracle VM:** free ARM limits were halved in 2026, idle VMs can be reclaimed, and we'd run the server ourselves.
