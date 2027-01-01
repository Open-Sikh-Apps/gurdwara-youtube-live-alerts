# Functional requirements

Dec 31, 2026

**Actors:** User · Admin (curates Gurdwara channels and their locations) · YouTube (WebSub hub, RSS, Data API) · Firebase Cloud Messaging.

Priority: **M** = must have, **S** = should have, **C** = could have.

Each rule is written down in one place. Requirements here say what the app does; how YouTube is checked and when go-live alerts are sent is set in [Live status checking](live-status-checking.md), and how the data is shaped in the [Conceptual ERD](conceptual-erd.md).

## User app

### Accounts

#### FR-1 - Use the app without an account, sign in optionally (M)

User starts using the app with no account setup; the device is registered anonymously. Optionally, the user can sign in with Google or Apple to keep their saved channels and settings across devices; everything set up while anonymous carries over to the account. If that Google or Apple sign-in already belongs to an account (for example, from another phone), the app signs in to that account and merges this device's anonymous data into it: both lists of saved channels are kept, and a channel saved in both has its bell on if it was on in either; the account's settings (language, location and distance) win, with the location taken as a whole (a device position or a chosen town, never a mix of the account's and the device's); an anonymous account has no suggestions to move, since suggesting needs a registered account (FR-14); and if the merged list would pass 200 channels (FR-9), the account's own channels are kept first and the user is told how many couldn't be added. This device moves to the account, so it isn't deleted along with the anonymous account, and every device of the account then gets alerts for every channel whose bell is on after the merge, in the account's language. The anonymous account is then deleted. After signing in, the app checks whether this device needs alerts (FR-10). The alert tone stays on each device (FR-33).

#### FR-34 - Sign out and delete an account (M)

Registered users can sign out, and every user, anonymous or registered, can delete their account. Both need an internet connection; without one, the app says so and nothing changes. Either way, a device taken off the account starts fresh as a new anonymous user, with nothing saved and no alerts, as on first launch (FR-2).

**Signing out** takes only this device off the account: it is unregistered (FR-10), so it stops getting the account's alerts, including admin alerts (FR-31). The account and its other devices are not affected.

**Deleting** asks for one clear confirmation, then removes the account and everything linked to it (saved channels, bells, settings, devices and suggestions) and takes every device off it, each unregistered first (FR-10): this device at once, and the account's other devices as soon as they are open. Channels already added from the user's suggestions stay. An account with admin rights can't be deleted in the app; the owner removes its admin rights first.

### Location

#### FR-2 - Save user GPS location (M)

On first launch, and when a device starts fresh after signing out or deleting the account (FR-34), the app's main action is to find Gurdwaras near the user. The app never asks for the device's location on its own; it asks only when the user chooses to find Gurdwaras near them. As for alerts (FR-10), the app first explains in plain words what is about to be asked and lets the user decline for now without seeing the system prompt, so an accidental refusal doesn't block it for good. The device's position, rounded to about 100 m (NFR-31), becomes the user's location, replacing any town chosen earlier (FR-3). Distances are measured from that position, and the list is named after the nearest town in the app's place list. If location was blocked earlier, the app explains how to allow it again, or lets the user type a place instead (FR-3).

#### FR-3 - Choose a place by name (M)

If the user would rather not share their location, location is denied, or the user wants to look somewhere else, they can type the name of a town or city anywhere in the world, or of a region or country, on a separate place screen and pick a town from a short list of matches, with more shown on request. They type one name at a time, in English or Punjabi, and spelling mistakes are allowed for. Matches come from the app's own list of places with 1,000 or more people; in these requirements, "town" means any town, city or neighbourhood in that list. How the search runs is in [Implementation notes](implementation-notes.md#search).

The closest spelling to what was typed decides which name is meant, and every town, region and country with that name counts. The towns are listed in these groups:

| Group | Location set | No location set |
| --- | --- | --- |
| 1. Towns with that name | Nearest first | Biggest first |
| 2. Towns with Gurdwara channels, in any region or country with that name | Nearest first | Biggest first |
| 3. Other towns in those regions and countries | Nearest first | Biggest first |
| 4. Similar names: towns with a similar name, or in a region or country with one | Closest spelling, then nearest | Closest spelling, then biggest |

Each town appears once, in the first group it fits, and empty groups aren't shown. Only active channels count (FR-37). Each match shows its region and country, and its distance when a location is set. If the app language is selected as Punjabi (FR-16), each place shows its Punjabi name where one is known, otherwise its English name. The picked town becomes the user's location, replacing any device position saved earlier (FR-2), and distances are measured from the town's centre. If nothing matches, for example a small village, the app suggests typing just the name of a bigger town nearby or using the device location. The admin picks a Gurdwara's place with the same search (FR-35).

#### FR-4 - Search radius (M)

When a location is set, the user can change the search radius from a few preset distances (for example 10, 25 and 50 km, shown in miles in countries that use miles). The radius starts at 25 km.

### Finding channels

#### FR-5 - Home screen (M)

When a location is set, the home screen shows every Gurdwara channel within the search radius, says clearly which place the list is for and whether it is around the user's own position (FR-2) or around a chosen town (FR-3), and lets the user switch between the nearby list and every channel (FR-28). Live channels come first, nearest first, then the channels that are not live, nearest first. Channels not linked to a Gurdwara don't appear in the nearby list but do appear in the full list (FR-28) and in search (FR-13). Channels the admin has removed don't appear in any of them (FR-37). In the full list and in search, a channel's distance is shown only when it is within 100 km (60 miles in countries that use miles).

#### FR-28 - All channels (M)

When no location is set (the user hasn't shared their location or typed a place) and nothing is being searched, the home screen shows every channel in the community list, except those the admin has removed (FR-37), so it is never empty and the user can browse without knowing what to search for. Live channels come first; the rest are grouped by country, then by town or city, and sorted by name, with channels not linked to a Gurdwara in their own group at the end. The list loads about 20 to 30 channels at a time, on request, rather than scrolling endlessly.

#### FR-13 - Search channels (M)

The user can find channels by typing one name at a time, in English or Punjabi, allowing for common spelling variants. Search covers all channels, not only nearby ones, except those the admin has removed (FR-37). How it runs is in [Implementation notes](implementation-notes.md#search).

| The user types | What is listed |
| --- | --- |
| A channel name (display name or YouTube title) | Channels with that name |
| A channel's @handle or the start of it, with or without the `@` | Channels whose handle starts with it |
| A Gurdwara name | Channels linked to that Gurdwara |
| A town, city, region or country | Channels of the Gurdwaras there (the Gurdwara's place, FR-35) |

| Order | Location set | No location set |
| --- | --- | --- |
| 1. Live channels | Nearest first | By name |
| 2. The rest | Nearest first | By name |

When a location is set, channels not linked to a Gurdwara have no distance, so they come last in their group, by name. If the search matches a town, the app offers to make it the user's place (FR-3), and when several towns share the name, the offer opens the FR-3 list to pick from; if nothing matches, it offers to suggest a channel (FR-14).

#### FR-6 - Channels in a list (M)

Every channel in a list shows its logo, its name and whether alerts are on for it, and lets the user turn alerts on or off. A live channel can be watched in one tap, which opens the stream on YouTube; when two or more of its streams are live, the user picks one from a short list showing each stream's title, cover image and start time, earliest first. Live channels are clearly set apart from channels that are not live.

### Channel details

#### FR-7 - Everything about a channel in one place (M)

Each channel has its own screen, opened from its row, with everything about it in plain view: watching when live, saving, alerts, directions (FR-30), opening it on YouTube, the next scheduled stream (FR-8), and the Gurdwara's name and address. Nothing is hidden behind long presses or overflow menus.

#### FR-8 - Next scheduled stream (C)

A channel's screen shows the time of its next scheduled stream, if there is one; its row shows the same time under the name.

#### FR-30 - Directions to the Gurdwara (S)

A channel linked to a Gurdwara offers directions to it, using the map apps on the device: the system's list on Android, a short list of installed apps (Apple Maps, Google Maps, Waze) on iOS, and Google Maps on the website.

### Saved channels and alerts

#### FR-9 - Save channels and turn on alerts (M)

The user can save any channel in the community channel list as a favorite and turn its alerts on or off. Turning the bell on also saves the channel; unsaving a channel also turns its bell off. An account can save up to 200 channels (NFR-27). Turning a bell on or off checks whether this device needs alerts (FR-10).

#### FR-10 - Notification permissions (M)

Nothing is saved or set to notify by default; the user picks which Gurdwaras they want alerts for. Each device asks for notification permission, and registers for alerts, only while it needs them, as follows.

**When:** each time the app starts or comes back to the foreground (including when it is opened from one of its alerts), after signing in, when the user turns alerts on or off for a channel (FR-9) or sends a suggestion (FR-14), and when they sign out or delete their account (FR-34).

**Check:** whether this device needs alerts. It does if the account has alerts on for at least one channel, has a pending suggestion (FR-14, FR-15), or is an admin (FR-31).

**Then, on a device that needs alerts:**

- **Permission not asked yet:** the app explains in plain words why alerts need permission, then shows the system's own prompt. The user can decline for now without seeing the system prompt, so an accidental refusal doesn't block alerts for good (iPhones show that prompt only once per app). After "Not now", the app asks again only when the user turns alerts on for a channel or sends a suggestion, not at start or sign-in.
- **Permission allowed:** the device registers for alerts without asking anything.
- **Permission off:** the app shows "Alerts are off on this phone" with a button that opens this app's notification settings (on the website, short steps for the browser instead, since a web page can't open them), and the device is unregistered.

**On a device that no longer needs alerts:** the app asks nothing, and unregisters the device if it is registered.

**On signing out:** this device is always unregistered first, even if the account still has alerts on, a pending suggestion or admin rights, since this device is leaving the account (FR-34).

**On deleting the account:** every device of the account is unregistered (FR-34).

**Unregistering** a device takes its push ID off all of its topics and off the server, and the app forgets the push ID it last sent, so that registering again later is always sent to the server ([Implementation notes](implementation-notes.md#alerts-and-push-ids)).

In a phone's or tablet's web browser the app never asks for notification permission; FR-18 says what happens there instead.

#### FR-11 - Saved channels list (M)

A Saved page lists all saved channels. The user can switch between all of them and only the ones with alerts on, and sees the number of channels in each. Live channels come first, then the channels that are not live, each sorted by name. A channel the admin has removed (FR-37) stays at the end of the list, marked as no longer tracked, until the user removes it.

#### FR-12 - Go-live alerts (M)

The user gets a push notification when a channel with its bell on goes live; tapping it opens the stream. If the stream has ended by then, the app opens the channel instead and says the stream has ended, showing any stream that is live now.

#### FR-33 - Alert tone (S)

Alerts play one of our own tones by default in native apps, and the user can change the tone in the app's settings. On Android, alerts use a "Live alerts" notification channel; changing the tone opens the system settings for that channel, where the user can pick any system tone or one of ours (the app adds its tones to the phone's notification sounds), and the system handles it from then on. On iPhone, the app offers a short list: iPhone default or one of our tones (Apple doesn't let apps use its other system tones); every push names the same sound file, and the app puts the chosen tone in place under that name. The tone is kept on each device and is not synced with the account: Android doesn't let an app change a notification channel's sound once the channel exists, and a system tone picked on one phone may not exist on another.

### Suggesting channels

#### FR-14 - Suggest a channel (S)

A registered user can suggest a new channel by pasting its YouTube channel link, with an optional short note. An anonymous user who opens Suggest is asked to sign in first (FR-1), so every suggestion comes from an account that can be traced. The app explains in simple steps how to copy the link from YouTube, and shows the channel's @handle before sending. Only channel links are accepted: an @handle link (`youtube.com/@name`, with or without `www.`, `m.` or `?si=`), a bare `@name`, or a `youtube.com/channel/UC…` link. Video links (`watch?v=`, `youtu.be/`, `/live/`, `/shorts/`) and old `/c/` or `/user/` links are refused, with a short explanation of how to get the channel's own link. The Gurdwara's name and location are asked for, but can be left empty for channels that don't belong to one place. Sending a suggestion may ask for notification permission (FR-10), so the user can be told when the channel is added (FR-15). Sending a suggestion never calls YouTube: the app tidies the link into a handle and matches it against active channels and other suggestions. If two active channels have the same handle stored, because one changed its handle and hasn't been refreshed yet, the one refreshed from YouTube most recently is the match. If the channel is already in the app and active, the user is told so straight away and shown the channel, so they can save it or turn on its alerts; nothing is saved for that suggestion. If someone has already suggested it and that suggestion is still pending, the new suggestion joins it. Otherwise it stays pending until an admin reviews it (FR-20). A channel that was rejected before can be suggested again, by anyone, and so can a channel the admin has removed; approving it restores the channel (FR-38). Each account can send up to 5 suggestions a day, and can't suggest a channel while its own suggestion for that channel is still pending; past the daily limit, the app tells them kindly that they can try again tomorrow (NFR-27).

#### FR-15 - Alerts when a channel is added or restored (S)

When the admin approves or restores a channel, everyone whose pending suggestion was for it gets a push notification in their own language saying it is now in the app; tapping it opens the channel, which shows as no longer tracked if it has since been removed (FR-37). This includes suggestions that joined an earlier one and those marked duplicate at approval (FR-20). When a removed channel is restored, everyone who still has it saved also gets a short alert in their own language that it is back in the app; their bells keep the setting they had before it was removed. Someone who both suggested the channel and has it saved gets only the first of these alerts, so each account gets one alert at most. Admin channel rejections send no alert.

### Language and platforms

#### FR-16 - Punjabi and English (M)

The whole app is available in Punjabi (Gurmukhi) and English, and the user can switch at any time. On first launch the app uses the phone's language if the app has it, and English otherwise. Push alerts arrive in the chosen language. When the language changes, the name of the user's town switches with it, taken from the place list (FR-3); a place with no Punjabi name keeps its English name.

#### FR-17 - Phones, tablets and the website (M)

The app is available for iOS and Android phones and tablets from the app stores, and as a website for desktop browsers, all built from one codebase.

#### FR-18 - Phone and tablet web browsers (M)

In a phone's or tablet's web browser (iPads included, although their browser presents itself as a desktop Mac), browsing and watching work as normal, with no banner or prompt to install, and the app never asks for notification permission (FR-10). Alerts need the app, so it is offered only when the user does something that needs alerts. Tapping a bell explains that alerts need the app and offers a button to the right app store, or to decline for now. After sending a suggestion, the confirmation adds that the app can tell them when the channel is added, with the same store button.

## Admin

Admin screens are part of the iOS and Android apps and of the website, built from the same codebase, and appear only for accounts with admin rights.

### Channels and Gurdwaras

#### FR-19 - Add a channel (M)

Admin adds a channel by pasting its YouTube URL or channel ID; the system turns the URL into the YouTube channel ID and fetches the channel's YouTube title, @handle and logo. The admin also gives the channel a display name, in English and optionally Punjabi, which is the name the app shows. The admin types it; it isn't filled in from the YouTube title, since it stays in our records after the YouTube data is deleted (FR-37). When the channel belongs to a Gurdwara, the admin links it to one (FR-35); channels that don't belong to one place have none. Pasting a removed channel's link or ID offers to restore it instead, and if the channel isn't found in our records, the admin can pick a removed channel whose YouTube data was deleted and restore that one (FR-37).

#### FR-35 - Link a channel to a Gurdwara (M)

Admin links a channel to a Gurdwara by picking one of the existing Gurdwaras or adding a new one with its name and street address, in English and optionally in Punjabi, its exact location and its place. The exact location is set by dropping a pin on a map, or by pasting its coordinates (for example, copied from Google Maps). The place is the Gurdwara's town or city, picked from the app's place list (FR-3), which also gives its region and country in both languages. Once the exact location is set, the nearest place in the list is filled in. The admin can change it with the same search as FR-3, where distances are measured from the exact location.

#### FR-36 - Edit Gurdwara details (M)

Admin edits a Gurdwara's details (FR-35) by finding it in the list of Gurdwaras, or from a channel linked to it. A Gurdwara's details also list the channels linked to it, including removed ones, and each opens that channel.

#### FR-37 - Edit, remove and restore channels (M)

Admin edits or removes a channel by finding it in the list. A removed channel stays in the admin's channel list, where the admin can restore it. For users it no longer appears on the home screen, in the full list or in search (FR-5, FR-28, FR-13), and saved lists show it as no longer tracked (FR-11); its streams are deleted and no longer checked ([Live status checking](live-status-checking.md#websub-subscriptions-and-channel-details)). Restoring makes the channel active again with its earlier display names and Gurdwara, looks its details up on YouTube again, and sends the alerts in FR-15. When an edit takes a channel off a Gurdwara that has no other channel, the admin is warned that the Gurdwara record will be deleted, and it is deleted when the edit is saved.

A channel that YouTube no longer returns, for example because it was deleted there, is marked "not found on YouTube" in the admin's channel list. If it doesn't come back within 29 days, its YouTube data is deleted and it becomes a removed channel ([Live status checking](live-status-checking.md#refreshing-and-deleting-youtube-data)). It keeps its display name, Gurdwara and place in saved lists, where a plain picture replaces its logo. Pasting its link no longer finds it. So when the admin adds a channel (FR-19) or approves a suggestion (FR-38) and the channel isn't found in our records, the app asks "Was this channel here before?" and lists the removed channels whose YouTube data was deleted, those at the chosen Gurdwara first. Picking one restores it with the YouTube data just looked up, instead of adding a new channel; if there are none, the app doesn't ask. The admin can also restore such a channel from the channel list, by pasting its YouTube link there.

### Suggestions

#### FR-20 - Review suggestions (M)

Admin reviews suggestions and either approves them (FR-38) or rejects them. Suggestions for the same handle are reviewed once, with a count of how many people asked, and the decision applies to all of them: approving marks the others duplicate and links them to the channel, and rejecting rejects them all. What people sent is never edited; the admin's corrections go on the channel and Gurdwara. Their senders are told when the channel is approved (FR-15).

#### FR-38 - Approve a suggestion (M)

Approving a suggestion has two steps. First the admin looks the handle up on YouTube: the first time it is looked up, and only a checkpoint, not an approval. If the handle turns out to belong to an active channel that is already listed (for example after a handle change), the suggestion is marked duplicate instead; if it belongs to a removed channel, approving restores that channel (FR-37) instead of adding a new one. A removed channel whose YouTube data was deleted can't be recognised this way, so when the channel isn't found in our records, the admin can pick one of those to restore instead of adding a new one (FR-37). Otherwise the admin checks and corrects the display name and Gurdwara (FR-35), filled in from what people sent; the channel link itself can't be changed at this step (for the wrong channel, the admin rejects it and adds the right one separately, FR-19). The suggestion is approved only when the admin confirms; backing out leaves it pending.

#### FR-31 - New suggestion alerts (C)

Admins get a push notification for every new suggestion; one that joins a pending suggestion for the same channel says so, with how many people have now asked; tapping it opens the suggestion for review in the app, or on the website on a desktop. If the suggestion has since been decided, or deleted with its account (FR-34), the app opens the review queue and says so. A device that signs out of an admin account stops getting them (FR-34).

### Activity log

#### FR-29 - Admin activity log (C)

Every admin action (adding, editing, removing or restoring a channel; adding or editing a Gurdwara's details, or deleting a Gurdwara record when its last channel leaves it; approving or rejecting a suggestion) is recorded with who did it, when, and what changed. Admins can view this log.

## Backend

### Watching YouTube channels

#### FR-21 - WebSub subscriptions (M)

Subscribe a channel to WebSub when added or restored, unsubscribe when removed, and renew each subscription before its lease ends. Every channel's YouTube title, @handle and logo URL are refreshed once a day ([Live status checking](live-status-checking.md#refreshing-and-deleting-youtube-data)). WebSub only reports future uploads, so when a channel is added or restored, or re-subscribed after its subscription lapsed or failed, the server also reads its RSS feed once straight away. Lease length and renewal timing are set in [Live status checking](live-status-checking.md).

#### FR-22 - WebSub pings (M)

Answer WebSub verification challenges and record video IDs from incoming pings.

#### FR-23 - RSS feed backup checks (M)

Check channel RSS feeds regularly as a backup to WebSub. How often, retries, and which entries are skipped are set in [Live status checking](live-status-checking.md).

#### FR-24 - Live status checks (M)

Every minute, and soon after a new video is found, the scheduler checks tracked streams with batched `videos.list` calls and detects when a stream goes live and when it ends; scheduled streams are always tracked. Batching, intervals and priorities are set in [Live status checking](live-status-checking.md).

#### FR-27 - Stop watching videos that are not live streams (M)

Stop watching a video when YouTube shows it is an ordinary upload rather than a live stream or it is no longer available (deleted or made private), or when it never started (a cancelled stream ends up here). The signals for each are in [Live status checking](live-status-checking.md).

### Live status and alerts

#### FR-25 - Live status kept in our own database (M)

Keep each channel's live status in our own database so the app never calls YouTube itself.

#### FR-26 - Send go-live alerts (M)

Send a go-live alert when a channel goes from not live to live, and never more than one per stream (NFR-9). The full rules, including several streams on one channel, restarts and videos first seen late, are in [Live status checking](live-status-checking.md), along with how long ended and stopped streams are kept.

#### FR-32 - Push notification log (M)

Log every push notification sent, with its type, time and whether FCM accepted it: one entry per topic send for go-live and new-suggestion alerts, and one per account for suggestion-approved and channel-restored alerts (never one per device). Entries are kept about 7 days. Admins can view this log.
