# Implementation notes

Dec 16, 2026

How we plan to build things that the requirements leave open. What the app must do is in the [functional](functional-requirements.md) and [non-functional requirements](non-functional-requirements.md), and the tools are in the [Tech stack](tech-stack.md); each note here links to the requirement it serves.

## Alerts and push IDs

These notes carry out FR-10 (when a device asks for permission, registers and unregisters) and the CLIENT entity in the [Conceptual ERD](conceptual-erd.md).

- **When the check runs:** FR-10's check runs when the app starts, when it comes back to the foreground, and when it is opened from one of its alerts. On the website, the service worker can run it when an alert is clicked.
- **Permission first, then FCM:** the app registers with FCM only after notifications are allowed. On the website this order matters most, since asking the Firebase JS SDK for a token shows the browser's permission prompt if the user hasn't answered it yet.
- **"Not now":** the app keeps this answer on the device and asks again only when the user taps a bell or sends a suggestion (FR-10).
- **Installation IDs:** React Native Firebase sends to Firebase installation IDs only when this is turned on in its messaging settings; it is off by default. Until every platform uses installation IDs, the server accepts a registration token as the Push_ID as well.
- **Sending the Push_ID:** the app keeps the last Push_ID it sent to the server and the date it sent it. It sends the Push_ID again only when it has changed or at least a week has passed (the one exception in NFR-24), and clears both values when the device unregisters.
- **Topics:** the server subscribes and unsubscribes push IDs through FCM's topic subscription API, as the Tech stack says, never through the older Instance ID endpoints.
- **Notification settings button** (FR-10, when alerts are off on the phone): on iOS, `Linking.openSettings()` opens the app's page in Settings, which can't open the notification screen directly. On Android, expo-intent-launcher opens the app's own notification settings with `ActivityAction.APP_NOTIFICATION_SETTINGS` and the app's package name as an extra. The website shows short steps for the browser instead.

## Deleting an account

Deleting an account (FR-34) is one server function, because FCM keeps topic subscriptions on its side and deleting rows doesn't remove them:

1. Unsubscribe every Client's Push_ID from all of its topics.
2. Delete the account and everything linked to it.
3. Tell the account's open devices on its private `user:<Account ID>` live-updates topic, so they reset at once.

A device that was closed finds out the next time it opens, when its sign-in fails; it then resets and calls the FCM SDK's own unregister as a safety net. Push IDs that are never cleaned up this way are cleared by the daily `cleanup` job (Tech stack).

## Hosting

- **Supabase Free plan pausing:** Supabase pauses a Free plan project that has too little database activity over a week. The every-minute `checkStreams` job queries the database, which should count as activity, but only a paid plan is never paused. Check this on the Free plan before launch.
