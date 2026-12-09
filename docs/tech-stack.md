# Tech stack

TypeScript end to end: one React Native (Expo) codebase for the iOS app, the Android app and the website, with Supabase for the database, sign-in and backend functions, Firebase Cloud Messaging for push notifications, and Cloudflare Pages for the website.

This page lists the tools only. What the app does is in the [functional](functional-requirements.md) and [non-functional requirements](non-functional-requirements.md), the data in the [Conceptual ERD](conceptual-erd.md), and how YouTube is checked and alerts are sent in [Live status checking](live-status-checking.md).

## App (iOS, Android and website)

| Part | Tool |
| --- | --- |
| Framework | React Native with Expo and TypeScript; React Native Web for the website; Expo Router for navigation and links |
| Builds and store releases | EAS Build and EAS Submit |
| Over-the-air updates | Our own update server, using the open-source expo-updates library: a Supabase Edge Function serves the manifest and Cloudflare Pages serves the bundles; updates are code-signed |
| Sign-in | Supabase Auth (supabase-js): anonymous, Google and Apple, with manual identity linking turned on so an anonymous account can be linked to Google or Apple; Cloudflare Turnstile against bots. On iOS, Apple uses expo-apple-authentication and Google uses @react-native-google-signin/google-signin (also on Android), both passing the ID token to Supabase. Apple has no native sign-in on Android, so Android and the website use Apple's browser sign-in (OAuth), whose secret key must be renewed every 6 months. An Edge Function merges an anonymous account into an existing one at sign-in (FR-1) |
| Push | @react-native-firebase/messaging in the apps; Firebase JS SDK on the website |
| Location | expo-location in the apps; the browser Geolocation API on the website |
| Place search and place names | LocationIQ for typed place search everywhere; expo-location for the name of the device's location in the apps; see [Geocoding](#geocoding) |
| Languages | i18next and react-i18next, with English and Punjabi translation files; Noto Sans Gurmukhi font |
| Links | Universal links (iOS) and app links (Android) |
| Admin screens | Part of the same app and website, shown only to admin accounts |

## Backend: Supabase

| Part | Tool |
| --- | --- |
| Database | Supabase Postgres, with TypeScript types generated from the schema and row-level security for access rules |
| Live status on screen | Supabase Realtime |
| Server code | Supabase Edge Functions (TypeScript on Deno), with plain `fetch` for YouTube, the WebSub hub and FCM, and fast-xml-parser for Atom/RSS |
| Scheduled jobs | pg\_cron calling Edge Functions: `checkStreams` every minute, `rssBackup` every 10 minutes, `renewSubscriptions` hourly |
| Secrets | Supabase secrets: YouTube API key, WebSub secret, Firebase service account |
| Plan | Free plan to start (500 MB database, 5 GB egress a month, no automatic backups); Pro at $25 a month once the app outgrows it |
| Backups | A weekly GitHub Actions job that exports the database with pg\_dump |

## Push notifications

Firebase Cloud Messaging (HTTP v1 API) for every platform. FCM reaches iPhones through APNs, so an APNs key is added in Firebase.

## Website hosting

Cloudflare Pages (free plan: unlimited bandwidth, 500 builds a month).

## Quality and operations

- **Testing:** Supabase CLI local stack for the backend; Jest and React Native Testing Library for the app; Maestro for end-to-end flows in the native apps and Playwright for the website.
- **CI and deploys:** GitHub Actions for lint, tests, database migrations, Edge Functions and the website.
- **Monitoring:** Supabase logs for Edge Functions and scheduled jobs; Supabase usage and a Google Cloud budget alert from day one.

## Geocoding

Typing a place (FR-3) needs a place search, and showing "Showing channels near \<place>" after using the device location (FR-2) needs a reverse lookup. The user's place name and coordinates are stored on their account, with the name's language; when the user changes language, the name is looked up again in the new language (FR-16).

- **Typed place search (apps and website):** LocationIQ (OpenStreetMap data) through an Edge Function, which keeps the key on the server (NFR-15) and stays under LocationIQ's rate limit. It returns a short list of named matches; expo-location's `geocodeAsync` returns coordinates only (and on iOS usually a single match), so it can't fill that list. The admin's "Find from the address" for a Gurdwara (FR-19) uses the same search.
- **Name of the device location (apps):** expo-location's `reverseGeocodeAsync`, which uses the phone's own geocoder (Apple's on iOS, Android's on Android). Free, no key. Some Android phones have no geocoder, so the app falls back to LocationIQ when nothing comes back. The phone's geocoder answers only in the phone's own language and can't be asked for another, so when the app language differs from it (including after a language change) the name is looked up with LocationIQ instead, using its `accept-language` setting.
- **Website:** LocationIQ for both, since expo-location's geocoding doesn't work on the web.
- **Search runs on a button tap**, not on every keystroke: the user types a place, taps a large "Search" button and picks from a short list. One request per search.
- **LocationIQ free plan:** 5,000 requests a day, 2 a second, forward and reverse geocoding included. Response data may be stored indefinitely, which covers saving the user's place; reusing a response to answer a later search (caching) is limited to 48 hours, which we don't need. Commercial use requires the link "Search by LocationIQ.com" where its results are shown.

## Options considered

- **PWA only:** Push on iPhone needs the app added to the home screen first, which elderly users find hard; native apps need one system prompt.
- **Firestore:** free to start and very flexible realtime, but no joins or enforced schema, which the relational ER model needs.
- **Firebase SQL Connect:** Its smallest Postgres server (0.6 GB memory) costs about $8 to $10 a month after a 3-month trial, and $25 doesn't reach the next size up (1.7 GB, about $26 on its own). Supabase starts free, and its $25 Pro plan includes 1 GB memory, 8 GB disk, 250 GB egress and daily backups.
- **Firebase Hosting:** 10 GB a month of free data transfer, then $0.15 per GB; Cloudflare Pages has unlimited bandwidth on its free plan.
- **Neon:** Postgres only; the every-minute checks would use up its free compute each month.
- **Free Oracle VM:** free ARM limits were halved in 2026, idle VMs can be reclaimed, and we'd run the server ourselves.
- **EAS Update:** costs more; our own update server with expo-updates does the same job.
- **Geoapify, Mapbox, Google Places for geocoding:** Geoapify's free plan has fewer requests a day (3,000); Mapbox's free results can't be stored (storable results cost $5 per 1,000); Google allows caching coordinates for only 30 days.
