# Functional requirements

**Actors:** User · Admin (curates Gurdwara channels and their locations) · YouTube (WebSub hub, RSS, Data API) · Firebase Cloud Messaging.

Priority: **M** = must have, **S** = should have, **C** = could have.

## User app

- **FR-1 (M)** User starts using the app with no account setup; the device is registered anonymously. Optionally, the user can register (phone number, Google or Apple sign-in) to keep their saved channels and settings across devices; everything set up while anonymous carries over to the account.
- **FR-2 (M)** On first launch, the app shows a large "Find Gurdwaras near me" button. Tapping it asks for permission to use the device's location, which becomes the user's search location.
- **FR-3 (M)** If location is denied, or the user wants to look somewhere else, they can type a place name, address or postal code anywhere in the world and pick the right place from a short list of matches.
- **FR-4 (M)** The user can change the search radius with a few large preset buttons (for example 10, 25 and 50 km, shown in miles in countries that use miles).
- **FR-5 (M)** When a location is set, the home screen shows every Gurdwara channel within the search radius, nearest first, under a clear "Showing channels near \<place>" line with a "Show all channels" button; the same spot then offers "Show near \<place>" to switch back. Channels not linked to a Gurdwara don't appear in the nearby list but do appear in the full list (FR-28) and in search (FR-13).
- **FR-6 (M)** Live channels carry a clear LIVE badge; tapping one opens the live stream on YouTube. Every channel row also has a bell button showing whether alerts are on for that channel.
- **FR-7 (M)** Channels that are not live are shown in a softer style and don't play; tapping or long-pressing one opens a simple menu: open the channel on YouTube, or save / unsave it.
- **FR-30 (S)** A channel linked to a Gurdwara shows a large "Directions" button. It offers the map apps on the device: the system's list on Android, a short list of installed apps (Apple Maps, Google Maps, Waze) on iOS, and Google Maps on the website.
- **FR-8 (C)** A channel's card shows the time of its next scheduled stream, if there is one.
- **FR-9 (M)** The user can save any channel in the community channel list as a favorite and turn its bell ("Notify me") on or off. Turning the bell on also saves the channel; unsaving a channel also turns its bell off. An account can save up to 200 channels (NFR-27).
- **FR-10 (M)** Nothing is saved or set to notify by default; the user picks which nearby Gurdwaras they want alerts for. The first time they turn on a bell, the app asks for notification permission (in the iOS and Android apps, or in a desktop browser); in a phone's web browser it offers the app instead (FR-18).
- **FR-11 (M)** A Saved page lists all saved channels, with simple filter buttons on top: "All" (selected by default) and "Notify on". A channel the admin has removed stays in the list, greyed out, with a "No longer tracked" note.
- **FR-12 (M)** The user gets a push notification when a channel with its bell on goes live; tapping it opens the stream.
- **FR-13 (M)** The user can search channels by channel name (display name or YouTube title), Gurdwara name or city, matching names in English or Punjabi; this is how channels not linked to a Gurdwara are found. To look around another place, they change their location (FR-3).
- **FR-28 (M)** When no location is set (permission denied or skipped, no place typed) and the search box is empty, the home screen shows every channel in the community list, so it is never empty and the user can browse without knowing what to search for. On first launch this full list sits under the "Find Gurdwaras near me" button (FR-2). Live channels come first; the rest are grouped by country and city and sorted by name, with channels not linked to a Gurdwara in their own group at the end. The list loads about 20 to 30 channels at a time, with a large "Show more" button instead of endless scrolling.
- **FR-14 (S)** The user can suggest a new channel by pasting its YouTube URL, with an optional short note. The Gurdwara's name and location are asked for, but can be left empty for channels that don't belong to one place. If the channel is already in the app, the user is told so straight away and shown the channel with its Save and bell buttons; it never goes to an admin. Otherwise the suggestion stays pending until an admin reviews it (FR-20). Old-style /c/ links can't be looked up, so the app asks for the channel's @handle link instead. Each account can send up to 5 suggestions a day, counting every attempt that needs a YouTube lookup, and can't suggest the same channel twice; past the limit, the app says kindly that they can try again tomorrow (NFR-27).
- **FR-15 (C)** The user is told when their suggestion is approved.
- **FR-16 (M)** The whole app is available in Punjabi (Gurmukhi) and English, and the user can switch at any time. Push alerts arrive in the chosen language.
- **FR-17 (M)** The app is available for iOS and Android from the app stores, and as a website for desktop and tablet browsers, all built from one codebase.
- **FR-18 (M)** In a phone's web browser, the website shows a large "Get the app" button that opens the right app store. Browsing and watching still work there, but turning on a bell leads to installing the app.

## Admin

- **FR-19 (M)** Admin adds a channel by pasting its YouTube URL or channel ID; the system turns the URL into the channel ID, which is what it stores, and fetches the channel's YouTube title. The admin can also give the channel a short display name in English and optionally Punjabi, shown instead of the YouTube title. When the channel belongs to a Gurdwara, the admin picks it from the existing Gurdwaras or adds a new one with its name, address and exact location, in English and optionally in Punjabi; channels that don't belong to one place have none. Admin edits or removes a channel, or edits a Gurdwara's details, by finding it in the list.
- **FR-20 (M)** Admin reviews suggestions and either approves them (channel added to the master list, linked to an existing or new Gurdwara) or rejects them. When a channel is approved, any other pending suggestions for the same channel are marked duplicate and linked to it, and their senders are told it is now in the app (FR-15).
- **FR-29 (C)** Every admin action (adding, editing or removing a channel; adding or editing a Gurdwara; approving or rejecting a suggestion) is recorded with who did it, when, and what changed. Admins can view this log.
- **FR-31 (C)** Admins get a push notification when a new suggestion arrives; tapping it opens the suggestion for review.

## Backend

- **FR-21 (M)** Subscribe a channel to WebSub when added, unsubscribe when removed, and renew each subscription before its lease expires, so each channel renews about once a day and renewals are spread across the day rather than run all at once. Each renewal also refreshes the channel's YouTube title.
- **FR-22 (M)** Answer WebSub verification challenges and record video IDs from incoming pings.
- **FR-23 (M)** Check channel RSS feeds every 10 minutes as a backup, with requests spread evenly across the window; a 404 is treated as temporary and retried next run.
- **FR-24 (M)** Every minute, the scheduler checks tracked streams in batched `videos.list` calls of up to 50 IDs, in priority order: streams about to start or past their scheduled time first, live streams less often. It detects when a stream goes live and when it ends; scheduled streams are always tracked. Intervals and priorities are set in [Live status checking](live-status-checking.md).
- **FR-25 (M)** Keep each channel's live status in our own database so the app never calls YouTube itself.
- **FR-26 (M)** Send each stream's go-live alert at most once: the stream is marked as notified before the alert is sent. A video first seen after it has ended never alerts, and one first seen already live alerts only if it started in the last 30 minutes. Ended streams are deleted about 30 days later.
- **FR-27 (S)** Stop watching a video when YouTube shows it is an ordinary upload rather than a live stream, or it was cancelled, deleted or made private.
- **FR-32 (C)** Log every push notification sent, by topic or account (not per user), with its type, time and whether FCM accepted it. Entries are kept about 90 days.
