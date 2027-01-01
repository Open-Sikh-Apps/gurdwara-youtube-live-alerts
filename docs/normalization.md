# Normalization

Dec 31, 2026

This page checks the [Logical data model](logical-data-model.md) against the first three normal forms, so that each fact is stored once and no insert, update or delete can leave copies that disagree. It first works through one example from an unnormalized table to 3NF, then checks every one of the 16 tables, then lists the cases that look like problems but aren't. It stops at 3NF; BCNF, 4NF and 5NF are not covered.

Every table is in 3NF. Five values would break 3NF if they were stored, so none is: a stream's State, whether a user's location came from GPS, the town named for a user's GPS point, the link a user pasted for a suggestion, and the account of a suggestion-approved notification ([below](#3nf-transitive-dependencies)).

## The normal forms

| Form | Focus | Rule |
| --- | --- | --- |
| 1NF | Atomicity | Every attribute holds one atomic value, there are no repeating groups or multivalued attributes, and every row is unique (has a primary key). |
| 2NF | Partial dependencies | In 1NF, and when the primary key is composite, no non-key attribute depends on only part of it. |
| 3NF | Transitive dependencies | In 2NF, and no non-key attribute depends on another non-key attribute. |

`A → B` means "A determines B": knowing A tells you exactly one B (a functional dependency).

## Worked example: the saved list

Imagine the data behind the Saved screen kept in one table, one row per account.

### Unnormalized

SAVED_LIST

| Account_ID | Language | Place_ID | Place_Name | Saved_Channels | Display_Names | Gurdwara | Bells |
| --- | --- | --- | --- | --- | --- | --- | --- |
| u-01 | pa | 5913490 | Calgary | 1, 2 | 1: GS North East / ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ; 2: North East Hall 2 | 1 Calgary, 1 Calgary | on, off |
| u-02 | en | 5946768 | Edmonton | 1 | 1: GS North East / ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | 1 Calgary | off |

Cells hold lists (Saved_Channels, Bells), lists of lists (Display_Names) and several facts at once (Gurdwara holds an ID and a town). Finding everyone with channel 1 saved means searching inside text, and the lists can fall out of step: nothing ties the second bell to the second channel.

### 1NF: one atomic value per cell

Each list item gets its own row and each mixed cell is split into its own columns. A row is now one account, one saved channel and one display-name language. YouTube_Title is added from the channel so the example shows every kind of dependency.

SAVED_LIST

| <ins>Account_ID</ins> | Language | Place_ID | Place_Name | <ins>Channel_ID</ins> | YouTube_Title | Gurdwara_ID | Gurdwara_Town | <ins>Name_Language</ins> | Display_Name | Notify |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| u-01 | pa | 5913490 | Calgary | 1 | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | en | GS North East | true |
| u-01 | pa | 5913490 | Calgary | 1 | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | pa | ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | true |
| u-01 | pa | 5913490 | Calgary | 2 | GS North East Hall 2 | 1 | Calgary | en | North East Hall 2 | false |
| u-02 | en | 5946768 | Edmonton | 1 | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | en | GS North East | false |
| u-02 | en | 5946768 | Edmonton | 1 | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | pa | ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | false |

The primary key is (Account_ID, Channel_ID, Name_Language). The table is in 1NF but full of repetition, and it has the three classic anomalies:

- **Update:** Channel 1's YouTube title is stored four times; a refresh that misses one row leaves two titles for one channel.
- **Insert:** a channel nobody has saved yet can't be stored, because Account_ID is part of the key.
- **Delete:** if u-02 unsaves channel 1 and u-01 does too, the channel and its display names disappear.

### 2NF: remove partial dependencies

The functional dependencies in the 1NF table are:

| Dependency | Depends on |
| --- | --- |
| Account_ID → Language, Place_ID, Place_Name | Part of the key |
| Channel_ID → YouTube_Title, Gurdwara_ID, Gurdwara_Town | Part of the key |
| Channel_ID, Name_Language → Display_Name | Part of the key |
| Account_ID, Channel_ID → Notify | Part of the key |

Nothing depends on the whole key, so every non-key attribute is a partial dependency. Each group moves to a table keyed by exactly what it depends on:

- ACCOUNT (<ins>Account_ID</ins>, Language, Place_ID, Place_Name)
- CHANNEL (<ins>Channel_ID</ins>, YouTube_Title, Gurdwara_ID, Gurdwara_Town)
- CHANNEL_DISPLAY_NAME (<ins>Channel_ID#</ins>, <ins>Language</ins>, Display_Name)
- SAVED_CHANNEL (<ins>Account_ID#</ins>, <ins>Channel_ID#</ins>, Notify)

The full row (u-01, 1, en) is still there: join the four tables on their keys. A channel can now exist with no saves, and each title is stored once.

### 3NF: remove transitive dependencies

Two dependencies are still left in the 2NF tables:

- Account_ID → Place_ID → Place_Name. The name belongs to the place, not the account: every account near Calgary repeats "Calgary", and renaming the place (or adding its Punjabi name) means changing every one of those accounts.
- Channel_ID → Gurdwara_ID → Gurdwara_Town. The town belongs to the Gurdwara: channels 1 and 2 both say Calgary, and fixing it means changing every channel of that Gurdwara. The same holds for the Gurdwara's name, address and location.

Each moves to a table keyed by its determinant:

- PLACE (<ins>Place_ID</ins>, …) with PLACE_DETAILS (<ins>Place_ID#</ins>, <ins>Language</ins>, Place_Name, …)
- GURDWARA (<ins>Gurdwara_ID</ins>, …) with GURDWARA_DETAILS (<ins>Gurdwara_ID#</ins>, <ins>Language</ins>, Gurdwara_Name, Street_Address)

Moving the town into GURDWARA would only repeat the problem one level down: a town's name belongs to the town, and every Gurdwara record in Calgary would repeat it. So GURDWARA keeps Place_ID#, the town it is in, and the town's name, region and country come from PLACE_DETAILS in either language. ACCOUNT and CHANNEL likewise keep only the foreign keys Place_ID# and Gurdwara_ID#. Finally, the specialization splits the account: Language stays on ACCOUNT, while Place_ID# and the GPS location go to USER. These are exactly the tables in the logical model.

## Checking every table

For each table: its primary key, the dependencies that hold, and the result. "Single key" means the primary key has one attribute, so a partial dependency is impossible and 2NF follows from 1NF.

| Table | Primary key | Dependencies | 1NF | 2NF | 3NF |
| --- | --- | --- | --- | --- | --- |
| ACCOUNT | Account_ID | Account_ID → Language | ✓ | ✓ single key | ✓ |
| USER | Account_ID | Account_ID → GPS_Latitude, GPS_Longitude, Search_Radius, Place_ID | ✓ | ✓ single key | ✓ only because Location_Source and the GPS point's town are not stored ([below](#3nf-transitive-dependencies)) |
| ADMIN | Account_ID | None (key only) | ✓ | ✓ | ✓ |
| CLIENT | Client_ID | Client_ID → Push_ID, Registered_At, Platform, Account_ID; Push_ID → Client_ID | ✓ | ✓ single key | ✓ Push_ID is unique |
| PLACE | Place_ID | Place_ID → Latitude, Longitude, Population | ✓ | ✓ single key | ✓ |
| PLACE_DETAILS | Place_ID, Language | Place_ID, Language → Place_Name, Region, Country | ✓ | ✓ each name is in one language for one place | ✓ (see [region names](#looks-like-a-problem-but-isnt)) |
| GURDWARA | Gurdwara_ID | Gurdwara_ID → Latitude, Longitude, Place_ID | ✓ | ✓ single key | ✓ (see [location and place](#looks-like-a-problem-but-isnt)) |
| GURDWARA_DETAILS | Gurdwara_ID, Language | Gurdwara_ID, Language → Gurdwara_Name, Street_Address | ✓ | ✓ | ✓ |
| CHANNEL | Channel_ID | Channel_ID → YouTube_Channel_ID, YouTube_Title, YouTube_Handle, Logo_URL, YouTube_Refreshed_At, Status, Gurdwara_ID; YouTube_Channel_ID → Channel_ID | ✓ | ✓ single key | ✓ YouTube_Channel_ID is unique (see [YouTube's own ID](#looks-like-a-problem-but-isnt)) |
| CHANNEL_DISPLAY_NAME | Channel_ID, Language | Channel_ID, Language → Name | ✓ | ✓ | ✓ |
| WEBSUB_SUBSCRIPTION | Channel_ID | Channel_ID → Lease_Expiry, Status | ✓ | ✓ single key | ✓ |
| SAVED_CHANNEL | Account_ID, Channel_ID | Account_ID, Channel_ID → Notify, Saved_At | ✓ one row per saved channel, not a list | ✓ a bell and a save time belong to one user and one channel together | ✓ |
| STREAM | Video_ID | Video_ID → Title, Stop_Reason, Notified_At, Scheduled_Start, Actual_Start, Actual_End, Priority, Next_Check_At, Last_Checked_At, Channel_ID | ✓ times split into atomic parts | ✓ single key | ✓ only because State is not stored ([below](#3nf-transitive-dependencies)) |
| SUGGESTION | Suggestion_ID | Suggestion_ID → Channel_Key, Gurdwara_Location_Name, Gurdwara_Location_Address, Note, Submitted_At, Review_Status, Account_ID, Channel_ID, Action_ID | ✓ Gurdwara_Location split into its parts | ✓ single key | ✓ only because the pasted link is not stored ([below](#3nf-transitive-dependencies)); see also [Review_Status](#looks-like-a-problem-but-isnt) |
| ADMIN_ACTION | Action_ID | Action_ID → Action_Type, Performed_At, Details, Admin_ID, Channel_ID, Gurdwara_ID | ✓ (see [Details](#looks-like-a-problem-but-isnt)) | ✓ single key | ✓ |
| NOTIFICATION | Notification_ID | Notification_ID → Type, Topic, Sent_At, Result, Account_ID, Video_ID, Suggestion_ID, Channel_ID | ✓ | ✓ single key | ✓ only because a suggestion-approved row doesn't store its account ([below](#3nf-transitive-dependencies)); see also [Topic](#looks-like-a-problem-but-isnt) |

A determinant that is unique (YouTube_Channel_ID or Push_ID) is not a transitive dependency: it identifies the same row as the primary key, so its dependents still depend on the key.

### 1NF: what had to be split

These came from the conceptual model and were made atomic during mapping:

| Attribute | Problem | Fix |
| --- | --- | --- |
| CHANNEL Display_Name | Multivalued (one name per language) | CHANNEL_DISPLAY_NAME, one row per language |
| GURDWARA and PLACE Localized_Details | Multivalued and composite | GURDWARA_DETAILS and PLACE_DETAILS, one row per language, one column per part |
| A user's saved channels | A list per user | SAVED_CHANNEL, one row per saved channel |
| CHANNEL Push_Topics | Multivalued | Not stored: derived from Channel_ID and the language |
| USER GPS_Location, STREAM Stream_Times and Check_Schedule, SUGGESTION Gurdwara_Location | Composite | One column per part |

### 2NF: tables with composite keys

Only four tables have composite primary keys, so only these could have partial dependencies:

- **SAVED_CHANNEL** (Account_ID, Channel_ID): Notify and Saved_At need both. Putting the channel's title or the user's language here would be a partial dependency; they live in CHANNEL and ACCOUNT instead.
- **CHANNEL_DISPLAY_NAME** (Channel_ID, Language): a name is for one channel in one language.
- **GURDWARA_DETAILS** (Gurdwara_ID, Language): every column is text in that language. Latitude, Longitude and Place_ID depend on Gurdwara_ID alone, which is why they sit in GURDWARA and not here; storing them per language would be a partial dependency.
- **PLACE_DETAILS** (Place_ID, Language): the same split, with Latitude, Longitude and Population in PLACE.

### 3NF: transitive dependencies

Five values on the conceptual ERD would break 3NF if they were stored, so none is:

**STREAM State.** State follows from other non-key attributes, by the rule in the [Conceptual ERD](conceptual-erd.md#decisions): Stop_Reason set means stopped, else Actual_End means ended, else Actual_Start means live, else upcoming. Stored, it would give Video_ID → (Stop_Reason, Actual_Start, Actual_End) → State, and a check that updates Actual_Start but not State would show a live stream as upcoming. The ERD already makes State derived; the logical model keeps it that way and computes it in a view. The every-minute check doesn't need it: it reads Next_Check_At and Priority, and a partial index on live streams covers Home's "live now" query.

**USER Location_Source.** The app must know whether the user's location came from GPS (Home says "Near you", distances from the user's position) or is a chosen town (Home names the town, distances from its centre). A stored flag would follow from other non-key attributes: GPS_Latitude set means GPS, Place_ID set means a chosen place, so Account_ID → GPS_Latitude → Location_Source. A sign-in merge or an app bug that updated one but not the other would leave a GPS user with no point, or a chosen town measured from an old position. So it is derived in a view, and the columns that are set say which case it is.

**The town named for a GPS point.** Home names the town nearest the user's GPS point. Storing it as Place_ID would give Account_ID → GPS point → Place_ID: the nearest town follows from the point, so moving the point without updating the town would leave a wrong name. So a GPS user has no Place_ID, and the view finds the nearest PLACE with PostGIS each time the name is shown. Place_ID is set only for a chosen town, where it is the location itself and depends on nothing but the key.

**SUGGESTION's pasted link and Channel_Key.** Channel_Key is worked out from the pasted link by a fixed rule (take the @handle and lowercase it, or take the YouTube channel ID from a `/channel/` link; see SUGGESTION in the [Conceptual ERD](conceptual-erd.md) and FR-14). Storing the link too would give Suggestion_ID → Link → Channel_Key and allow a row whose key doesn't match its link. So SUGGESTION stores only Channel_Key, which duplicate matching uses. Nothing the app needs is lost: links are only accepted in a form the key fully describes (FR-14), and the admin's "Look up on YouTube" link is rebuilt from the key (`youtube.com/@handle` or `youtube.com/channel/UC…`).

**The account of a suggestion-approved notification.** A suggestion-approved alert goes to the sender of the suggestion it concerns. Storing the account as well would give Notification_ID → Suggestion_ID → Account_ID, since the suggestion's sender follows from the suggestion, and allow a row whose account isn't the sender. So the row keeps only its Suggestion_ID (CONCERNS), and the account is reached through it; what each type of row records is in the [Conceptual ERD](conceptual-erd.md#what-each-notification-row-records).

## Looks like a problem but isn't

| Case | Why it is still 3NF |
| --- | --- |
| Region and Country names repeat across many PLACE_DETAILS rows | "Alberta" appears on every Alberta town. There is no stored region code, and a region name doesn't determine the country (Punjab is a region of both India and Pakistan), so no non-key attribute determines another and the table is in 3NF. The repetition is still there: a REGION table would remove it, but PLACE is read-only in the app and changed only by the yearly rebuild, which updates its rows together, so the update anomaly can't happen. Two more tables, joined for every place name, would cost more than the repetition. |
| GURDWARA's location and its Place_ID | A Gurdwara's pin is inside its town, so it looks like Latitude, Longitude → Place_ID. But the admin picks the place (the nearest one is only filled in as a suggestion, FR-35), so the place is a fact the admin states, not one worked out from the pin, and nothing else in GURDWARA follows from either. |
| CHANNEL's YouTube_Channel_ID and the other YouTube attributes | YouTube's own ID seems to determine the title, handle and logo, which would make them depend on a non-key attribute. But it is unique, so while it is set it identifies the same row as Channel_ID, and when it is empty the others are empty too. It isn't the primary key because it can be emptied ([Conceptual ERD](conceptual-erd.md#decisions)). |
| CHANNEL's YouTube_Handle | On YouTube a handle belongs to one channel, so it looks like it identifies the row. But ours is a copy refreshed once a day, and two channels can have the same one stored for a while ([Logical data model](logical-data-model.md)). So YouTube_Handle → Channel_ID doesn't hold, and nothing else depends on the handle. |
| NOTIFICATION Topic contains a channel ID | A go-live topic looks like `ch_1_pa`. The stream's channel can also be found through Video_ID#. But the topic doesn't determine the stream (a channel has many streams) and the stream doesn't determine the topic (one per language), so neither column depends on the other. The topic is the record of what was sent, and it stays readable after the stream is deleted and Video_ID# is emptied. A new-suggestion row's Topic is always `admins`, but that holds for one Type only, so Type → Topic doesn't hold. |
| SUGGESTION Review_Status and its Action_ID | The action that decided a suggestion doesn't determine its status: one approval marks the suggestions in its group approved and those found to be duplicates at approval duplicate (FR-38), so Action_ID → Review_Status doesn't hold. |
| SUGGESTION Channel_Key and Channel_ID | The key looks like it decides the channel. But a pending suggestion has no Channel_ID#, so two suggestions with the same key can differ there, and a handle can later move to another channel. So Channel_Key → Channel_ID doesn't hold: Channel_ID# records what the admin linked, not a lookup of the key. |
| STREAM Notified_At and NOTIFICATION Sent_At | Both hold a go-live alert's time, but in different tables, which 3NF doesn't cover. Notified_At is set before the send so each stream alerts at most once, and cleared if FCM clearly rejects it ([Live status checking](live-status-checking.md#go-live-alerts), rule 4); the NOTIFICATION rows log what was sent, one per language, and are deleted on their own schedule (FR-32). Neither can stand in for the other. |
| STREAM Priority, Next_Check_At and Last_Checked_At | Priority depends on the stream's state and on how far away the scheduled start is from the current time, which is not stored. It is the value the scheduler set at the last check, so no stored attributes determine it. Next_Check_At looks like Last_Checked_At plus the interval for its priority, but intervals stretch and tighten with the day's quota use ([Adapting to load](live-status-checking.md#adapting-to-load)), so neither follows from the other and both are kept. |
| ADMIN_ACTION Details | Details is a description of what changed, written once and read as a whole by a person; the app never searches inside it. It is one atomic value, like a Note. It names who did it, as Admin_ID# does, but no admin name is stored anywhere else, so nothing depends on it, and Details still shows who did it after Admin_ID# is emptied. |
| ACCOUNT Is_Anonymous, CHANNEL Is_Live and Next_Scheduled_Start | Derived attributes are not stored, so they can't create dependencies. |

## Result

The final model is the one in the [Logical data model](logical-data-model.md): 16 tables, all in 3NF. Every non-key attribute depends on the key, the whole key, and nothing but the key.
