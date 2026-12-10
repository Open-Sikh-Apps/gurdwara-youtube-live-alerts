# Normalization

Dec 10, 2026 · @Jasdeep Singh

This page checks the [Logical data model](logical-data-model.md) against the first three normal forms from ENSF 608 Lecture 8, so that each fact is stored once and no insert, update or delete can leave copies that disagree. It first works through one example from an unnormalized table to 3NF, the way the lecture does, then checks every one of the 17 tables, then lists the cases that look like problems but aren't. It stops at 3NF; BCNF, 4NF and 5NF are not covered.

All 17 tables are in 3NF. Three values would break 3NF if they were stored, so none is: a stream's State, whether a user's location came from GPS, and the link a user pasted for a suggestion ([below](#3nf-transitive-dependencies)). One looked-up value is kept on purpose: the town label of a user's GPS point ([below](#looks-like-a-problem-but-isnt)).

## The normal forms

From Lecture 8:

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
| u-01 | pa | 5913490 | Calgary | UC…A, UC…B | UC…A: GS North East / ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ; UC…B: North East Hall 2 | 1 Calgary, 1 Calgary | on, off |
| u-02 | en | 5946768 | Edmonton | UC…A | UC…A: GS North East / ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | 1 Calgary | off |

Cells hold lists (Saved_Channels, Bells), lists of lists (Display_Names) and several facts at once (Gurdwara holds an ID and a city). Finding everyone with UC…A saved means searching inside text, and the lists can fall out of step: nothing ties the second bell to the second channel.

### 1NF: one atomic value per cell

Each list item gets its own row and each mixed cell is split into its own columns. A row is now one account, one saved channel and one display-name language. YouTube_Title is added from the channel so the example shows every kind of dependency.

SAVED_LIST

| <ins>Account_ID</ins> | Language | Place_ID | Place_Name | <ins>Channel_ID</ins> | YouTube_Title | Gurdwara_ID | Gurdwara_City | <ins>Name_Language</ins> | Display_Name | Notify |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| u-01 | pa | 5913490 | Calgary | UC…A | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | en | GS North East | true |
| u-01 | pa | 5913490 | Calgary | UC…A | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | pa | ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | true |
| u-01 | pa | 5913490 | Calgary | UC…B | GS North East Hall 2 | 1 | Calgary | en | North East Hall 2 | false |
| u-02 | en | 5946768 | Edmonton | UC…A | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | en | GS North East | false |
| u-02 | en | 5946768 | Edmonton | UC…A | Gurdwara Sahib North East Calgary LIVE | 1 | Calgary | pa | ਗੁਰਦੁਆਰਾ ਨੌਰਥ ਈਸਟ | false |

The primary key is (Account_ID, Channel_ID, Name_Language). The table is in 1NF but full of repetition, and it has the three anomalies the lecture warns about:

- **Update:** UC…A's YouTube title is stored four times; a refresh that misses one row leaves two titles for one channel.
- **Insert:** a channel nobody has saved yet can't be stored, because Account_ID is part of the key.
- **Delete:** if u-02 unsaves UC…A and u-01 does too, the channel and its display names disappear.

### 2NF: remove partial dependencies

The functional dependencies in the 1NF table are:

| Dependency | Depends on |
| --- | --- |
| Account_ID → Language, Place_ID, Place_Name | Part of the key |
| Channel_ID → YouTube_Title, Gurdwara_ID, Gurdwara_City | Part of the key |
| Channel_ID, Name_Language → Display_Name | Part of the key |
| Account_ID, Channel_ID → Notify | Part of the key |

Nothing depends on the whole key, so every non-key attribute is a partial dependency. Each group moves to a table keyed by exactly what it depends on:

- ACCOUNT (<ins>Account_ID</ins>, Language, Place_ID, Place_Name)
- CHANNEL (<ins>Channel_ID</ins>, YouTube_Title, Gurdwara_ID, Gurdwara_City)
- CHANNEL_DISPLAY_NAME (<ins>Channel_ID#</ins>, <ins>Language</ins>, Display_Name)
- SAVED_CHANNEL (<ins>Account_ID#</ins>, <ins>Channel_ID#</ins>, Notify)

The full row (u-01, UC…A, en) is still there: join the four tables on their keys. A channel can now exist with no saves, and each title is stored once.

### 3NF: remove transitive dependencies

Two dependencies are still left in the 2NF tables:

- Account_ID → Place_ID → Place_Name. The name belongs to the place, not the account: every account near Calgary repeats "Calgary", and renaming the place (or adding its Punjabi name) means changing every one of those accounts.
- Channel_ID → Gurdwara_ID → Gurdwara_City. The city belongs to the Gurdwara: UC…A and UC…B both say Calgary, and fixing the address means changing every channel of that Gurdwara. The same holds for the Gurdwara's name, address and location.

Each moves to a table keyed by its determinant:

- PLACE (<ins>Place_ID</ins>, …) with PLACE_DETAILS (<ins>Place_ID#</ins>, <ins>Language</ins>, Place_Name, …)
- GURDWARA (<ins>Gurdwara_ID</ins>, …) with GURDWARA_DETAILS (<ins>Gurdwara_ID#</ins>, <ins>Language</ins>, …, City, …)

and ACCOUNT and CHANNEL keep only the foreign keys Place_ID# and Gurdwara_ID#. Finally, the specialization splits the account: Language stays on ACCOUNT, while Place_ID# and the GPS location go to USER. These are exactly the tables in the logical model. This 3NF step is also the reason GURDWARA is an entity on the conceptual ERD rather than location columns on CHANNEL.

## Checking every table

For each table: its primary key, the dependencies that hold, and the result. "Single key" means the primary key has one attribute, so a partial dependency is impossible and 2NF follows from 1NF.

| Table | Primary key | Dependencies | 1NF | 2NF | 3NF |
| --- | --- | --- | --- | --- | --- |
| ACCOUNT | Account_ID | Account_ID → Language | ✓ | ✓ single key | ✓ |
| USER | Account_ID | Account_ID → GPS_Latitude, GPS_Longitude, Search_Radius, Place_ID | ✓ | ✓ single key | ✓ only because Location_Source is not stored ([below](#3nf-transitive-dependencies)); see also [the GPS label](#looks-like-a-problem-but-isnt) |
| ADMIN | Account_ID | None (key only) | ✓ | ✓ | ✓ |
| CLIENT | Client_ID | Client_ID → Push_Token, Platform, Account_ID; Push_Token → Client_ID | ✓ | ✓ single key | ✓ Push_Token is a candidate key |
| PLACE | Place_ID | Place_ID → Latitude, Longitude, Population | ✓ | ✓ single key | ✓ |
| PLACE_DETAILS | Place_ID, Language | Place_ID, Language → Place_Name, Region, Country | ✓ | ✓ each name is in one language for one place | ✓ (see [region names](#looks-like-a-problem-but-isnt)) |
| GURDWARA | Gurdwara_ID | Gurdwara_ID → Latitude, Longitude | ✓ | ✓ single key | ✓ |
| GURDWARA_DETAILS | Gurdwara_ID, Language | Gurdwara_ID, Language → Gurdwara_Name, Street_Address, City, Region, Country | ✓ address split into atomic parts | ✓ | ✓ |
| CHANNEL | Channel_ID | Channel_ID → YouTube_Title, YouTube_Handle, Logo_URL, Status, Gurdwara_ID; YouTube_Handle → Channel_ID | ✓ | ✓ single key | ✓ YouTube_Handle is a candidate key |
| CHANNEL_DISPLAY_NAME | Channel_ID, Language | Channel_ID, Language → Name | ✓ | ✓ | ✓ |
| WEBSUB_SUBSCRIPTION | Channel_ID | Channel_ID → Lease_Expiry, Status | ✓ | ✓ single key | ✓ |
| SAVED_CHANNEL | Account_ID, Channel_ID | Account_ID, Channel_ID → Notify, Saved_At | ✓ one row per saved channel, not a list | ✓ a bell and a save time belong to one user and one channel together | ✓ |
| STREAM | Video_ID | Video_ID → Title, Stop_Reason, Notified_At, Scheduled_Start, Actual_Start, Actual_End, Priority, Next_Check_At, Channel_ID | ✓ times split into atomic parts | ✓ single key | ✓ only because State is not stored ([below](#3nf-transitive-dependencies)) |
| SUGGESTION | Suggestion_ID | Suggestion_ID → Channel_Key, Gurdwara_Location, Note, Submitted_At, Review_Status, Account_ID, Channel_ID | ✓ | ✓ single key | ✓ only because the pasted link is not stored ([below](#3nf-transitive-dependencies)) |
| ADMIN_ACTION | Action_ID | Action_ID → Action_Type, Performed_At, Details, Admin_ID, Channel_ID, Gurdwara_ID, Suggestion_ID; Suggestion_ID → Action_ID | ✓ (see [Details](#looks-like-a-problem-but-isnt)) | ✓ single key | ✓ Suggestion_ID is unique, so it is a candidate key |
| NOTIFICATION | Notification_ID | Notification_ID → Type, Topic, Sent_At, Result, Account_ID, Video_ID | ✓ Target split into Topic and Account_ID | ✓ single key | ✓ (see [Topic](#looks-like-a-problem-but-isnt)) |
| LIVE_STATUS | ID | ID → Version | ✓ | ✓ single key | ✓ |

A determinant that is a candidate key (Push_Token, YouTube_Handle, Suggestion_ID) is not a transitive dependency: it identifies the same row as the primary key, so its dependents still depend on the key.

### 1NF: what had to be split

These came from the conceptual model and were made atomic during mapping:

| Attribute | Problem | Fix |
| --- | --- | --- |
| CHANNEL Display_Name | Multivalued (one name per language) | CHANNEL_DISPLAY_NAME, one row per language |
| GURDWARA and PLACE Localized_Details | Multivalued and composite | GURDWARA_DETAILS and PLACE_DETAILS, one row per language, one column per part |
| A user's saved channels | A list per user | SAVED_CHANNEL, one row per saved channel |
| CHANNEL Push_Topics | Multivalued | Not stored: derived from Channel_ID and the language |
| USER GPS_Location, STREAM Stream_Times and Check_Schedule | Composite | One column per part |
| NOTIFICATION Target | One column holding either a topic or an account | Two columns, Topic and Account_ID# |

### 2NF: tables with composite keys

Only four tables have composite primary keys, so only these could have partial dependencies:

- **SAVED_CHANNEL** (Account_ID, Channel_ID): Notify and Saved_At need both. Putting the channel's title or the user's language here would be a partial dependency; they live in CHANNEL and ACCOUNT instead.
- **CHANNEL_DISPLAY_NAME** (Channel_ID, Language): a name is for one channel in one language.
- **GURDWARA_DETAILS** (Gurdwara_ID, Language): every column is text in that language. Latitude and Longitude depend on Gurdwara_ID alone, which is why they sit in GURDWARA and not here; storing them per language would be a partial dependency.
- **PLACE_DETAILS** (Place_ID, Language): the same split, with Latitude, Longitude and Population in PLACE.

### 3NF: transitive dependencies

Two attributes on the conceptual ERD would break 3NF if stored:

**STREAM State.** State follows from other non-key attributes: Stop_Reason set means stopped, else Actual_End means ended, else Actual_Start means live, else upcoming. Stored, it would give Video_ID → (Stop_Reason, Actual_Start, Actual_End) → State, and a check that updates Actual_Start but not State would show a live stream as upcoming. The ERD already makes State derived; the logical model keeps it that way and computes it in a view. The every-minute check doesn't need it: it reads Next_Check_At and Priority, and a partial index on live streams covers Home's "live now" query.

**USER Location_Source.** The app must know whether the user's location came from GPS (Home says "Near you", distances from the user's position) or is a chosen town (Home names the town, distances from its centre). A stored flag would follow from another non-key attribute: GPS_Latitude set means GPS, empty means a chosen place, so Account_ID → GPS_Latitude → Location_Source. A sign-in merge or an app bug that updated one but not the other would leave a GPS user with no point, or a chosen town measured from an old position. So it is derived in a view, and the GPS columns alone say which case it is.

**SUGGESTION's pasted link and Channel_Key.** Channel_Key is worked out from the pasted link by a fixed rule (take the @handle and lowercase it, or take the channel ID from a `/channel/` link). Storing the link too would give Suggestion_ID → Link → Channel_Key and allow a row whose key doesn't match its link. So SUGGESTION stores only Channel_Key, which duplicate matching uses. Nothing the app needs is lost: links are only accepted in a form the key fully describes (FR-14), and the admin's "Look up on YouTube" link is rebuilt from the key (`youtube.com/@handle` or `youtube.com/channel/UC…`).

## Looks like a problem but isn't

| Case | Why it is still 3NF |
| --- | --- |
| USER's GPS point and its Place_ID# label | With a GPS point, Place_ID# is the place nearest that point, so it looks like GPS point → Place_ID. But the nearest place depends on the place list as well as the point, so it is a looked-up value, not a dependency between USER's own attributes, and nothing else in USER follows from it. It is stored on purpose as the label, as the design asks: Home and alerts read the town without a PostGIS search each time, and the label stays the town the user was shown. The point and its label are always written together in one update, so they can't drift apart. A chosen place has no GPS point, so there Place_ID# is the only location fact and nothing depends on it. |
| Region and Country names repeat across many PLACE_DETAILS rows | "Alberta" appears on every Alberta town. There is no stored region code, and a region name doesn't determine the country (Punjab is a region of both India and Pakistan), so no non-key attribute determines another and the table is in 3NF. The repetition is still there: a REGION table would remove it, but PLACE is read-only reference data replaced as a whole when the list is rebuilt, so the update anomaly can't happen, and the lecture's advice is to keep tables few and avoid over-normalizing. |
| City, Region and Country in GURDWARA_DETAILS | Same reasoning: a city name doesn't determine its region (there is a Surrey in British Columbia and one in England), and there are only a few Gurdwaras, each typed in by the admin. |
| NOTIFICATION Topic contains a channel ID | A go-live topic looks like `ch_UC…A_pa`. The stream's channel can also be found through Video_ID#. But the topic doesn't determine the stream (a channel has many streams) and the stream doesn't determine the topic (one per language), so neither column depends on the other. The topic is the record of what was sent, and it stays readable after the stream is purged and Video_ID# is emptied. |
| STREAM Priority | Priority depends on the stream's state and on how far away the scheduled start is from the current time, which is not stored. It is the value the scheduler set at the last check, so no stored attributes determine it. |
| ADMIN_ACTION Details | Details is a description of what changed, written once and read as a whole by a person; the app never searches inside it. It is one atomic value, like a Note. |
| ACCOUNT Is_Anonymous, CHANNEL Is_Live and Next_Scheduled_Start | Derived attributes are not stored (Lecture 7), so they can't create dependencies. |

## Result

The final model is the one in the [Logical data model](logical-data-model.md): 17 tables, all in 3NF. Every non-key attribute depends on the key, the whole key, and nothing but the key.
