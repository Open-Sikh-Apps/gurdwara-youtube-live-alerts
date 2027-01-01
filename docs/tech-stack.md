# Tech stack

Dec 31, 2026

TypeScript end to end: one React Native (Expo) codebase for the iOS app, the Android app and the website, with Supabase for the database, sign-in and backend functions, Firebase Cloud Messaging for push notifications, and Cloudflare Pages for the website.

This page lists the tools only. What the app does is in the [functional](functional-requirements.md) and [non-functional requirements](non-functional-requirements.md), the data in the [Conceptual ERD](conceptual-erd.md), and how YouTube is checked and alerts are sent in [Live status checking](live-status-checking.md).

## App (iOS, Android and website)

| Part | Tool |
| --- | --- |
| Framework | React Native with Expo and TypeScript; React Native Web for the website; Expo Router for navigation and links |
| Builds and store releases | EAS Build in local mode (`eas build --local`) on GitHub Actions runners (Linux for Android, macOS for iOS), run only from tags or by hand, with signing credentials managed by EAS; EAS Submit uploads the built files to the stores |
| Over-the-air updates | Our own update server, using the open-source expo-updates library: a Supabase Edge Function serves the manifest and Cloudflare Pages serves the bundles; updates are code-signed |
| Sign-in | Supabase Auth (supabase-js): anonymous, Google and Apple, with manual identity linking turned on so an anonymous account can be linked to Google or Apple; Cloudflare Turnstile against bots. On iOS, Apple uses expo-apple-authentication and Google uses react-native-nitro-google-signin (also on Android; Credential Manager on Android, Google Sign-In SDK on iOS; version pinned), both passing the ID token to Supabase. The Google library is new and its nonce handling with Supabase's `signInWithIdToken` isn't documented, so Google sign-in into Supabase must be tested properly on a real Android phone and a real iPhone (sign-in, nonce check, and linking an anonymous account) before we rely on it. Apple has no native sign-in on Android, so Android and the website use Apple's browser sign-in (OAuth), whose secret key must be renewed every 6 months ([steps](implementation-notes.md#renewing-apples-secret)). An Edge Function merges an anonymous account into an existing one at sign-in (FR-1) |
| Push | @react-native-firebase/messaging in the apps; Firebase JS SDK on the website |
| Location | expo-location in the apps (device position only); the browser Geolocation API on the website |
| Place search and place names | Our own place list in Supabase, from GeoNames and OpenStreetMap; see [Place list](#place-list) |
| Map (admin's Gurdwara pin only) | MapLibre: @maplibre/maplibre-react-native in the apps, MapLibre GL JS on the website, with free OpenFreeMap tiles (OpenStreetMap data, no API key) |
| Styling and theme | Uniwind (Tailwind CSS v4 classes compiled at build time); the light and dark colour tokens live in one `global.css` |
| UI components | React Native Reusables, copied into this repository and restyled to match the high-fidelity screens. Its components are built on rn-primitives, which uses Radix UI on the website, for keyboard use, focus handling and screen-reader roles. A component it doesn't have can come from AniUI (same tokens and setup, MIT licence) after checking it on the website |
| Languages | i18next and react-i18next, with English and Punjabi translation files; Noto Sans Gurmukhi font |
| Links | Universal links (iOS) and app links (Android) |
| Admin screens | Part of the same app and website, shown only to admin accounts |

## Backend: Supabase

| Part | Tool |
| --- | --- |
| Database | Supabase Postgres, with TypeScript types generated from the schema and row-level security for access rules; the schema is described in the [Physical data model](physical-data-model.md) |
| Live updates on screen | Supabase Realtime Broadcast (not Postgres Changes); for NFR-25. The topics, access policies and triggers are in [Implementation notes: Live updates on screen](implementation-notes.md#live-updates-on-screen), and when `checkStreams` sends its update is in [Live status checking](live-status-checking.md#go-live-alerts) |
| Server code | Supabase Edge Functions (TypeScript on Deno), with plain `fetch` for YouTube, the WebSub hub and FCM, and fast-xml-parser for Atom/RSS |
| Scheduled jobs | pg\_cron calling Edge Functions: `checkStreams` every minute, `rssBackup` every 10 minutes, `syncSubscriptions` hourly (and right away for one channel after an admin change); and a daily `cleanup`: pg\_cron running SQL deletes ended and stopped streams after 29 days, the YouTube data of channels YouTube hasn't returned for 29 days ([Live status checking](live-status-checking.md#refreshing-and-deleting-youtube-data)) and notification log entries after about 7 days, and an Edge Function deletes Clients whose Push_ID hasn't been registered again for about 3 months, taking it off its topics first, since that needs a call to FCM ([Conceptual ERD](conceptual-erd.md)) |
| Database triggers | Postgres triggers calling Edge Functions through pg\_net (Supabase database webhooks), for example subscribing or unsubscribing an account's push IDs on the `admins` topic when an ADMIN row is added or deleted ([Implementation notes](implementation-notes.md#topic-subscriptions)) |
| Secrets | Supabase secrets: YouTube API key, WebSub secret, Firebase service account |
| Plan | Free plan to start (500 MB database, 5 GB egress a month, no automatic backups); Pro at $25 a month once the app outgrows it |
| Backups | A weekly GitHub Actions job that exports the database with pg\_dump |

## Push notifications

Firebase Cloud Messaging (HTTP v1 API) for every platform. FCM reaches iPhones through APNs, so an APNs key is added in Firebase. Devices are subscribed to and unsubscribed from topics through FCM's topic subscription API, which takes a Firebase installation ID or a registration token; the older Instance ID endpoints (`iid/v1:batchAdd` and `batchRemove`) shut down on September 29, 2027, so they are never used.

## Website hosting

Cloudflare Pages (free plan: unlimited bandwidth, 500 builds a month).

## Quality and operations

- **Testing:** Supabase CLI local stack for the backend; Jest and React Native Testing Library for the app; Maestro for end-to-end flows in the native apps and Playwright for the website.
- **CI and deploys:** GitHub Actions for lint, tests, database migrations ([how](implementation-notes.md#deploying-migrations)), Edge Functions, the website and the app builds.
- **Monitoring:** Supabase logs for Edge Functions and scheduled jobs; Supabase usage and a Google Cloud budget alert from day one.

## Place list

Typing a place (FR-3) and naming the device's location (FR-2) both use our own list of places in Supabase, so no outside geocoding service is called and there is no request limit or API key.

- **Source:** GeoNames `cities1000` (the places FR-3 covers, about 172,000, including about 9,900 marked as neighbourhoods) with its region names, plus Punjabi place, region and country names (`name:pa`) from OpenStreetMap; places are matched by Wikidata ID or by the same English name within about 10 km. A script in this repository rebuilds the list about once a year, so a Punjabi name anyone adds on OpenStreetMap reaches the app at the next rebuild. The rebuild updates the table in place instead of emptying and refilling it, matching places by their GeoNames ID (the place's key): it adds new places, updates the names, position and population of places already there, and deletes places that are no longer in `cities1000`. It never deletes a place that something points to: the town a Gurdwara record is in (FR-35) or the place a user chose (FR-3). Such a place is kept, with its last details, even if it drops out of `cities1000`, so no Gurdwara record or user loses its place.
- **Search:** Postgres `pg_trgm` trigram indexes on the English and Punjabi names, so spelling mistakes still match. What is listed and in what order is in FR-3, and how the search runs is in [Implementation notes](implementation-notes.md#search).
- **Nearest town:** PostGIS finds the closest place to the device's position (about 10 ms in a test).
- **Size:** measured at 55 MB with indexes, within Supabase's free 500 MB. The search indexes take 13.4 MB of it: 6.6 MB for place names, 4.0 MB for regions and 2.8 MB for countries. If every place also had Punjabi names, the total would be about 93 MB (estimated with stand-in Punjabi text).
- **Search time:** measured on a local database with the full list, for a search like the one in FR-3:

  | Typed | With the region and country indexes | Without them |
  | --- | --- | --- |
  | Surrey | 4 ms | not measured |
  | Alberta | 7 ms | 310 ms |
  | Canada | 26 ms | not measured |
  | India | 55 ms | not measured |
  | United States (the most places, about 17,000) | 156 ms | 527 ms |
- **Licences:** GeoNames data is CC BY 4.0 and OpenStreetMap data is ODbL. The app's settings and the README credit "GeoNames" and "© OpenStreetMap contributors", and the place list built from them is shared under the ODbL.

## Options considered

- **PWA only:** Push on iPhone needs the app added to the home screen first, which elderly users find hard; native apps need one system prompt.
- **Realtime Postgres Changes:** each change is checked against every listener's access rules, which limits how many people can listen at once.
- **Firestore:** free to start and very flexible realtime, but no joins or enforced schema, which the relational ER model needs.
- **Firebase SQL Connect:** Its smallest Postgres server (0.6 GB memory) costs about $8 to $10 a month after a 3-month trial, and $25 doesn't reach the next size up (1.7 GB, about $26 on its own). Supabase starts free, and its $25 Pro plan includes 1 GB memory, 8 GB disk, 250 GB egress and daily backups.
- **Firebase Hosting:** 10 GB a month of free data transfer, then $0.15 per GB; Cloudflare Pages has unlimited bandwidth on its free plan.
- **Neon:** Postgres only; the every-minute checks would use up its free compute each month.
- **Free Oracle VM:** free ARM limits were halved in 2026, idle VMs can be reclaimed, and we'd run the server ourselves.
- **NativeWind for styling:** the same Tailwind classes, but slower than Uniwind on iOS and Android in both Uniwind's benchmark (about 2.4× when rendering 2,000 views) and Tamagui's; its Tailwind v4 version (v5) is still a preview.
- **AniUI as the main component library:** a larger set of components (about 150), but it is built and tested for iOS and Android only. In our website test (Expo 58, Uniwind, Chrome) its components worked, but its tabs had no arrow-key support and couldn't be set from code, its switch took two Tab presses, and its dialog content has the "alert" role, so screen readers may read it as an alert. React Native Reusables passed the same checks.
- **TV apps (Android TV, Apple TV):** not in the first release; possible later from the same codebase as separate builds with react-native-tvos and its Expo config plugin, without admin screens.
- **@react-native-google-signin/google-signin:** its free version uses Android's legacy Google Sign-In, which Google has deprecated and will remove; the version built on Credential Manager is paid.
- **EAS Build on Expo's servers:** the free plan allows 15 Android and 15 iOS builds a month in a low-priority queue, and stops until the next month once they are used; local builds on GitHub Actions have no such limit.
- **EAS Update:** costs more; our own update server with expo-updates does the same job.
- **Google Maps or Apple Maps for the admin's map pin:** Google's map needs an API key in the app and billing turned on, and neither covers the website; MapLibre with OpenFreeMap uses one free setup everywhere with no key. OpenFreeMap gives no uptime promise, so pasting coordinates stays available.
- **LocationIQ, Geoapify, Mapbox, Google Places for place search:** all have request limits (LocationIQ 5,000 a day, Geoapify 3,000 a day, Google 10,000 a month) or results that can't be stored for free (Mapbox), and need an API key. Our own place list has none of these; it doesn't cover street addresses, which the app doesn't need.
- **TrailBase, PocketBase, SurrealDB, self-hosted Convex (Rust and Go backends):** faster and cheaper to run on one small server, but each lacks something the design relies on (Sign in with Apple, turning an anonymous account into a Google or Apple one, PostGIS distances, or plain SQL), and moving would mean rewriting the database. Details in [#20](https://github.com/Open-Sikh-Apps/gurdwara-youtube-live-alerts/issues/20).
