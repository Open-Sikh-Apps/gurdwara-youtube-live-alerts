# Tech stack

TypeScript end to end: one React Native (Expo) codebase for the iOS app, the Android app and the website, with Supabase for the database, sign-in and backend functions, Firebase Cloud Messaging for push notifications, and Cloudflare Pages for the website.

This page lists the tools only. What the app does is in the [functional](functional-requirements.md) and [non-functional requirements](non-functional-requirements.md), the data in the [Conceptual ERD](conceptual-erd.md), and how YouTube is checked and alerts are sent in [Live status checking](live-status-checking.md).

## App (iOS, Android and website)

| Part | Tool |
| --- | --- |
| Framework | React Native with Expo and TypeScript; React Native Web for the website; Expo Router for navigation and links |
| Builds and store releases | EAS Build and EAS Submit |
| Over-the-air updates | Our own update server, using the open-source expo-updates library: a Supabase Edge Function serves the manifest and Cloudflare Pages serves the bundles; updates are code-signed |
| Sign-in | Supabase Auth (supabase-js): anonymous, phone, Google and Apple; Cloudflare Turnstile against bots |
| Push | @react-native-firebase/messaging in the apps; Firebase JS SDK on the website |
| Location | expo-location in the apps; the browser Geolocation API on the website |
| Place search and place names | Not chosen yet; see [Geocoding](#geocoding-open-decision) |
| Languages | i18next and react-i18next, with English and Punjabi translation files; Noto Sans Gurmukhi font |
| Links | Universal links (iOS) and app links (Android); Apple's Smart App Banner on the website |
| Admin screens | Part of the same app and website, shown only to admin accounts |

## Backend: Supabase

| Part | Tool |
| --- | --- |
| Database | Supabase Postgres, with TypeScript types generated from the schema and row-level security for access rules |
| Live badges | Supabase Realtime |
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

## Geocoding (open decision)

Typing a place (FR-3) needs a search-as-you-type place lookup, and showing "Showing channels near \<place>" after using the device location (FR-2) needs a reverse lookup. expo-location's own geocoding doesn't work on the website, so a service is needed. Calls go through an Edge Function so the key stays on the server (NFR-15). The user's place name and coordinates are stored on their account, so the service must allow storing results.

| Option | Free use | Storing results | Notes |
| --- | --- | --- | --- |
| Geoapify (OpenStreetMap data) | About 3,000 requests a day | Allowed, with attribution | Has autocomplete and reverse lookup; check the free plan's commercial terms before launch |
| Google Places Autocomplete and Geocoding | Monthly free usage per SKU, billing account needed | Coordinates may be cached only up to 30 days | Best place coverage; stored coordinates would need refreshing |
| Mapbox | Generous free temporary geocoding | Temporary results can't be stored; permanent geocoding has no free tier | Doesn't fit storing the user's place |
| LocationIQ | About 5,000 requests a day | Cached up to 48 hours on the free plan | Same storage problem as Mapbox |
| Phone's own geocoder (iOS and Android) | Free | Allowed | Apps only, no website; weak search-as-you-type |

## Options considered

- **PWA only:** set aside on Dec 2. Push on iPhone needs the app added to the home screen first, which elderly users find hard; native apps need one system prompt.
- **Firestore:** free to start and very flexible realtime, but no joins or enforced schema, which the relational ER model needs.
- **Firebase SQL Connect:** set aside on Dec 6. Its smallest Postgres server (0.6 GB memory) costs about $8 to $10 a month after a 3-month trial, and $25 doesn't reach the next size up (1.7 GB, about $26 on its own). Supabase starts free, and its $25 Pro plan includes 1 GB memory, 8 GB disk, 250 GB egress and daily backups.
- **Firebase Hosting:** set aside on Dec 6. 10 GB a month of free data transfer, then $0.15 per GB; Cloudflare Pages has unlimited bandwidth on its free plan.
- **Neon:** Postgres only; the every-minute checks would use up its free compute each month.
- **Free Oracle VM:** free ARM limits were halved in 2026, idle VMs can be reclaimed, and we'd run the server ourselves.
- **EAS Update:** set aside for budget; our own update server with expo-updates does the same job.
