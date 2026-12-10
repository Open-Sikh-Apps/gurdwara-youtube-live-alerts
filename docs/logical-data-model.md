# Logical data model

Dec 10, 2026 · @Jasdeep Singh

The logical model turns the [Conceptual ERD](conceptual-erd.md) into relations (tables): every entity, relationship and special attribute becomes tables with attributes, keys, domains and integrity rules. It is mapped with the four steps from ENSF 608 Lecture 7 (strong entities, relationships, weak entities, special attributes) and written in both forms from Lecture 6: the **relational schema** (each relation in one line, then the domain of each attribute) and the **tabular representation** (each relation as a table with a few sample rows).

The result is 17 tables. [Normalization](normalization.md) checks every one of them up to Third Normal Form (3NF).

## Diagram

![Logical diagram: the relational schema and integrity rules in yellow panels on the left, and the 17 tables with arrows from each foreign key to the key it refers to](../diagrams/logical-data-model.drawio.svg)

The editable source is [logical-data-model.drawio.svg](../diagrams/logical-data-model.drawio.svg); open it in draw.io to change it. Its tables show the column names with two empty rows; the sample rows are below.

## Notation

As in the lectures:

- <ins>Underlined</ins> attributes form the primary key.
- A `#` after an attribute marks a foreign key: `Gurdwara_ID#` refers to the primary key of GURDWARA.
- Each domain line reads `Attribute → data type, meaning and rule`.
- Table names are in capitals and attribute names in Snake_Case, as on the conceptual ERD.
- Sample rows are made-up data. Long IDs are shortened so the tables fit: `UC…A` stands for a 24-character YouTube channel ID and `u-01` for an account UUID.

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

**Specialization (ACCOUNT into USER and ADMIN).** The lectures don't map specializations, so this uses the usual approach for a total, overlapping one: one table for the superclass and one per subclass, each subclass keyed by the superclass key. USER and ADMIN therefore have `Account_ID#` as both primary and foreign key. An account that is both has a row in each; every account must have a row in at least one (total). A single table with an "is admin" flag was not used, because the ERD makes the ADMIN row the only source of admin rights and the owner adds it by hand.

### Step 2: Relationships

| Relationship | Type | Mapped as |
| --- | --- | --- |
| ACCOUNT USES CLIENT | 1:N | `Account_ID#` in CLIENT |
| USER SAVES CHANNEL | M:N | New table SAVED_CHANNEL (`Account_ID#`, `Channel_ID#`), with the relationship's own attributes Notify and Saved_At |
| USER SENDS SUGGESTION | 1:N | `Account_ID#` in SUGGESTION |
| USER IS_NEAR PLACE | 1:N (0..1 place per user) | `Place_ID#` in USER, optional |
| SUGGESTION RESULTS_IN CHANNEL | 1:N (0..1 channel per suggestion) | `Channel_ID#` in SUGGESTION, optional |
| ADMIN PERFORMS ADMIN_ACTION | 1:N | `Admin_ID#` in ADMIN_ACTION |
| ADMIN_ACTION CHANGES CHANNEL | 1:N (0..1 channel per action) | `Channel_ID#` in ADMIN_ACTION, optional |
| ADMIN_ACTION EDITS GURDWARA | 1:N (0..1 Gurdwara per action) | `Gurdwara_ID#` in ADMIN_ACTION, optional |
| ADMIN_ACTION DECIDES SUGGESTION | 1:1 (0..1 on both sides) | `Suggestion_ID#` in ADMIN_ACTION, optional and unique |
| CHANNEL BROADCASTS STREAM | 1:N | `Channel_ID#` in STREAM |
| CHANNEL BELONGS_TO GURDWARA | 1:N (0..1 Gurdwara per channel) | `Gurdwara_ID#` in CHANNEL, optional |
| NOTIFICATION ANNOUNCES STREAM | 1:N (0..1 stream per notification) | `Video_ID#` in NOTIFICATION, optional |
| CHANNEL HAS WEBSUB_SUBSCRIPTION | Identifying | Step 3 |

For DECIDES, the key goes on ADMIN_ACTION rather than SUGGESTION so that a pending suggestion has no empty reviewer field and the audit log stays the only record of who decided what.

### Step 3: Weak entities

WEBSUB_SUBSCRIPTION becomes its own table and takes the key of its owner, CHANNEL. It has no partial key, because a channel has at most one subscription, so `Channel_ID#` alone is its primary key.

### Step 4: Special attributes

| Attribute | Kind | Mapped as |
| --- | --- | --- |
| USER Search_Location | Composite | Fields Search_Latitude and Search_Longitude in USER |
| STREAM Stream_Times | Composite | Fields Scheduled_Start, Actual_Start and Actual_End in STREAM |
| STREAM Check_Schedule | Composite | Fields Priority and Next_Check_At in STREAM |
| CHANNEL Display_Name {Language, Name} | Multivalued, composite | New table CHANNEL_DISPLAY_NAME, key (Channel_ID, Language) |
| GURDWARA Localized_Details {Language, Gurdwara_Name, Street_Address, City, Region, Country} | Multivalued, composite | New table GURDWARA_DETAILS, key (Gurdwara_ID, Language) |
| PLACE Localized_Details {Language, Place_Name, Region, Country} | Multivalued, composite | New table PLACE_DETAILS, key (Place_ID, Language) |
| ACCOUNT Is_Anonymous | Derived | Not stored: read from Supabase Auth |
| CHANNEL Is_Live, Next_Scheduled_Start | Derived | Not stored: computed from the channel's streams |
| CHANNEL Push_Topics | Multivalued, derived | Not stored: `ch_<Channel_ID>_<Language>` for each app language |
| STREAM State | Derived | Not stored: computed from Stop_Reason and the stream times (see [Normalization](normalization.md#3nf-transitive-dependencies)) |
| STREAM Cover_URL | Derived | Not stored: `i.ytimg.com/vi/<Video_ID>/hqdefault.jpg` |

### Added in the logical model

LIVE_STATUS is a one-row table that is not on the conceptual ERD. Its Version goes up by one whenever any channel's live status changes, and apps listen to that row with Supabase Realtime to know when to refresh their lists. It holds no business data.

## Relational schema

### ACCOUNT

ACCOUNT (<ins>Account_ID</ins>, Language)

- Account_ID → uuid, the Supabase Auth user ID, must be in Supabase Auth
- Language → char(2), the app language, `en` or `pa`

### USER

USER (<ins>Account_ID#</ins>, Search_Latitude, Search_Longitude, Search_Radius, Place_ID#)

- Account_ID# → uuid, refers to Account_ID in ACCOUNT
- Search_Latitude → decimal(9,6), between −90 and 90, optional
- Search_Longitude → decimal(9,6), between −180 and 180, optional; set and cleared together with Search_Latitude
- Search_Radius → smallint, kilometres, one of the app's preset distances (FR-4)
- Place_ID# → int, refers to Place_ID in PLACE, optional; set whenever a search location is set

### ADMIN

ADMIN (<ins>Account_ID#</ins>)

- Account_ID# → uuid, refers to Account_ID in ACCOUNT; the account must be registered (not anonymous)

### CLIENT

CLIENT (<ins>Client_ID</ins>, Push_Token, Platform, Account_ID#)

- Client_ID → uuid, the install ID made by the app on first launch
- Push_Token → varchar(4096), the FCM registration token, unique, optional (none until the user allows alerts)
- Platform → varchar(7), `ios`, `android` or `web`
- Account_ID# → uuid, refers to Account_ID in ACCOUNT

### PLACE

PLACE (<ins>Place_ID</ins>, Latitude, Longitude, Population)

- Place_ID → int, the GeoNames ID
- Latitude → decimal(9,6), between −90 and 90
- Longitude → decimal(9,6), between −180 and 180
- Population → int, must be ≥ 1,000

### PLACE_DETAILS

PLACE_DETAILS (<ins>Place_ID#</ins>, <ins>Language</ins>, Place_Name, Region, Country)

- Place_ID# → int, refers to Place_ID in PLACE
- Language → char(2), `en` or `pa`; every place has an `en` row
- Place_Name → varchar(200), the place's name in that language
- Region → varchar(200), the province or state name in that language, optional
- Country → varchar(100), the country name in that language

### GURDWARA

GURDWARA (<ins>Gurdwara_ID</ins>, Latitude, Longitude)

- Gurdwara_ID → int, generated by the database
- Latitude → decimal(9,6), between −90 and 90
- Longitude → decimal(9,6), between −180 and 180

### GURDWARA_DETAILS

GURDWARA_DETAILS (<ins>Gurdwara_ID#</ins>, <ins>Language</ins>, Gurdwara_Name, Street_Address, City, Region, Country)

- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA
- Language → char(2), `en` or `pa`; every Gurdwara has an `en` row
- Gurdwara_Name → varchar(150)
- Street_Address → varchar(200)
- City → varchar(100)
- Region → varchar(100), optional
- Country → varchar(100)

### CHANNEL

CHANNEL (<ins>Channel_ID</ins>, YouTube_Title, YouTube_Handle, Logo_URL, Status, Gurdwara_ID#)

- Channel_ID → char(24), the YouTube channel ID, starts with `UC`
- YouTube_Title → varchar(100), as YouTube gives it
- YouTube_Handle → varchar(31), the @handle in lowercase, unique, optional (a few channels have none)
- Logo_URL → varchar(500), a YouTube image address
- Status → varchar(7), `active` or `removed`
- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA, optional

### CHANNEL_DISPLAY_NAME

CHANNEL_DISPLAY_NAME (<ins>Channel_ID#</ins>, <ins>Language</ins>, Name)

- Channel_ID# → char(24), refers to Channel_ID in CHANNEL
- Language → char(2), `en` or `pa`
- Name → varchar(60), the short name the admin chose

### WEBSUB_SUBSCRIPTION

WEBSUB_SUBSCRIPTION (<ins>Channel_ID#</ins>, Lease_Expiry, Status)

- Channel_ID# → char(24), refers to Channel_ID in CHANNEL; the channel must be active
- Lease_Expiry → timestamptz, optional (empty while pending)
- Status → varchar(7), `pending`, `active` or `failed`

### SAVED_CHANNEL

SAVED_CHANNEL (<ins>Account_ID#</ins>, <ins>Channel_ID#</ins>, Notify, Saved_At)

- Account_ID# → uuid, refers to Account_ID in USER
- Channel_ID# → char(24), refers to Channel_ID in CHANNEL
- Notify → boolean, the bell; false unless the user turns it on
- Saved_At → timestamptz

At most 200 rows per account (NFR-27).

### STREAM

STREAM (<ins>Video_ID</ins>, Title, Stop_Reason, Notified_At, Scheduled_Start, Actual_Start, Actual_End, Priority, Next_Check_At, Channel_ID#)

- Video_ID → char(11), the YouTube video ID
- Title → varchar(100), as YouTube gives it
- Stop_Reason → varchar(15), `not_live`, `unavailable` or `never_started`, optional
- Notified_At → timestamptz, when the go-live alert was sent, optional (at most one alert per stream)
- Scheduled_Start → timestamptz, optional (unscheduled streams have none)
- Actual_Start → timestamptz, optional
- Actual_End → timestamptz, optional; only after Actual_Start
- Priority → smallint, 1 to 5 ([Live status checking](live-status-checking.md#check-intervals-by-state))
- Next_Check_At → timestamptz, optional (empty once the stream has ended or stopped)
- Channel_ID# → char(24), refers to Channel_ID in CHANNEL

### SUGGESTION

SUGGESTION (<ins>Suggestion_ID</ins>, Channel_Key, Gurdwara_Location, Note, Submitted_At, Review_Status, Account_ID#, Channel_ID#)

- Suggestion_ID → bigint, generated by the database
- Channel_Key → varchar(31), the tidied @handle in lowercase, or the channel ID for a `/channel/` link
- Gurdwara_Location → varchar(200), the proposed Gurdwara's name and place as the user typed it, optional
- Note → varchar(300), optional
- Submitted_At → timestamptz
- Review_Status → varchar(9), `pending`, `approved`, `rejected` or `duplicate`
- Account_ID# → uuid, refers to Account_ID in USER
- Channel_ID# → char(24), refers to Channel_ID in CHANNEL, optional; required when approved or duplicate

At most 5 rows per account per day (NFR-27). The pasted link itself is not stored, because Channel_Key is worked out from it; see [Normalization](normalization.md#3nf-transitive-dependencies).

### ADMIN_ACTION

ADMIN_ACTION (<ins>Action_ID</ins>, Action_Type, Performed_At, Details, Admin_ID#, Channel_ID#, Gurdwara_ID#, Suggestion_ID#)

- Action_ID → bigint, generated by the database
- Action_Type → varchar(20), one of `add_channel`, `edit_channel`, `remove_channel`, `restore_channel`, `add_gurdwara`, `edit_gurdwara`, `delete_gurdwara`, `approve_suggestion`, `reject_suggestion`
- Performed_At → timestamptz
- Details → text, a description of what changed, kept as one value
- Admin_ID# → uuid, refers to Account_ID in ADMIN
- Channel_ID# → char(24), refers to Channel_ID in CHANNEL, optional
- Gurdwara_ID# → int, refers to Gurdwara_ID in GURDWARA, optional; emptied when the Gurdwara is deleted
- Suggestion_ID# → bigint, refers to Suggestion_ID in SUGGESTION, optional and unique; emptied when the suggestion is deleted with its account

Rows are only ever added, never changed, except for the links emptied above.

### NOTIFICATION

NOTIFICATION (<ins>Notification_ID</ins>, Type, Topic, Sent_At, Result, Account_ID#, Video_ID#)

- Notification_ID → bigint, generated by the database
- Type → varchar(19), `go_live`, `suggestion_approved`, `channel_restored` or `new_suggestion`
- Topic → varchar(100), the FCM topic sent to, for `go_live` and `new_suggestion`; otherwise empty
- Sent_At → timestamptz
- Result → varchar(6), `sent` or `failed`
- Account_ID# → uuid, refers to Account_ID in ACCOUNT, for `suggestion_approved` and `channel_restored`; otherwise empty; emptied if the account is deleted
- Video_ID# → char(11), refers to Video_ID in STREAM, for `go_live`; emptied when the stream is purged

The ERD's single Target attribute held either a topic or an account. Here it is split into Topic and Account_ID#, so each column has one domain and the account link can be a real foreign key.

### LIVE_STATUS

LIVE_STATUS (<ins>ID</ins>, Version)

- ID → smallint, always 1 (one row only)
- Version → bigint, goes up by one on every live status change

## Tabular representation

The same 17 relations with sample rows. They describe one small world: two accounts in Calgary and Edmonton, an admin, two Gurdwaras with four channels, and the streams, saves, suggestions and log rows between them.

### ACCOUNT

| <ins>Account_ID</ins> | Language |
| --- | --- |
| u-01 | pa |
| u-02 | en |
| u-03 | en |

### USER

| <ins>Account_ID#</ins> | Search_Latitude | Search_Longitude | Search_Radius | Place_ID# |
| --- | --- | --- | --- | --- |
| u-01 | 51.080210 | −113.983400 | 25 | 5913490 |
| u-02 | 53.550140 | −113.468710 | 50 | 5946768 |
| u-03 | | | 25 | |

u-01 used the phone's location (FR-2), so the place is just the nearest town. u-02 picked Edmonton by name (FR-3), so the search location is Edmonton's own position.

### ADMIN

| <ins>Account_ID#</ins> |
| --- |
| u-03 |

u-03 is both a user and an admin (overlapping).

### CLIENT

| <ins>Client_ID</ins> | Push_Token | Platform | Account_ID# |
| --- | --- | --- | --- |
| c-01 | fGx…91 | ios | u-01 |
| c-02 | | android | u-01 |
| c-03 | eK2…7Q | android | u-03 |

### PLACE

| <ins>Place_ID</ins> | Latitude | Longitude | Population |
| --- | --- | --- | --- |
| 5913490 | 51.050110 | −114.085290 | 1019942 |
| 5946768 | 53.550140 | −113.468710 | 712391 |

### PLACE_DETAILS

| <ins>Place_ID#</ins> | <ins>Language</ins> | Place_Name | Region | Country |
| --- | --- | --- | --- | --- |
| 5913490 | en | Calgary | Alberta | Canada |
| 5913490 | pa | ਕੈਲਗਰੀ | ਅਲਬਰਟਾ | ਕੈਨੇਡਾ |
| 5946768 | en | Edmonton | Alberta | Canada |

Edmonton has no Punjabi row in this sample, so the app shows its English name.

### GURDWARA

| <ins>Gurdwara_ID</ins> | Latitude | Longitude |
| --- | --- | --- |
| 1 | 51.100500 | −113.960200 |
| 2 | 53.470300 | −113.410800 |

### GURDWARA_DETAILS

| <ins>Gurdwara_ID#</ins> | <ins>Language</ins> | Gurdwara_Name | Street_Address | City | Region | Country |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | en | Gurdwara Sahib North East | 100 Sample Way NE | Calgary | Alberta | Canada |
| 1 | pa | ਗੁਰਦੁਆਰਾ ਸਾਹਿਬ ਨੌਰਥ ਈਸਟ | 100 ਸੈਂਪਲ ਵੇ NE | ਕੈਲਗਰੀ | ਅਲਬਰਟਾ | ਕੈਨੇਡਾ |
| 2 | en | Gurdwara Sahib South Side | 200 Example Rd SW | Edmonton | Alberta | Canada |

### CHANNEL

| <ins>Channel_ID</ins> | YouTube_Title | YouTube_Handle | Logo_URL | Status | Gurdwara_ID# |
| --- | --- | --- | --- | --- | --- |
| UC…A | Gurdwara Sahib North East Calgary LIVE | @gsnortheast | yt3.ggpht.com/…A | active | 1 |
| UC…B | GS North East Hall 2 | @gsnortheasthall2 | yt3.ggpht.com/…B | active | 1 |
| UC…C | Daily Kirtan Live | @dailykirtanlive | yt3.ggpht.com/…C | active | |
| UC…D | Gurdwara South Side Edmonton | @gssouthside | yt3.ggpht.com/…D | removed | 2 |

Gurdwara 1 has two channels; UC…C belongs to no Gurdwara, so it is not in nearby lists but is in the full list and search (FR-5).

### CHANNEL_DISPLAY_NAME

| <ins>Channel_ID#</ins> | <ins>Language</ins> | Name |
| --- | --- | --- |
| UC…A | en | GS North East |
| UC…A | pa | ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ |
| UC…B | en | North East Hall 2 |

UC…C and UC…D have no display names, so the app shows their YouTube titles.

### WEBSUB_SUBSCRIPTION

| <ins>Channel_ID#</ins> | Lease_Expiry | Status |
| --- | --- | --- |
| UC…A | 2026-12-13 04:10 | active |
| UC…B | 2026-12-14 19:45 | active |
| UC…C | | pending |

UC…D was removed, so its subscription was deleted.

### SAVED_CHANNEL

| <ins>Account_ID#</ins> | <ins>Channel_ID#</ins> | Notify | Saved_At |
| --- | --- | --- | --- |
| u-01 | UC…A | true | 2026-12-01 18:02 |
| u-01 | UC…D | true | 2026-11-20 09:15 |
| u-02 | UC…C | false | 2026-12-05 21:40 |

u-01 still has UC…D saved: it shows greyed out with "No longer tracked" until the admin restores it.

### STREAM

| <ins>Video_ID</ins> | Title | Stop_Reason | Notified_At | Scheduled_Start | Actual_Start | Actual_End | Priority | Next_Check_At | Channel_ID# |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| a1B2c3D4e5F | Sukhmani Sahib Path | | 2026-12-10 06:00 | 2026-12-10 06:00 | 2026-12-10 05:59 | | 3 | 2026-12-10 06:20 | UC…A |
| g6H7i8J9k0L | Rehras Sahib | | | 2026-12-10 17:30 | | | 4 | 2026-12-10 06:25 | UC…A |
| m1N2o3P4q5R | Asa Di Vaar | | 2026-12-09 05:01 | | 2026-12-09 05:00 | 2026-12-09 08:10 | 3 | | UC…C |
| s6T7u8V9w0X | Evening Kirtan | never_started | | 2026-12-08 19:00 | | | 1 | | UC…B |

Derived states: the first is live, the second upcoming, the third ended and the fourth stopped.

### SUGGESTION

| <ins>Suggestion_ID</ins> | Channel_Key | Gurdwara_Location | Note | Submitted_At | Review_Status | Account_ID# | Channel_ID# |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | @gssouthside | Gurdwara South Side, Edmonton | Daily Nitnem live | 2026-11-18 10:30 | approved | u-01 | UC…D |
| 2 | @gsnortheast | | | 2026-12-04 16:12 | duplicate | u-02 | UC…A |
| 3 | @newgurdwarayyc | Gurdwara in Airdrie | | 2026-12-09 20:05 | pending | u-02 | |

### ADMIN_ACTION

| <ins>Action_ID</ins> | Action_Type | Performed_At | Details | Admin_ID# | Channel_ID# | Gurdwara_ID# | Suggestion_ID# |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | add_gurdwara | 2026-11-19 08:00 | Added Gurdwara Sahib South Side (en) | u-03 | | 2 | |
| 2 | approve_suggestion | 2026-11-19 08:02 | Approved @gssouthside, added channel, Gurdwara 2 | u-03 | UC…D | | 1 |
| 3 | remove_channel | 2026-12-08 12:30 | Removed: channel no longer streams | u-03 | UC…D | | |

### NOTIFICATION

| <ins>Notification_ID</ins> | Type | Topic | Sent_At | Result | Account_ID# | Video_ID# |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | suggestion_approved | | 2026-11-19 08:02 | sent | u-01 | |
| 2 | go_live | ch_UC…A_en | 2026-12-10 06:00 | sent | | a1B2c3D4e5F |
| 3 | go_live | ch_UC…A_pa | 2026-12-10 06:00 | sent | | a1B2c3D4e5F |
| 4 | new_suggestion | admins | 2026-12-09 20:05 | sent | | |

### LIVE_STATUS

| <ins>ID</ins> | Version |
| --- | --- |
| 1 | 4187 |

## Integrity rules

Domains above cover each attribute's own values. These rules involve more than one attribute or table:

| Rule | Tables | Source |
| --- | --- | --- |
| Every ACCOUNT has a USER row, an ADMIN row or both | ACCOUNT, USER, ADMIN | Total specialization |
| An ADMIN row is only for a registered account, and an account with an ADMIN row can't be deleted in the app | ADMIN | ERD: ADMIN |
| Deleting an account deletes its USER row, Clients, saved channels and suggestions | ACCOUNT and its children | FR-34 |
| A Gurdwara always has at least one channel: it is deleted when its last channel moves to another Gurdwara or to none | GURDWARA, CHANNEL | ERD: GURDWARA |
| A WebSub subscription exists only while its channel is active | WEBSUB_SUBSCRIPTION, CHANNEL | FR-21 |
| Turning a bell on also saves the channel; unsaving removes the row, bell included | SAVED_CHANNEL | FR-9 |
| At most 200 saved channels per account and 5 suggestions per account per day, checked in the database | SAVED_CHANNEL, SUGGESTION | NFR-27 |
| An approved or duplicate suggestion has a Channel_ID#; a pending or rejected one may not | SUGGESTION | ERD: SUGGESTION |
| Stop_Reason set means stopped; else Actual_End means ended; else Actual_Start means live; else upcoming | STREAM | ERD: Stream State |
| Ended and stopped streams are deleted about 30 days after they end; notifications about 90 days after they are sent | STREAM, NOTIFICATION | FR-32 |
| Admin actions and notifications are only ever added, never edited | ADMIN_ACTION, NOTIFICATION | FR-29, FR-32 |
| A notification has a Topic or an Account_ID#, never both | NOTIFICATION | FR-32 |

## Notes for the physical model

- `USER` is a reserved word in PostgreSQL, so the physical table needs another name (for example `app_user`) or quoting.
- Derived values (Is_Live, State, Next_Scheduled_Start) become SQL views or query expressions, backed by indexes on STREAM such as a partial index for live streams and one on Next_Check_At for the every-minute check.
- The `pg_trgm` and PostGIS indexes for place and channel search are in [Tech stack: Place list](tech-stack.md#place-list).
