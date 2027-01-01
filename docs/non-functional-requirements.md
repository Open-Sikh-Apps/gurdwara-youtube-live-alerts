# Non-functional requirements

Dec 31, 2026

## Elderly-friendly UI

Many users are elderly with little tech experience, so every screen is designed for them first: large, clear and simple.

- **NFR-1** Text is at least 18 dp, except the short labels of the bottom bar and side rail (at least 16 dp), and the app follows the phone's font-size setting.
- **NFR-2** Tap targets at least 48 × 48 dp; high-contrast colours that meet WCAG AA.
- **NFR-3** Any main task (save a channel, turn on its bell, open a live stream, change language) takes no more than 3 taps from the home screen.
- **NFR-4** Every button and icon has a text label and works with TalkBack and VoiceOver.
- **NFR-5** Notification text is short, plain and in the user's chosen language.
- **NFR-30** Layout follows the width of the window, not the type of device. Every size shows channels in one column, read left to right, with the same order, words and buttons. Under 600 dp (phones), navigation is a bottom bar and the home screen's place and search controls sit above the list. From 600 dp (tablets and the website), navigation becomes a labelled side rail, in the apps and on the website alike, and each channel is one row with Watch live and the bell in fixed places on the right. From 840 dp (tablets in landscape, desktop), the home screen's place and search controls move to a column beside the list. The channel list, and the content of every other screen, is never wider than about 720 dp, and the place and search column is about 320 dp wide; on wider windows they stay together, centred, with the side rail on the left and empty space at the sides, so rows look the same on a tablet and a large monitor.

## Performance

- **NFR-6** 95% of go-live alerts are sent within 2 minutes of the stream's actual start time, measured from backend logs.
- **NFR-7** On a mid-range phone, the home screen appears within 3 seconds of opening the app, measured on test devices.

## Reliability

- **NFR-8** No stream from a tracked channel is missed: WebSub plus the RSS backup together.
- **NFR-9** Each stream's alert is sent at most once: the stream is marked as notified before sending, and the mark is cleared only if FCM clearly rejects the send, so it can be retried. When an alert is due is set in [Live status checking](live-status-checking.md).
- **NFR-10** If a scheduled check fails or is skipped, the next run catches up without manual action.
- **NFR-22** Without an internet connection, the app says so plainly instead of showing an empty or out-of-date list, and loads again by itself when the connection comes back.

## Scalability and cost

- **NFR-11** Launch with about 50 channels; handle at least 1,000 channels and 10,000 users without redesign.
- **NFR-12** Normal use stays under 50% of the daily YouTube API quota.

## Security and privacy

- **NFR-13** No personal details are required; users are anonymous by default.
- **NFR-14** Users can read and change only their own data; only admins can edit locations and channels.
- **NFR-15** API keys live only on the server, never in the app.
- **NFR-16** WebSub pings are verified with a shared secret so fake pings are ignored.
- **NFR-27** Limits on user actions are enforced in the database (Postgres triggers or row-level security), not only in the app: at most 5 channel suggestions per account in any 24 hours, and at most 200 saved channels per account. If the suggested channel is already in the app and active, the user is shown the channel and nothing is saved (FR-14), so it doesn't count towards the limit. Merging accounts at sign-in (FR-1) keeps to the 200-channel limit too.
- **NFR-28** Account creation and sign-in are protected by Supabase Auth's rate limits and a Cloudflare Turnstile check, so bots can't create accounts in bulk to get around NFR-27. Anonymous sign-ins (FR-1) are limited to 500 an hour from one IP address, since Supabase's default of 30 could block people installing the app together on one network (a Gurdwara's wifi, or a phone carrier that shares addresses); Turnstile keeps the higher limit safe. Google and Apple sign-ins keep Supabase's default limit.
- **NFR-29** No user action calls the YouTube API. Suggestions are checked and matched by handle without YouTube (FR-14); handles are looked up only when an admin adds, approves or restores a channel, and every channel is refreshed once a day (FR-19, FR-21, FR-37, FR-38). The number of YouTube API lookups therefore depends only on how many channels the admin adds, approves or restores and how many channels are tracked, never on how many people use the app. Channel logos and stream cover images load straight from Google's image servers (the logo URL saved with the channel's YouTube details, and `https://i.ytimg.com/vi/<Video ID>/hqdefault.jpg` for a stream), which are image downloads, not API calls. Images are never downloaded and re-hosted by us.
- **NFR-31** The device's position is rounded to 3 decimal places of latitude and longitude (about 100 m) on the device, before it is saved or sent, so the exact position never leaves the phone or browser. Only the user can read their position (NFR-14), and it is deleted with the account (FR-34).

## Compliance

- **NFR-17** Follows the YouTube API Services Terms and Developer Policies, including how long API data is kept.
- **NFR-18** Meets App Store and Google Play policies, including account deletion inside the app (FR-34); the website meets browser requirements for web push (HTTPS and a service worker).

## Maintainability

- **NFR-19** TypeScript for both app and backend; all on-screen text kept in translation files, so adding a language needs no code changes.
- **NFR-20** Backend errors are logged, and the admin is alerted if checks fail repeatedly.

## Platforms and cost-safe design

- **NFR-21** Native apps for iOS and Android phones and tablets. The website targets desktop browsers and works in current Chrome, Safari, Edge and Firefox; on phones and tablets it still shows channels and plays streams, and offers the app for alerts (FR-18).
- **NFR-23** The app never calls YouTube directly; live status always comes from our own database.
- **NFR-24** The database is written only on user actions (first-launch setup, saving, bell changes, settings, suggestions, account changes and deletion), never just because the app was opened. The one exception is the device's alert registration (FR-10): it is sent when the device's push ID changes, and at least once a week while the device needs alerts, so stale devices can be told apart from active ones.
- **NFR-25** While the app is open in the foreground, it holds one live-update connection, paused when the app goes to the background. Everything shown on screen updates by itself when its data changes: live status, channel and Gurdwara details, and the user's own saved channels, bells and settings when they change on another device. Each update says what changed, so the app updates only what it is showing instead of reloading whole lists. Live-status updates go out with each live-status check ([Live status checking](live-status-checking.md)): one update for all the channels that changed in that check, and none when nothing changed. Push notifications are separate and always arrive, whether the app is open, in the background or closed.
- **NFR-26** Cost alerts are set from day one: Supabase usage is checked against the plan limits, and a Google Cloud budget alert covers the project that holds the YouTube API key and Firebase push.
