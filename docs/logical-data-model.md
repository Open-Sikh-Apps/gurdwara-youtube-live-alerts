# Logical data model

Dec 31, 2026

The logical model turns the [Conceptual ERD](conceptual-erd.md) into relations (tables): every entity, relationship and special attribute becomes tables with attributes, keys, domains and integrity rules. It is mapped in four steps (strong entities, relationships, weak entities, special attributes) and written in two forms: the **relational schema** (each relation in one line, then the domain of each attribute) and the **tabular representation** (each relation as a table with a few sample rows).

The result is 16 tables. [Normalization](normalization.md) checks every one of them up to Third Normal Form (3NF).

## Notation

- <ins>Underlined</ins> attributes form the primary key.
- A `#` after an attribute marks a foreign key: `Gurdwara_ID#` refers to the primary key of GURDWARA.
- Each domain line reads `Attribute → data type, meaning and rule`.
- Table names are in capitals and attribute names use underscores, as on the conceptual ERD.
- Sample rows are made-up data. Long IDs are shortened so the tables fit: `UC…A` stands for a YouTube channel ID and `u-01` for an account UUID.

## Mapping steps

### Step 1: Strong entities

Each strong entity becomes a table, its simple attributes become fields, and its key becomes the primary key.

| Entity | Table | Primary key |
| --- | --- | --- |
| CHANNEL | CHANNEL | Channel_ID |
| GURDWARA | GURDWARA | Gurdwara_ID |
| ACCOUNT | ACCOUNT | Account_ID |
| PLACE | PLACE | Place_ID |
| CLIENT | CLIENT | Client_ID |
| STREAM | STREAM | Video_ID |
| SUGGESTION | SUGGESTION | Suggestion_ID |
| ADMIN_ACTION | ADMIN_ACTION | Action_ID |
| NOTIFICATION | NOTIFICATION | Notification_ID |

**Specialization (ACCOUNT into USER and ADMIN).** The specialization is total and overlapping, so it maps to one table for the superclass and one per subclass, each subclass keyed by the superclass key. USER and ADMIN therefore have `Account_ID#` as both primary and foreign key. Every account has a USER row, made with the account at the device's first anonymous sign-in, and an account with admin rights also has an ADMIN row, so every account has a row in at least one (total). A single table with an "is admin" flag was not used, because the ERD makes the ADMIN row the only source of admin rights, added by the owner by hand.

### Step 2: Relationships

| Relationship | Type | Mapped as |
| --- | --- | --- |
| ACCOUNT USES CLIENT | 1:N | `Account_ID#` in CLIENT |
| USER SAVES CHANNEL | M:N | New table SAVED_CHANNEL (`Account_ID#`, `Channel_ID#`), with the relationship's own attributes Notify and Saved_At |
| USER SENDS SUGGESTION | 1:N | `Account_ID#` in SUGGESTION |
| USER IS_NEAR PLACE | 1:N (0..1 place per user) | `Place_ID#` in USER, optional: the chosen place |
| SUGGESTION RESULTS_IN CHANNEL | 1:N (0..1 channel per suggestion) | `Channel_ID#` in SUGGESTION, optional |
| ADMIN PERFORMS ADMIN_ACTION | 1:N (0..1 admin per action) | `Admin_ID#` in ADMIN_ACTION, optional |
| ADMIN_ACTION CHANGES CHANNEL | 1:N (0..1 channel per action) | `Channel_ID#` in ADMIN_ACTION, optional |
| ADMIN_ACTION EDITS GURDWARA | 1:N (0..1 Gurdwara record per action) | `Gurdwara_ID#` in ADMIN_ACTION, optional |
| ADMIN_ACTION DECIDES SUGGESTION | 1:N (0..1 action per suggestion) | `Action_ID#` in SUGGESTION, optional |
| CHANNEL BROADCASTS STREAM | 1:N | `Channel_ID#` in STREAM |
| CHANNEL BELONGS_TO GURDWARA | 1:N (0..1 Gurdwara per channel) | `Gurdwara_ID#` in CHANNEL, optional |
| GURDWARA IS_IN PLACE | 1:N (exactly 1 place per Gurdwara) | `Place_ID#` in GURDWARA, required |
| NOTIFICATION ANNOUNCES STREAM | 1:N (0..1 stream per notification) | `Video_ID#` in NOTIFICATION, optional |
| NOTIFICATION CONCERNS SUGGESTION | 1:N (0..1 suggestion per notification) | `Suggestion_ID#` in NOTIFICATION, optional |
| NOTIFICATION SENT_TO ACCOUNT | 1:N (0..1 account per notification) | `Account_ID#` in NOTIFICATION, optional |
| NOTIFICATION REFERS_TO CHANNEL | 1:N (0..1 channel per notification) | `Channel_ID#` in NOTIFICATION, optional |
| CHANNEL HAS WEBSUB_SUBSCRIPTION | Identifying | Step 3 |

Every 1:N relationship puts the foreign key on the N side. DECIDES is 1:N because one action decides a whole group of suggestions (FR-20), so its key goes on SUGGESTION; a pending suggestion simply has no Action_ID#, and who decided it, and when, is read from that action.

### Step 3: Weak entities

WEBSUB_SUBSCRIPTION becomes its own table and takes the key of its owner, CHANNEL. It has no partial key, because a channel has at most one subscription, so `Channel_ID#` alone is its primary key.

### Step 4: Special attributes

| Attribute | Kind | Mapped as |
| --- | --- | --- |
| USER GPS_Location | Composite | Fields GPS_Latitude and GPS_Longitude in USER |
| STREAM Stream_Times | Composite | Fields Scheduled_Start, Actual_Start and Actual_End in STREAM |
| STREAM Check_Schedule | Composite | Fields Priority, Next_Check_At and Last_Checked_At in STREAM |
| SUGGESTION Gurdwara_Location {Name, Address} | Composite | Fields Gurdwara_Location_Name and Gurdwara_Location_Address in SUGGESTION |
| CHANNEL Display_Name {Language, Name} | Multivalued, composite | New table CHANNEL_DISPLAY_NAME, key (Channel_ID, Language) |
| GURDWARA Localized_Details {Language, Gurdwara_Name, Street_Address} | Multivalued, composite | New table GURDWARA_DETAILS, key (Gurdwara_ID, Language) |
| PLACE Localized_Details {Language, Place_Name, Region, Country} | Multivalued, composite | New table PLACE_DETAILS, key (Place_ID, Language) |
| ACCOUNT Is_Anonymous | Derived | Not stored: read from Supabase Auth |
| USER Location_Source | Derived | Not stored: `gps` when GPS_Latitude is set, `place` when Place_ID# is set (see [Normalization](normalization.md#3nf-transitive-dependencies)) |
| Town named for a GPS point | Derived | Not stored: the PLACE nearest the GPS point, found with PostGIS when it is shown (see [Normalization](normalization.md#3nf-transitive-dependencies)) |
| CHANNEL Is_Live, Next_Scheduled_Start | Derived | Not stored: computed from the channel's streams |
| CHANNEL Push_Topics | Multivalued, derived | Not stored: `ch_<Channel_ID>_<Language>` for each app language |
| STREAM State | Derived | Not stored: computed from Stop_Reason and the stream times (see [Normalization](normalization.md#3nf-transitive-dependencies)) |
| STREAM Cover_URL | Derived | Not stored: `i.ytimg.com/vi/<Video_ID>/hqdefault.jpg` |

## Relational schema

### ACCOUNT

ACCOUNT (<ins>Account_ID</ins>, Language)

- Account_ID → uuid, the Supabase Auth user ID, must be in Supabase Auth
- Language → char(2), the app language, `en` or `pa`; default: the phone's language if the app has it, otherwise `en` (FR-16)

### USER

USER (<ins>Account_ID#</ins>, GPS_Latitude, GPS_Longitude, Search_Radius, Place_ID#)

- Account_ID# → uuid, refers to Account_ID in ACCOUNT
- GPS_Latitude → decimal(5,3), between −90 and 90, rounded on the device as NFR-31 sets (hence 3 decimal places), optional
- GPS_Longitude → decimal(6,3), between −180 and 180, rounded the same way, optional; set and cleared together with GPS_Latitude
- Search_Radius → smallint, kilometres, one of the app's preset distances; default 25 (FR-4)
- Place_ID# → int, refers to Place_ID in PLACE, optional: the place the user chose; empty while the GPS point is set

The user's location is either a GPS point (FR-2) or a chosen place (FR-3), never both; with neither, no location is set. Distances are measured from the GPS point when there is one, otherwise from the chosen PLACE's Latitude and Longitude. The town named for a GPS point is the nearest PLACE, looked up when it is shown.

### ADMIN

ADMIN (<ins>Account_ID#</ins>)

- Account_ID# → uuid, refers to Account_ID in ACCOUNT; the account must be registered (not anonymous)

### CLIENT

CLIENT (<ins>Client_ID</ins>, Push_ID, Registered_At, Platform, Account_ID#)

- Client_ID → uuid, made by the app and kept until the device leaves its account (FR-34); when it is made is in [Implementation notes](implementation-notes.md#alerts-and-push-ids)
- Push_ID → text, the device's FCM registration (its Firebase Installation ID, or a registration token while FCM moves to installation IDs), unique, required: a Client exists only while its device needs alerts and has permission (FR-10)
- Registered_At → timestamptz, when the device last sent its Push_ID, required; default: when the row is saved
- Platform → varchar(7), `ios`, `android` or `web`
- Account_ID# → uuid, refers to Account_ID in ACCOUNT

### PLACE

PLACE (<ins>Place_ID</ins>, Latitude, Longitude, Population)

- Place_ID → int, the GeoNames ID
- Latitude → decimal(9,6), between −90 and 90
- Longitude → decimal(9,6), between −180 and 180
- Population → int; which places the list holds, and which it keeps when they drop out, is in [Tech stack: Place list](tech-stack.md#place-list)

### PLACE_DETAILS

PLACE_DETAILS (<ins>Place_ID#</ins>, <ins>Language</ins>, Place_Name, Region, Country)

- Place_ID# → int, refers to Place_ID in PLACE
- Language → char(2), `en` or `pa`; every place has an `en` row
- Place_Name → text, the place's name in that language
- Region → text, the province or state name in that language, optional
- Country → text, the country name in that language

### GURDWARA

GURDWARA (<ins>Gurdwara_ID</ins>, Latitude, Longitude, Place_ID#)

- Gurdwara_ID → int, generated by the database
- Latitude → decimal(9,6), between −90 and 90
- Longitude → decimal(9,6), between −180 and 180
- Place_ID# → int, refers to Place_ID in PLACE, required: the town the Gurdwara is in, which gives its region and country (FR-35)

### GURDWARA_DETAILS

GURDWARA_DETAILS (<ins>Gurdwara_ID#</ins>, <ins>Language</ins>, Gurdwara_Name, Street_Address)

- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA
- Language → char(2), `en` or `pa`; every Gurdwara record has an `en` row
- Gurdwara_Name → varchar(150)
- Street_Address → varchar(200)

### CHANNEL

CHANNEL (<ins>Channel_ID</ins>, YouTube_Channel_ID, YouTube_Title, YouTube_Handle, Logo_URL, YouTube_Refreshed_At, Status, Gurdwara_ID#)

- Channel_ID → int, generated by the database: our own ID, which stays when the YouTube data is deleted
- YouTube_Channel_ID → text, starts with `UC`, unique
- YouTube_Title → text, as YouTube gives it
- YouTube_Handle → varchar(30), the @handle without the `@`, in lowercase (YouTube handles are 3 to 30 characters and not case-sensitive). Not unique: a channel can take a handle that another gave up before our copy of the other one is refreshed, so for a while both can have it stored
- Logo_URL → text, a YouTube image address
- YouTube_Refreshed_At → timestamptz, when YouTube last returned the channel; default: when the row is saved
- Status → varchar(7), `active` or `removed`; default `active`
- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA, optional

The five YouTube attributes are refreshed every day. They are required while the channel is active; a removed channel has all of them or none (see [Integrity rules](#integrity-rules)).

### CHANNEL_DISPLAY_NAME

CHANNEL_DISPLAY_NAME (<ins>Channel_ID#</ins>, <ins>Language</ins>, Name)

- Channel_ID# → int, refers to Channel_ID in CHANNEL
- Language → char(2), `en` or `pa`; every channel has an `en` row
- Name → varchar(100), the display name the admin chose

### WEBSUB_SUBSCRIPTION

WEBSUB_SUBSCRIPTION (<ins>Channel_ID#</ins>, Lease_Expiry, Status)

- Channel_ID# → int, refers to Channel_ID in CHANNEL
- Lease_Expiry → timestamptz, optional (empty while pending)
- Status → varchar(13), `pending`, `active`, `unsubscribing` or `failed`; default `pending`, until YouTube confirms

### SAVED_CHANNEL

SAVED_CHANNEL (<ins>Account_ID#</ins>, <ins>Channel_ID#</ins>, Notify, Saved_At)

- Account_ID# → uuid, refers to Account_ID in USER
- Channel_ID# → int, refers to Channel_ID in CHANNEL
- Notify → boolean, the bell; default false: nothing is set to notify unless the user turns it on (FR-10)
- Saved_At → timestamptz, default: when the row is saved

### STREAM

STREAM (<ins>Video_ID</ins>, Title, Stop_Reason, Notified_At, Scheduled_Start, Actual_Start, Actual_End, Priority, Next_Check_At, Last_Checked_At, Channel_ID#)

- Video_ID → char(11), the YouTube video ID
- Title → text, as YouTube gives it
- Stop_Reason → varchar(15), `not_live`, `unavailable` or `never_started`, optional
- Notified_At → timestamptz, when the go-live alert was sent, optional (at most one alert per stream)
- Scheduled_Start → timestamptz, optional (unscheduled streams have none)
- Actual_Start → timestamptz, optional
- Actual_End → timestamptz, optional; only after Actual_Start
- Priority → smallint, 1 to 5; default 1, the priority of a just-discovered video ([Live status checking](live-status-checking.md#check-intervals-by-state))
- Next_Check_At → timestamptz, optional (empty once the stream has ended or stopped); default: when the row is saved, so a just-discovered video is checked at once
- Last_Checked_At → timestamptz, when the video was last checked with YouTube, optional (empty until its first check); spare slots in a check run go to the upcoming videos checked longest ago ([Live status checking](live-status-checking.md#what-each-check-run-does))
- Channel_ID# → int, refers to Channel_ID in CHANNEL

### SUGGESTION

SUGGESTION (<ins>Suggestion_ID</ins>, Channel_Key, Gurdwara_Location_Name, Gurdwara_Location_Address, Note, Submitted_At, Review_Status, Account_ID#, Channel_ID#, Action_ID#)

- Suggestion_ID → bigint, generated by the database
- Channel_Key → text, the tidied @handle in lowercase, or the YouTube channel ID for a `/channel/` link
- Gurdwara_Location_Name → varchar(150), the proposed Gurdwara's name as typed, optional
- Gurdwara_Location_Address → varchar(200), its address as typed, optional
- Note → varchar(300), optional
- Submitted_At → timestamptz, default: when the row is saved
- Review_Status → varchar(9), `pending`, `approved`, `rejected` or `duplicate`; default `pending`, until an admin reviews it (FR-14)
- Account_ID# → uuid, refers to Account_ID in USER, required: the user who sent it, a registered account (FR-14). A suggestion is deleted with its sender's account (FR-34), so this is never empty
- Channel_ID# → int, refers to Channel_ID in CHANNEL, optional; required when approved or duplicate
- Action_ID# → bigint, refers to Action_ID in ADMIN_ACTION, optional: the action that decided it (none while pending)

The pasted link itself is not stored, because Channel_Key is worked out from it; see [Normalization](normalization.md#3nf-transitive-dependencies). Gurdwara_Location_Name and Gurdwara_Location_Address are only a hint for the admin and are never edited (FR-20).

### ADMIN_ACTION

ADMIN_ACTION (<ins>Action_ID</ins>, Action_Type, Performed_At, Details, Admin_ID#, Channel_ID#, Gurdwara_ID#)

- Action_ID → bigint, generated by the database
- Action_Type → varchar(30), one of `add_channel`, `edit_channel`, `remove_channel`, `restore_channel`, `add_gurdwara_record`, `edit_gurdwara_record`, `delete_gurdwara_record`, `approve_suggestion`, `reject_suggestion`
- Performed_At → timestamptz, default: when the row is saved
- Details → text, what changed and who did it, kept as one value; a channel is named by its display name, never by its YouTube data
- Admin_ID# → uuid, refers to Account_ID in ADMIN, optional: emptied when the owner removes that account's admin rights
- Channel_ID# → int, refers to Channel_ID in CHANNEL, optional
- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA, optional; emptied when the Gurdwara record is deleted

Rows are only ever added, never changed, except for the links emptied above. The suggestions an action decided point to it through SUGGESTION's Action_ID#.

### NOTIFICATION

NOTIFICATION (<ins>Notification_ID</ins>, Type, Topic, Sent_At, Result, Account_ID#, Video_ID#, Suggestion_ID#, Channel_ID#)

- Notification_ID → bigint, generated by the database
- Type → varchar(19), `go_live`, `suggestion_approved`, `channel_restored` or `new_suggestion`
- Topic → varchar(100), the FCM topic sent to, for `go_live` and `new_suggestion`; otherwise empty
- Sent_At → timestamptz, default: when the row is saved
- Result → varchar(6), `sent` or `failed`
- Account_ID# → uuid, refers to Account_ID in ACCOUNT (SENT_TO), for `channel_restored`; otherwise empty (a `suggestion_approved` row's account is the sender of its Suggestion_ID#); emptied if the account is deleted
- Video_ID# → char(11), refers to Video_ID in STREAM (ANNOUNCES), for `go_live`; emptied when the stream is deleted
- Suggestion_ID# → bigint, refers to Suggestion_ID in SUGGESTION (CONCERNS), for `new_suggestion` and `suggestion_approved`; emptied when the suggestion is deleted with its account
- Channel_ID# → int, refers to Channel_ID in CHANNEL (REFERS_TO), for `channel_restored`

## Tabular representation

The same 16 relations drawn as tables with sample rows, with an arrow from each foreign key to the key it refers to. The rows describe one small world: two accounts in Calgary and Edmonton, an admin, two Gurdwara records with four channels, and the streams, saves, suggestions and log rows between them.

![Logical diagram: the 16 tables with sample rows, and arrows from each foreign key to the key it refers to](../diagrams/logical-data-model.drawio.svg)

The editable source is [logical-data-model.drawio.svg](../diagrams/logical-data-model.drawio.svg); open it in draw.io to change it.

What the sample rows show:

- **USER:** u-01 used the phone's location (FR-2): its GPS point is rounded (NFR-31), it has no Place_ID#, and distances are measured from the point. Home says it is near the user, in Calgary, the place nearest the point. u-02 chose Edmonton by name (FR-3): it has no GPS point, and distances are measured from Edmonton's centre. u-03 has set no location yet.
- **ADMIN:** u-03 is a user with admin rights, so it also has an ADMIN row (overlapping).
- **PLACE_DETAILS:** Edmonton has no Punjabi row, so the app shows its English name.
- **GURDWARA:** each Gurdwara record is in a PLACE, which gives its town, region and country in both languages, so GURDWARA_DETAILS holds only the name and street address.
- **CHANNEL:** Gurdwara 1 has two channels. Channel 3 belongs to no Gurdwara, so it isn't in nearby lists but is in the full list and search (FR-5).
- **CHANNEL_DISPLAY_NAME:** every channel has an English name. Only channel 1 has a Punjabi one, so the others show their English names in both languages.
- **WEBSUB_SUBSCRIPTION:** channel 4 was removed and the hub has confirmed the unsubscribe, so it has no subscription.
- **SAVED_CHANNEL:** u-01 still has channel 4 saved: it shows as no longer tracked until an admin restores it (FR-37).
- **STREAM:** channel 4 has none, since a removed channel's streams are deleted. The derived states are live, upcoming, ended and stopped, in that order.
- **SUGGESTION:** suggestion 1 was approved by action 2; suggestion 2 asked for the same channel while suggestion 1 was pending, so approval 2 decided it too and marked it duplicate, linked to the channel; suggestion 3 is pending.
- **NOTIFICATION:** one go-live alert writes one row per language topic, each linked to its stream; the approved alert is linked to suggestion 1, whose sender u-01 is the account it went to, so it stores no Account_ID#; the new-suggestion alert goes to the `admins` topic and is linked to suggestion 3.

## Integrity rules

Domains above cover each attribute's own values. These rules involve more than one attribute or table:

| Rule | Tables | Source |
| --- | --- | --- |
| Every ACCOUNT has a USER row: a new sign-in, anonymous included, gets its ACCOUNT and USER rows, and the USER row is deleted only with its account. An account with admin rights also has an ADMIN row, which the owner adds (only to a registered account) | ACCOUNT, USER, ADMIN | Total specialization, FR-1 |
| An ADMIN row is only for a registered account, and an account with an ADMIN row can't be deleted in the app | ADMIN | [Conceptual ERD](conceptual-erd.md#decisions), FR-34 |
| Deleting an account deletes its ACCOUNT and USER rows, its Clients, saved channels and suggestions, and empties links to it (Account_ID#) or its suggestions (Suggestion_ID#) in NOTIFICATION. When an account is deleted, and the steps around it (its devices are unregistered first), are in FR-34, FR-10 and [Implementation notes](implementation-notes.md#deleting-an-account) | ACCOUNT, USER, CLIENT, SAVED_CHANNEL, SUGGESTION, NOTIFICATION | FR-34 |
| Removing an account's admin rights empties Admin_ID# in its admin actions | ADMIN, ADMIN_ACTION | [Conceptual ERD](conceptual-erd.md): ADMIN_ACTION |
| An admin action links only what its type changed: a channel action (add, edit, remove, restore) has its Channel_ID# and no Gurdwara_ID#; a Gurdwara record action (add, edit, delete) has no Channel_ID#, and an add or edit is saved with its Gurdwara_ID#, which is emptied once the record is deleted; a suggestion action (approve, reject) has neither, since the suggestions it decided point to it | ADMIN_ACTION | [Conceptual ERD](conceptual-erd.md): CHANGES, EDITS and DECIDES |
| A Client exists only while its device needs alerts and has permission, and Registered_At is updated whenever its Push_ID is sent. When a device registers and unregisters is in FR-10, how Clients are added and deleted in [Implementation notes](implementation-notes.md#alerts-and-push-ids), and the cleanup of stale ones in the [Tech stack](tech-stack.md#backend-supabase) | CLIENT | FR-10 |
| A Gurdwara record always has at least one channel, and when a record is deleted, links to it in ADMIN_ACTION are emptied. When the record is deleted, as its own admin action, is in FR-37 | GURDWARA, CHANNEL, ADMIN_ACTION | FR-37 |
| A channel is never deleted, only marked `removed` | CHANNEL | FR-37 |
| An active channel has all five YouTube attributes. A removed one has all of them, or none once YouTube has stopped returning it. When they are emptied is in [Live status checking](live-status-checking.md#refreshing-and-deleting-youtube-data) | CHANNEL | FR-37 |
| Only an active channel has streams: removing a channel deletes them, and a new one is refused | STREAM, CHANNEL | FR-37 |
| Every channel has a display name in English; one in Punjabi is optional | CHANNEL, CHANNEL_DISPLAY_NAME | FR-19 |
| A place that a Gurdwara record is in or a user chose is never deleted, so every Place_ID# keeps its PLACE. How the yearly rebuild keeps them is in [Tech stack: Place list](tech-stack.md#place-list) | PLACE, GURDWARA, USER | Tech stack |
| A WebSub subscription exists while its channel is active, and for a while after it is removed; when the row is deleted is in [Live status checking](live-status-checking.md#when-a-channel-is-removed). The database has no constraint for this, because `syncSubscriptions` has to wait for YouTube's hub to confirm each change. The daily cleanup doesn't wait: it deletes the row directly | WEBSUB_SUBSCRIPTION, CHANNEL | FR-21 |
| A bell exists only on a saved channel: Notify is a column of SAVED_CHANNEL, so unsaving removes the bell with the row. The rule as users see it is in FR-9 | SAVED_CHANNEL | FR-9 |
| Only an active channel can be saved; one already saved stays when its channel is removed | SAVED_CHANNEL, CHANNEL | FR-11 |
| A suggestion is sent by a registered account, never an anonymous one, and an account has at most one pending suggestion for a channel (the same Channel_Key) | SUGGESTION | FR-14 |
| NFR-27's limits on saved channels and suggestions are checked in the database, on SAVED_CHANNEL and SUGGESTION rows; the numbers, which suggestions count and the limit after an account merge are in NFR-27 | SAVED_CHANNEL, SUGGESTION | NFR-27 |
| An approved or duplicate suggestion has a Channel_ID#; an approved, rejected or duplicate one has an Action_ID#; a pending one has neither | SUGGESTION | [Conceptual ERD](conceptual-erd.md): SUGGESTION, DECIDES |
| State is derived, not stored: the rule is in the [Conceptual ERD](conceptual-erd.md#decisions) ("Is Stream State stored?") | STREAM | Conceptual ERD |
| Ended and stopped streams, and notifications, are deleted after a while, which empties the links to them in NOTIFICATION. How long is in [Live status checking](live-status-checking.md#go-live-alerts) (rule 6) and FR-32, and the cleanup job in the [Tech stack](tech-stack.md#backend-supabase) | STREAM, NOTIFICATION | FR-32 |
| Admin actions and notifications are only ever added, never edited, apart from emptied links | ADMIN_ACTION, NOTIFICATION | FR-29, FR-32 |
| A notification stores only what its Type records: a Topic, an Account_ID#, and one of Video_ID#, Suggestion_ID# and Channel_ID#, as listed in the [Conceptual ERD](conceptual-erd.md#what-each-notification-row-records). A go-live one is always saved with its Video_ID#; the account or suggestion of another may already be deleted when its send is logged, so that link can be empty from the start | NOTIFICATION | Conceptual ERD, FR-32 |
| GPS_Latitude and GPS_Longitude are set together, and a user has a GPS point or a Place_ID#, never both. How each replaces the other is in FR-2 and FR-3 | USER | FR-2, FR-3 |
| An account merge keeps one location as a whole, a GPS point or a chosen place, never a mix of the two accounts'. Which account's location wins is in FR-1 | USER | FR-1 |

## Physical model

How these tables are built in Postgres (names, types, views for the derived values, indexes, access rules and the daily cleanup) is in the [Physical data model](physical-data-model.md). Live updates on screen (NFR-25) need no table; they are in [Implementation notes: Live updates on screen](implementation-notes.md#live-updates-on-screen).
