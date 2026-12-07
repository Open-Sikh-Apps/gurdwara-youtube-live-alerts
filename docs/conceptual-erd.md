# Conceptual ER diagram

Dec 5, 2026 · @Jasdeep Singh

The data model has eight strong entities, one weak entity and one specialization. A channel can belong to a Gurdwara. Users save channels through a many-to-many relationship that has its own attributes. Streams and the WebSub subscription belong to a channel, and an approved suggestion results in a channel. Every admin change is recorded as an ADMIN ACTION (the audit log), and every push notification sent is recorded as a NOTIFICATION. ACCOUNT holds what every account has and is specialized into USER and ADMIN: each account is a User, an Admin or both (total, overlapping).

## Diagram

![Conceptual ERD in Chen notation: 11 entities, 12 relationships, 1 specialization](../diagrams/conceptual-erd.drawio.svg)

The editable source is [conceptual-erd.drawio.svg](../diagrams/conceptual-erd.drawio.svg); open it in draw.io to change it.

Cardinality follows Lecture 7: each label sits beside the entity it counts and gives the full min..max range. For example, 0..N beside STREAM and 1..1 beside CHANNEL on BROADCASTS mean a channel broadcasts 0 to N streams and each stream belongs to exactly one channel. Search Location, Display Name, Localized Details, Stream Times and Check Schedule are composite attributes. Display Name is multivalued (one name per language), and the app shows it in the user's language, then English, then the YouTube Title. Localized Details is multivalued too: one set of Gurdwara Name and address per language, English required and Punjabi optional, with English as the fallback. Derived attributes are not stored: Is Anonymous comes from Supabase Auth, Is Live and Next Scheduled Start from the channel's streams, Push Topics from the Channel ID and the app's languages, State from the stream's times and Stop Reason, and Cover URL from the Video ID.

## Entities and attributes

| Entity | Type | Key | Attributes | Notes |
| --- | --- | --- | --- | --- |
| CHANNEL | Strong | Channel ID (YouTube) | YouTube Title, YouTube Handle and Logo URL (all refreshed at each lease renewal); Display Name {Language, Name}, optional; Status (active or removed); Is Live (derived); Next Scheduled Start (derived, FR-8); Push Topics (multivalued, derived) | A removed channel stays in the database so saved lists can show it greyed out (FR-19). |
| GURDWARA | Strong | Gurdwara ID | Latitude; Longitude; Localized Details {Language, Gurdwara Name, Street Address, City, Region, Country} | Stored once, however many channels it has. Distance (FR-5), grouping by city (FR-28) and directions (FR-30) use its location. |
| ACCOUNT | Strong, superclass | Account ID (Supabase Auth user ID) | Is Anonymous (derived from Supabase Auth); Language | Specialized into USER and ADMIN, total and overlapping: every account is at least one of them and can be both. An admin account must be registered. |
| USER | Subclass of ACCOUNT | Account ID (inherited) | Search Location (Place Name, Latitude, Longitude), optional; Search Radius | Place Name is the geocoder's short label in one language, such as "Calgary, AB, Canada". Location and radius sync across devices with the account (FR-1, FR-3, FR-4). |
| ADMIN | Subclass of ACCOUNT | Account ID (inherited) | None of its own | Manages channels and reviews suggestions (FR-19, FR-20). An ADMIN row is the only source of admin rights: the owner adds it by hand in the Supabase dashboard, for a registered account only, and database rules check for it. |
| CLIENT | Strong | Client ID (install ID) | Push Token; Platform (iOS, Android, web) | Keyed by an install ID, not the push token: FCM rotates tokens, and a key should be stable. |
| STREAM | Strong | Video ID (YouTube) | Title; Cover URL (derived from Video ID); State (upcoming, live, ended or stopped; derived); Stop Reason (not a live stream, cancelled, deleted or private), optional; Notified At; Stream Times (Scheduled Start, Actual Start, Actual End); Check Schedule (Priority, Next Check At) | Every video being watched (FR-24, FR-26). Ended streams are purged after about 30 days. |
| SUGGESTION | Strong | Suggestion ID | Channel URL (as pasted); Channel Key (the tidied @handle, lowercase, or the channel ID for a `/channel/` link; always filled), matched against CHANNEL's YouTube Handle or Channel ID to catch duplicates without calling YouTube; Gurdwara Location (the proposed Gurdwara's name and place), optional; Note, optional; Submitted At; Review Status (pending, approved, rejected or duplicate) | FR-14, FR-15, FR-20, FR-31. A duplicate is linked to its channel through RESULTS IN and never reaches the admin queue. Holds what the admin needs to add the channel; live and status fields stay on CHANNEL. On approval the admin links the channel to an existing Gurdwara or creates one. |
| ADMIN ACTION | Strong | Action ID | Action Type (add, edit or remove a channel; add or edit a Gurdwara; approve or reject a suggestion); Performed At; Details (what changed) | The audit log (FR-29). Entries are only ever added, never edited or deleted. |
| NOTIFICATION | Strong | Notification ID | Type (go-live, suggestion approved, new suggestion); Target (a topic or an account); Sent At; Result (sent or failed) | The notification log (FR-32): one row per send, by topic, not per user. A go-live alert writes one row per language topic. Kept about 90 days; the stream link is cleared when its stream is purged. |
| WEBSUB SUBSCRIPTION | Weak, owned by CHANNEL | Channel ID (from its owner) | Lease Expiry; Status (pending, active or failed) | Has no key of its own; exists only while its channel is active (FR-21, FR-22). Pending = waiting for the hub to verify; failed = retried next run. Expired is not a status: it follows from Lease Expiry. |

SAVES is a relationship with its own attributes: Notify (bell on or off) and Saved At (FR-9, FR-11). As a many-to-many relationship it becomes a junction table in the logical model.

Push Topics is a multivalued derived attribute of CHANNEL: one topic per app language, named `ch_<Channel ID>_<language>` (for example `ch_UCxxxx_pa`). The name alone says which channel a topic belongs to, so no table is needed, and YouTube channel IDs only use characters FCM allows in topic names. Which push tokens subscribe follows from the Notify attribute of SAVES and the user's language, and CLIENT records no topic state: on a language change, the server moves all of the user's push tokens to the new language's topics. New-suggestion alerts (FR-31) go to one `admins` topic, which the devices of admin accounts subscribe to.

## Relationships

| Relationship | Reading | Source |
| --- | --- | --- |
| ACCOUNT USES CLIENT | An Account uses 0 to N Clients. Each Client is used by exactly 1 Account, so admin-only accounts get alerts too (FR-31). | FR-1, FR-10 |
| USER SAVES CHANNEL | A User saves 0 to N Channels. A Channel is saved by 0 to N Users. | FR-9, FR-11 |
| USER SENDS SUGGESTION | A User sends 0 to N Suggestions. Each Suggestion is sent by exactly 1 User. | FR-14, FR-15 |
| SUGGESTION RESULTS IN CHANNEL | A Suggestion results in 0 or 1 Channel (new, or an existing one for a duplicate). A Channel results from 0 to N Suggestions. | FR-20 |
| ADMIN PERFORMS ADMIN ACTION | An Admin performs 0 to N Admin Actions. Each Admin Action is performed by exactly 1 Admin. | FR-19, FR-20, FR-29 |
| ADMIN ACTION CHANGES CHANNEL | An Admin Action changes 0 or 1 Channel (add, edit or remove). A Channel is changed by 0 to N Admin Actions. | FR-19 |
| ADMIN ACTION EDITS GURDWARA | An Admin Action edits 0 or 1 Gurdwara (add or edit). A Gurdwara is edited by 0 to N Admin Actions. | FR-19, FR-29 |
| ADMIN ACTION DECIDES SUGGESTION | An Admin Action decides 0 or 1 Suggestion (approve or reject). A Suggestion is decided by 0 or 1 Admin Action (none while pending). Approving a new channel is one action that decides the suggestion and adds the channel. | FR-20 |
| CHANNEL HAS WEBSUB SUBSCRIPTION | A Channel has 0 or 1 WebSub Subscription. Each subscription belongs to exactly 1 Channel (identifying relationship). | FR-21 |
| CHANNEL BROADCASTS STREAM | A Channel broadcasts 0 to N Streams, including several at once. Each Stream is broadcast by exactly 1 Channel. | FR-24 |
| CHANNEL BELONGS TO GURDWARA | A Channel belongs to 0 or 1 Gurdwara (none for channels not tied to one place). A Gurdwara has 1 to N Channels. | FR-5, FR-19 |
| NOTIFICATION ANNOUNCES STREAM | A Notification announces 0 or 1 Stream (go-live alerts announce one; suggestion alerts none). A Stream is announced by 0 to N Notifications, one per language topic. | FR-12, FR-32 |

## Decisions

| Question | Decision | Why |
| --- | --- | --- |
| Is a Gurdwara its own entity? | Yes. GURDWARA holds the location and the name and address per language. A channel belongs to 0 or 1 Gurdwara; a Gurdwara has 1 to N channels. Adding or editing a Gurdwara is its own admin action (EDITS), separate from channel changes. | With names and addresses in two languages, repeating them on every channel of a Gurdwara would risk copies that disagree. |
| Are users and admins separate? | Yes, as two subclasses of ACCOUNT. ACCOUNT keeps the common attributes (Account ID, Is Anonymous, Language). USER keeps Search Location and Search Radius and its relationships with CHANNEL and SUGGESTION; ACCOUNT uses CLIENT, so every account has devices. ADMIN has no attributes of its own, only its own relationships. | Users and admins do different things, and an account can't be neither. The diagram shows that instead of hiding admin in a flag. |
| Is language per user or per device? | Per user, synced across devices. Each Client keeps no topic record. When the user changes language, the server unsubscribes every push token of theirs from the topics of their bell-on channels in all languages, then subscribes them in the new one. This works for any number of languages and reaches phones that are offline. | FR-1 says settings follow a signed-in user. |
| What happens to ended streams? | The Stream is marked ended and no longer checked. A daily cleanup deletes it about 30 days later. A video first seen after it has ended is stored as ended with no alert, and one first seen already live alerts only if it started in the last 30 minutes, so a purged video that a feed reports again can't alert. | WebSub can ping late or twice, and a channel's RSS feed keeps listing its last 15 videos for weeks. The kept row marks the video as already seen, so it isn't checked again and can't alert twice (FR-26). |
| Is a Suggestion linked to its user and channel? | Yes, to the User who sent it and to the Channel it resulted in (0..1). | FR-15 needs the suggester; the channel link handles duplicate suggestions. |
| One Stream entity, or Video plus LiveStream? | One STREAM with a derived State (upcoming, live, ended or stopped). It replaces Video and LiveStream in the Tech stack tab. | Rows never move between tables, and Notified At stays with the stream. |
| Where do location and radius live? | On USER: Search Location and Search Radius. The device location from FR-2 and a place typed in FR-3 both set the same Search Location. | They follow the account across devices (FR-1). |
| What happens when the admin removes a channel? | CHANNEL Status becomes removed. Its WebSub subscription is cancelled and its streams stop being checked. It leaves Home and search, and saved lists show it greyed out with a short "No longer tracked" note. | Users see what happened instead of the channel silently vanishing. One flag on the channel covers every saved record. |
| How are admin actions recorded? | Each add, edit or removal of a channel, each add or edit of a Gurdwara, and each approval or rejection of a suggestion is an ADMIN ACTION, linked to the admin who did it and to what it touched. Who reviewed a suggestion, and when, is read from it. | One audit log covers FR-19 and FR-20 without a separate reviewer field, and nothing is overwritten. |
| How does an account become an admin? | The owner adds an ADMIN row by hand in the Supabase dashboard, only for a registered account. There is no in-app screen for it in v1. | One source of admin rights that can't drift; a promotion screen would be a security risk a small team doesn't need. |
| Which text is stored in two languages? | Admin-entered Display Name and Gurdwara details (Localized Details): English required, Punjabi optional. YouTube titles are stored as YouTube gives them; a user's Place Name is kept in one language. | We control what the admin types; YouTube text and geocoder labels we don't. Search matches either script (FR-13). |
| How are duplicate suggestions handled? | By handle, with no YouTube call. A suggestion whose Channel Key matches a listed channel's YouTube Handle or Channel ID is saved straight away as duplicate, linked to that channel, and the user is shown the channel. Suggestions sharing a Channel Key are reviewed once. If the lookup at approval shows the handle belongs to a listed channel (after a handle change), the suggestion becomes duplicate. When the admin approves a channel, other pending suggestions for it become duplicate too. A suggestion for a channel the admin removed is a normal pending suggestion; approving it re-activates the channel. | The admin only reviews new channels, the user gets an instant answer, and every attempt is still recorded for the daily limit (NFR-27). |
| Which links can users suggest? | Channel links only: an @handle link, a bare @handle, or a `/channel/UC…` link. Video links and old `/c/` or `/user/` links are refused with a message saying what to tap. | These can be checked and matched without YouTube, so user suggestions use no API quota (NFR-29), and the @handle link is easy to copy from YouTube's Share button on every platform. |
| How are channel logos and stream covers shown without API calls? | The admin's lookup already returns the channel's logo URL, so CHANNEL stores it as Logo URL and refreshes it at each lease renewal. A stream's cover is the derived Cover URL on STREAM: its address follows from the Video ID (`i.ytimg.com/vi/<Video ID>/hqdefault.jpg`). The app loads both straight from Google's image servers. | No extra quota or calls from users (NFR-29), and the daily refresh keeps stored YouTube data current, as YouTube's API policies require. |
| Is Stream State stored? | No, it is derived: Stop Reason set means stopped; else Actual End means ended; else Actual Start means live; else upcoming. Stopped replaces the old name "dropped". The logical model may still store it as an indexed column for the every-minute check. | Avoids a stored value that can disagree with the times, and keeps "dropped" from being confused with a dropped connection. |
| Are notifications logged? | Yes, as NOTIFICATION, one row per send by topic or account. Stream Notified At stays as the at-most-once guard. | Shows what was sent and whether FCM accepted it, for debugging (FR-32). |
| Which name does a channel show? | The admin's Display Name in the user's language, then in English, then the YouTube Title. Display Name is separate from Gurdwara Name: one Gurdwara can have several channels, and some channels belong to none. | YouTube titles are often long or mixed-script; a short name in the user's language is easier for elderly users, and the YouTube Title is still what they see on YouTube. |

## Several streams on one channel

The model already allows this: a CHANNEL broadcasts 0 to N STREAMS, and Is Live is derived from them. A channel can stream from two halls or cameras at once, schedule several streams ahead (Nitnem, Rehras), or restart after a dropped connection, which YouTube treats as a new video.

| Situation | Handling |
| --- | --- |
| Two or more streams live at once | One LIVE badge on the channel row. Tapping it opens the stream directly if only one is live; with two or more, it shows a short list of large buttons, one per stream, each with its title and cover image. |
| A second stream goes live while one is already live | No second alert: followers already know the channel is live. Both streams show in the app. |
| A stream goes offline and comes back (restart under a new video ID) | Followers are alerted again when the channel comes back online. |
| Several upcoming streams | The card shows the next one only (FR-8). Each stream is checked at its own priority. |
| An alert is tapped | It opens the stream that triggered it, by its video ID. |

Alert rule: send a go-live alert whenever a channel goes from not live to live, including after it went offline. Each stream still alerts at most once (FR-26). Before deciding, the scheduler rechecks the channel's other live streams in the same `videos.list` batch, so a stream that already ended but isn't marked ended yet can't block the alert. The stream title comes from that same call.

## Notes

Notification permission is not stored on CLIENT. The phone's settings are the source of truth and can change without the app knowing. The app checks permission each time it opens and shows "Alerts are off on this phone" if bells are on but permission is off.

The LiveStatus version row is left out here. It only exists as the Supabase Realtime refresh signal, so it belongs in the logical model.
