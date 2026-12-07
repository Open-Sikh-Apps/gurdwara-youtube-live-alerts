# Wireframes

Screen designs for the apps (phone and tablet) and the website, in English and Punjabi. Most are low fidelity; the "Home · high fidelity" section is a first draft of the final look.

> **Punjabi wording is a draft.** Many of the words on the Punjabi screens are still to be reviewed and will change; the layouts and the English screens are the reference until then.

- **All screens in one PDF:** [wireframes.pdf](../wireframes/wireframes.pdf), one screen per page, with each section's notes on the page before it.
- **Live design canvas** (zoom, comment, always the latest): [Gurdwara Live Alerts – wireframes](https://claude.ai/artifact/SdHcbwAWUsSitDkjbDxesX), view only.
- **Images:** [`wireframes/png/`](../wireframes/png/), one folder per section, shown below.

The images and PDF are a snapshot exported from the canvas; they are updated in the same pull request as any requirement change they reflect.

How to read them:

- A dashed red line marks where the screen ends before scrolling (phone 390 × 844, tablet 1180 × 820, desktop 1440 × 900).
- Channel names, addresses and stream titles are examples; `[Street address]` and similar mark details that will come from real data. Grey circles stand for channel logos and crossed boxes for stream covers.
- Files ending in `-pa` are the Punjabi versions.

## Home · phone

**First launch (FR-2, FR-3, FR-28)**

- No sign-up: device is registered anonymously (FR-1).
- One big 'Find Gurdwaras near me' button asks for location.
- Denied or elsewhere? "Type a place instead" opens the Change place screen (FR-3). Home itself has one text box only: Find by name.
- Below: every channel, live first, then grouped by country · city, sorted by name; 'Not tied to one place' last. ~20–30 per load + big 'Show more' (no endless scroll).
- Language button is always on the top bar (FR-16, NFR-3).

**Nearby (FR-4, FR-5, FR-6, FR-8)**

- 'Showing channels near &lt;place&gt;' + 'Show all channels' in the same spot.
- Radius = 3 big preset buttons (miles in US/UK).
- Order: live nearest-first, then not-live nearest-first.
- Live row: big '● Watch live' button with a red dot (opens YouTube); no separate LIVE badge. 2+ streams → button opens a short list, one big button per stream with title + cover.
- Not-live rows are softer; next scheduled time under the name.
- Bell always has a text label. Tap elsewhere on a row → channel screen (FR-7).
- Channels with no Gurdwara never appear here.

**All channels (FR-5, FR-28)**

- Reached from 'Show all channels' when a location is set; the toggle now reads 'Show near &lt;place&gt;'.
- Same list as first launch: live first, then country · city groups, 'Not tied to one place' last.
- 'Showing 30 of 52' + big 'Show more'.
- Search box (FR-13) matches English or Punjabi names; typing replaces the list with results.

Open question: show distance on rows here too, since a location is known?

**Punjabi notes (FR-16, ERD)**

- Noto Sans Gurmukhi; Gurmukhi needs more line height (1.5+) for vowel signs.
- Place name shown in Punjabi (ਕੈਲਗਰੀ, ਅਲਬਰਟਾ, ਕੈਨੇਡਾ): LocationIQ returns it with accept-language=pa,en when the map data has a Punjabi name, English otherwise.
- expo-location has no language option (uses the phone's language), and its place search returns coordinates only, so the FR-3 pick list needs another source. Decision pending.
- Display Name falls back Punjabi → English → YouTube title: 'Sikh Society Centre' shows in English because no Punjabi name was entered.

<table>
<tr><td valign="top"><a href="../wireframes/png/home-phone/Main.png"><img src="../wireframes/png/home-phone/Main.png" width="200" alt="1 · First launch, no location (EN)"></a><br><sub>1 · First launch, no location (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-phone/Nearby.png"><img src="../wireframes/png/home-phone/Nearby.png" width="200" alt="2 · Nearby (EN)"></a><br><sub>2 · Nearby (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-phone/All-channels.png"><img src="../wireframes/png/home-phone/All-channels.png" width="200" alt="3 · All channels, location set (EN)"></a><br><sub>3 · All channels, location set (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-phone/Main-pa.png"><img src="../wireframes/png/home-phone/Main-pa.png" width="200" alt="1 · ਪਹਿਲੀ ਵਾਰ (PA)"></a><br><sub>1 · ਪਹਿਲੀ ਵਾਰ (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/home-phone/Nearby-pa.png"><img src="../wireframes/png/home-phone/Nearby-pa.png" width="200" alt="2 · ਨੇੜੇ (PA)"></a><br><sub>2 · ਨੇੜੇ (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-phone/All-channels-pa.png"><img src="../wireframes/png/home-phone/All-channels-pa.png" width="200" alt="3 · ਸਾਰੇ ਚੈਨਲ (PA)"></a><br><sub>3 · ਸਾਰੇ ਚੈਨਲ (PA)</sub></td></tr>
</table>

## Home · tablet

**One column on tablets**

- Every channel is one row, read left to right: logo · name and details · Watch live · bell.
- Watch live and the bell sit in fixed columns at the right, so the eye and finger find them in the same place on every row.
- Landscape: nav rail · controls column (stays put) · list.
- Portrait: nav rail · controls on top of the list, as on the phone.
- The list is about 700 px wide in both orientations, so rotating the tablet doesn't change the rows.
- Order is the same everywhere: live first, then by distance or by place.

<table>
<tr><td valign="top"><a href="../wireframes/png/home-tablet/One-land-Main.png"><img src="../wireframes/png/home-tablet/One-land-Main.png" width="200" alt="1 · First launch – landscape (EN)"></a><br><sub>1 · First launch – landscape (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-land-Nearby.png"><img src="../wireframes/png/home-tablet/One-land-Nearby.png" width="200" alt="2 · Nearby – landscape (EN)"></a><br><sub>2 · Nearby – landscape (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-land-All-channels.png"><img src="../wireframes/png/home-tablet/One-land-All-channels.png" width="200" alt="3 · All channels – landscape (EN)"></a><br><sub>3 · All channels – landscape (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-port-Main.png"><img src="../wireframes/png/home-tablet/One-port-Main.png" width="200" alt="1 · First launch – portrait (EN)"></a><br><sub>1 · First launch – portrait (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/home-tablet/One-port-Nearby.png"><img src="../wireframes/png/home-tablet/One-port-Nearby.png" width="200" alt="2 · Nearby – portrait (EN)"></a><br><sub>2 · Nearby – portrait (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-port-All-channels.png"><img src="../wireframes/png/home-tablet/One-port-All-channels.png" width="200" alt="3 · All channels – portrait (EN)"></a><br><sub>3 · All channels – portrait (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-land-Main-pa.png"><img src="../wireframes/png/home-tablet/One-land-Main-pa.png" width="200" alt="1 · ਪਹਿਲੀ ਵਾਰ – landscape (PA)"></a><br><sub>1 · ਪਹਿਲੀ ਵਾਰ – landscape (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-land-Nearby-pa.png"><img src="../wireframes/png/home-tablet/One-land-Nearby-pa.png" width="200" alt="2 · ਨੇੜੇ – landscape (PA)"></a><br><sub>2 · ਨੇੜੇ – landscape (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/home-tablet/One-land-All-channels-pa.png"><img src="../wireframes/png/home-tablet/One-land-All-channels-pa.png" width="200" alt="3 · ਸਾਰੇ ਚੈਨਲ – landscape (PA)"></a><br><sub>3 · ਸਾਰੇ ਚੈਨਲ – landscape (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-port-Main-pa.png"><img src="../wireframes/png/home-tablet/One-port-Main-pa.png" width="200" alt="1 · ਪਹਿਲੀ ਵਾਰ – portrait (PA)"></a><br><sub>1 · ਪਹਿਲੀ ਵਾਰ – portrait (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-port-Nearby-pa.png"><img src="../wireframes/png/home-tablet/One-port-Nearby-pa.png" width="200" alt="2 · ਨੇੜੇ – portrait (PA)"></a><br><sub>2 · ਨੇੜੇ – portrait (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-tablet/One-port-All-channels-pa.png"><img src="../wireframes/png/home-tablet/One-port-All-channels-pa.png" width="200" alt="3 · ਸਾਰੇ ਚੈਨਲ – portrait (PA)"></a><br><sub>3 · ਸਾਰੇ ਚੈਨਲ – portrait (PA)</sub></td></tr>
</table>

## Channel, place search, first bell

**Channel screen (FR-6, FR-7, FR-8, FR-9, FR-30)**

- Opened by tapping a row anywhere except its buttons. Everything is a large labelled button: no menus or long presses.
- Live with 2+ streams: one card per stream with its cover, title and Watch live. Covers load from YouTube's image server (NFR-29); stream titles show as YouTube gives them, not translated.
- Bell and Save side by side. Turning the bell on also saves; unsaving turns the bell off (FR-9).
- Next stream time (FR-8), then the Gurdwara's name and address in the user's language, Directions (map apps list, FR-30) and Open on YouTube.
- A channel with no Gurdwara has no Gurdwara section and no Directions.

**Change place (FR-2, FR-3)**

- Opened from "Change place" on Home.
- "Use my location" first; typing runs only on the Search tap.
- Matches are big buttons: place on line 1, province or country on line 2. Tapping one saves it and goes back to Home (nearby).
- Punjabi: names come in Punjabi where the map data has them (ਬਰੈਂਪਟਨ), otherwise in English (the two England rows).
- "Search by LocationIQ.com" link is required wherever LocationIQ results show.
- Distance buttons stay on Home only.

FIRST BELL (FR-10, ERD notes)

1. We ask first, in plain words. Agreed Dec 7 (FR-10, PR #7): iOS shows its own prompt only once, so "Not now" here keeps that chance for later.
2. The phone's prompt: its wording and language belong to the phone.
3. Allowed: the bell reads "Alerts on" and a short confirmation shows.
4. Blocked: whenever a bell is on but the phone blocks notifications, Home shows a banner with "Open phone settings" (checked each time the app opens).

"Not now" or "Don't Allow" leaves that bell off.

<table>
<tr><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Channel-live.png"><img src="../wireframes/png/channel-place-search-first-bell/Channel-live.png" width="200" alt="Channel – live, 2 streams (EN)"></a><br><sub>Channel – live, 2 streams (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Channel-not-live.png"><img src="../wireframes/png/channel-place-search-first-bell/Channel-not-live.png" width="200" alt="Channel – not live (EN)"></a><br><sub>Channel – not live (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Place-search.png"><img src="../wireframes/png/channel-place-search-first-bell/Place-search.png" width="200" alt="Change place (EN)"></a><br><sub>Change place (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-1-ask.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-1-ask.png" width="200" alt="First bell 1 – we ask (EN)"></a><br><sub>First bell 1 – we ask (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-2-phone-prompt.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-2-phone-prompt.png" width="200" alt="First bell 2 – phone asks (EN)"></a><br><sub>First bell 2 – phone asks (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-3-allowed.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-3-allowed.png" width="200" alt="First bell 3 – allowed (EN)"></a><br><sub>First bell 3 – allowed (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-4-blocked.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-4-blocked.png" width="200" alt="First bell 4 – blocked (EN)"></a><br><sub>First bell 4 – blocked (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Channel-live-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Channel-live-pa.png" width="200" alt="Channel – live, 2 streams (PA)"></a><br><sub>Channel – live, 2 streams (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Channel-not-live-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Channel-not-live-pa.png" width="200" alt="Channel – not live (PA)"></a><br><sub>Channel – not live (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Place-search-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Place-search-pa.png" width="200" alt="Change place (PA)"></a><br><sub>Change place (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-1-ask-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-1-ask-pa.png" width="200" alt="First bell 1 – we ask (PA)"></a><br><sub>First bell 1 – we ask (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-2-phone-prompt-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-2-phone-prompt-pa.png" width="200" alt="First bell 2 – phone asks (PA)"></a><br><sub>First bell 2 – phone asks (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-3-allowed-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-3-allowed-pa.png" width="200" alt="First bell 3 – allowed (PA)"></a><br><sub>First bell 3 – allowed (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Bell-4-blocked-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Bell-4-blocked-pa.png" width="200" alt="First bell 4 – blocked (PA)"></a><br><sub>First bell 4 – blocked (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Channel-live.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Channel-live.png" width="200" alt="Channel – live, 2 streams – tablet (EN)"></a><br><sub>Channel – live, 2 streams – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Place-search.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Place-search.png" width="200" alt="Change place – tablet (EN)"></a><br><sub>Change place – tablet (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Bell-1-ask.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Bell-1-ask.png" width="200" alt="First bell 1 – we ask – tablet (EN)"></a><br><sub>First bell 1 – we ask – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Channel-live-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Channel-live-pa.png" width="200" alt="Channel – live, 2 streams – tablet (PA)"></a><br><sub>Channel – live, 2 streams – tablet (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Place-search-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Place-search-pa.png" width="200" alt="Change place – tablet (PA)"></a><br><sub>Change place – tablet (PA)</sub></td><td valign="top"><a href="../wireframes/png/channel-place-search-first-bell/Tablet-Bell-1-ask-pa.png"><img src="../wireframes/png/channel-place-search-first-bell/Tablet-Bell-1-ask-pa.png" width="200" alt="First bell 1 – we ask – tablet (PA)"></a><br><sub>First bell 1 – we ask – tablet (PA)</sub></td></tr>
</table>

## Saved, suggest, settings

**Saved (FR-9, FR-11)**

- Filter buttons: All (selected by default) and Notify on, each with a count.
- Same rows as Home. Order (FR-11, PR #7): live first, then the rest, each by name; removed channels last.
- A channel the admin removed stays, greyed, with "No longer tracked" and a Remove button (unsaves it).
- Tablet: the list fills the width, like Home.

**Suggest (FR-14, FR-15, NFR-27, NFR-29)**

1. Start: three numbered steps with pictures (placeholders for real screenshots) and a big Paste button. YouTube's button words ("Share", "Copy link") follow YouTube's own language, so they stay as YouTube shows them.
2. Video link: refused with what to tap instead. Old /c/ and /user/ links get the same kind of message, and so does the daily limit ("you can send more tomorrow").
3. Found: the @handle is shown before sending; Gurdwara name and city are asked for but can stay empty. No YouTube call.
4. Sent: pending; an alert comes when it's added.
5. Already in the app: shown straight away with Save and the bell.

**Settings (FR-1, FR-16, FR-33, FR-34)**

- Language: two big buttons, each written in its own script.
- Alerts: whether this phone allows them, and Alert tone (apps only; Android opens its own settings for the "Live alerts" channel, iPhone shows a short list).
- Account: anonymous users see sign-in options (Apple only on iPhone and iPad). A registered user sees their sign-in and "Sign out" instead (not drawn).
- Delete my account: red outline, one clear confirmation that says it can't be undone.

<table>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Saved.png"><img src="../wireframes/png/saved-suggest-settings/Saved.png" width="200" alt="Saved (EN)"></a><br><sub>Saved (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-1-start.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-1-start.png" width="200" alt="Suggest – start (EN)"></a><br><sub>Suggest – start (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-2-video-link.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-2-video-link.png" width="200" alt="Suggest – video link refused (EN)"></a><br><sub>Suggest – video link refused (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-3-found.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-3-found.png" width="200" alt="Suggest – channel found (EN)"></a><br><sub>Suggest – channel found (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-4-sent.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-4-sent.png" width="200" alt="Suggest – sent (EN)"></a><br><sub>Suggest – sent (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-5-already.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-5-already.png" width="200" alt="Suggest – already in app (EN)"></a><br><sub>Suggest – already in app (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Settings.png"><img src="../wireframes/png/saved-suggest-settings/Settings.png" width="200" alt="Settings (EN)"></a><br><sub>Settings (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Settings-delete.png"><img src="../wireframes/png/saved-suggest-settings/Settings-delete.png" width="200" alt="Settings – delete account (EN)"></a><br><sub>Settings – delete account (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Saved-pa.png"><img src="../wireframes/png/saved-suggest-settings/Saved-pa.png" width="200" alt="Saved (PA)"></a><br><sub>Saved (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-1-start-pa.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-1-start-pa.png" width="200" alt="Suggest – start (PA)"></a><br><sub>Suggest – start (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-2-video-link-pa.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-2-video-link-pa.png" width="200" alt="Suggest – video link refused (PA)"></a><br><sub>Suggest – video link refused (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-3-found-pa.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-3-found-pa.png" width="200" alt="Suggest – channel found (PA)"></a><br><sub>Suggest – channel found (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-4-sent-pa.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-4-sent-pa.png" width="200" alt="Suggest – sent (PA)"></a><br><sub>Suggest – sent (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Suggest-5-already-pa.png"><img src="../wireframes/png/saved-suggest-settings/Suggest-5-already-pa.png" width="200" alt="Suggest – already in app (PA)"></a><br><sub>Suggest – already in app (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Settings-pa.png"><img src="../wireframes/png/saved-suggest-settings/Settings-pa.png" width="200" alt="Settings (PA)"></a><br><sub>Settings (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Settings-delete-pa.png"><img src="../wireframes/png/saved-suggest-settings/Settings-delete-pa.png" width="200" alt="Settings – delete account (PA)"></a><br><sub>Settings – delete account (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Saved.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Saved.png" width="200" alt="Saved – tablet (EN)"></a><br><sub>Saved – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Suggest-1-start.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Suggest-1-start.png" width="200" alt="Suggest – start – tablet (EN)"></a><br><sub>Suggest – start – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Settings.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Settings.png" width="200" alt="Settings – tablet (EN)"></a><br><sub>Settings – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Saved-pa.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Saved-pa.png" width="200" alt="Saved – tablet (PA)"></a><br><sub>Saved – tablet (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Suggest-1-start-pa.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Suggest-1-start-pa.png" width="200" alt="Suggest – start – tablet (PA)"></a><br><sub>Suggest – start – tablet (PA)</sub></td><td valign="top"><a href="../wireframes/png/saved-suggest-settings/Tablet-Settings-pa.png"><img src="../wireframes/png/saved-suggest-settings/Tablet-Settings-pa.png" width="200" alt="Settings – tablet (PA)"></a><br><sub>Settings – tablet (PA)</sub></td></tr>
</table>

## Home · high fidelity

LOOK (first draft, real screen sizes: phone 390 × 844, tablet 1180 × 820)

- Colours: deep navy for actions and text accents, kesri (saffron) for the selected tab, the bell when on and the place pin. Warm off-white background. Red only for the live dot.
- Contrast (WCAG AA needs 4.5:1): white on navy 13.6:1; bell-on text 6.4:1; grey text on the not-live cards 7.9:1.
- Type: Noto Sans and Noto Sans Gurmukhi; channel names 20 px, body 16–19 px.
- Not-live channels sit on beige cards with no border, so live ones stand out (FR-6).
- Logos are initials placeholders; the real app shows each channel's YouTube logo.
- The bottom bar stays fixed; the list scrolls under it.

<table>
<tr><td valign="top"><a href="../wireframes/png/home-high-fidelity/Hifi-Home.png"><img src="../wireframes/png/home-high-fidelity/Hifi-Home.png" width="200" alt="Home – nearby, phone (EN)"></a><br><sub>Home – nearby, phone (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-high-fidelity/Hifi-Home-pa.png"><img src="../wireframes/png/home-high-fidelity/Hifi-Home-pa.png" width="200" alt="Home – nearby, phone (PA)"></a><br><sub>Home – nearby, phone (PA)</sub></td><td valign="top"><a href="../wireframes/png/home-high-fidelity/Hifi-Tablet-Home.png"><img src="../wireframes/png/home-high-fidelity/Hifi-Tablet-Home.png" width="200" alt="Home – nearby, tablet (EN)"></a><br><sub>Home – nearby, tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/home-high-fidelity/Hifi-Tablet-Home-pa.png"><img src="../wireframes/png/home-high-fidelity/Hifi-Tablet-Home-pa.png" width="200" alt="Home – nearby, tablet (PA)"></a><br><sub>Home – nearby, tablet (PA)</sub></td></tr>
</table>

## Sign-in and admin

**Sign in (FR-1, FR-34, NFR-28)**

- Optional, from Settings. Phone number shown here; Google and Apple hand over to their own screens.
- The person check (Cloudflare Turnstile) usually passes without a puzzle; the line shows it's happening.
- Big digit boxes; the code from the text message can also fill in by itself.
- Everything set up before signing in carries over.
- Signed in: the number (partly hidden), "Sign out", and Delete my account.

**Admin (FR-19, FR-20, FR-29, FR-31)**

- Shown only to accounts with admin rights: an "Admin tools" button in Settings. An admin account can't be deleted in the app.
- Suggestions: grouped by handle with how many people asked; one decision covers the group. The new-suggestion alert opens Review.
- Review → "Look up on YouTube" is only a checkpoint (the first and only YouTube lookup). It opens Approve suggestion with names and the Gurdwara filled in from what people sent, for the admin to check and correct. The channel link is locked there. Nothing is approved until "Approve and add channel"; Cancel keeps it pending.
- Add channel: link or ID, YouTube title / handle / logo, optional display names in English and Punjabi, and the Gurdwara: existing, new, or none.
- New Gurdwara: English required, Punjabi optional; exact location by map pin or from the address.
- Activity log: filters; entries are only ever added.
- Not drawn: channel and Gurdwara lists with edit and remove. Admin screens are in Punjabi too (same layout).

<table>
<tr><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Signin-1-phone.png"><img src="../wireframes/png/sign-in-and-admin/Signin-1-phone.png" width="200" alt="Sign in – phone number (EN)"></a><br><sub>Sign in – phone number (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Signin-2-code.png"><img src="../wireframes/png/sign-in-and-admin/Signin-2-code.png" width="200" alt="Sign in – code (EN)"></a><br><sub>Sign in – code (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Settings-signed-in.png"><img src="../wireframes/png/sign-in-and-admin/Settings-signed-in.png" width="200" alt="Settings – signed in (EN)"></a><br><sub>Settings – signed in (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Signin-1-phone-pa.png"><img src="../wireframes/png/sign-in-and-admin/Signin-1-phone-pa.png" width="200" alt="Sign in – phone number (PA)"></a><br><sub>Sign in – phone number (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Signin-2-code-pa.png"><img src="../wireframes/png/sign-in-and-admin/Signin-2-code-pa.png" width="200" alt="Sign in – code (PA)"></a><br><sub>Sign in – code (PA)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Settings-signed-in-pa.png"><img src="../wireframes/png/sign-in-and-admin/Settings-signed-in-pa.png" width="200" alt="Settings – signed in (PA)"></a><br><sub>Settings – signed in (PA)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-0-settings.png"><img src="../wireframes/png/sign-in-and-admin/Admin-0-settings.png" width="200" alt="Settings – admin account (EN)"></a><br><sub>Settings – admin account (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-1-home.png"><img src="../wireframes/png/sign-in-and-admin/Admin-1-home.png" width="200" alt="Admin home (EN)"></a><br><sub>Admin home (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-2-queue.png"><img src="../wireframes/png/sign-in-and-admin/Admin-2-queue.png" width="200" alt="Suggestions to review (EN)"></a><br><sub>Suggestions to review (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-3-review.png"><img src="../wireframes/png/sign-in-and-admin/Admin-3-review.png" width="200" alt="Review a suggestion (EN)"></a><br><sub>Review a suggestion (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-4-add-channel.png"><img src="../wireframes/png/sign-in-and-admin/Admin-4-add-channel.png" width="200" alt="Add channel (EN)"></a><br><sub>Add channel (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-5-add-gurdwara.png"><img src="../wireframes/png/sign-in-and-admin/Admin-5-add-gurdwara.png" width="200" alt="New Gurdwara (EN)"></a><br><sub>New Gurdwara (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-6-log.png"><img src="../wireframes/png/sign-in-and-admin/Admin-6-log.png" width="200" alt="Activity log (EN)"></a><br><sub>Activity log (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Admin-3b-approve.png"><img src="../wireframes/png/sign-in-and-admin/Admin-3b-approve.png" width="200" alt="Approve suggestion (EN)"></a><br><sub>Approve suggestion (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Tablet-Admin-2-queue.png"><img src="../wireframes/png/sign-in-and-admin/Tablet-Admin-2-queue.png" width="200" alt="Suggestions to review – tablet (EN)"></a><br><sub>Suggestions to review – tablet (EN)</sub></td><td valign="top"><a href="../wireframes/png/sign-in-and-admin/Tablet-Admin-4-add-channel.png"><img src="../wireframes/png/sign-in-and-admin/Tablet-Admin-4-add-channel.png" width="200" alt="Add channel – tablet (EN)"></a><br><sub>Add channel – tablet (EN)</sub></td></tr>
</table>

## Website

**Desktop website (FR-10, FR-17, FR-30)**

- Same order, words and buttons as the apps; navigation becomes a labelled top bar.
- Home: the controls card on the left, one column of channel rows on the right, inside a 1240 px wide page.
- Channel page: centred column; Directions opens Google Maps in a new tab. No alert tone on the web.
- First bell: our own question first, then the browser's prompt near the address bar (needs HTTPS and a service worker, NFR-18).
- Not drawn: first launch, Saved, Suggest and Settings on desktop (same content as the tablet screens, wider).

**Website in a phone or tablet browser (FR-18)**

- Browsing and watching work as normal.
- A "Get alerts on this phone" card with a large "Get the app" button that opens the right store. iPads are detected too, although their browser presents itself as a Mac.
- Tapping a bell opens "Alerts need the app" instead of asking for notification permission.
- Store links are text buttons here; the real ones use Apple's and Google's official badges.

<table>
<tr><td valign="top"><a href="../wireframes/png/website/Web-Home.png"><img src="../wireframes/png/website/Web-Home.png" width="200" alt="Website – Home, nearby (desktop)"></a><br><sub>Website – Home, nearby (desktop)</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Home-pa.png"><img src="../wireframes/png/website/Web-Home-pa.png" width="200" alt="Website – Home, nearby (desktop, PA)"></a><br><sub>Website – Home, nearby (desktop, PA)</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Channel.png"><img src="../wireframes/png/website/Web-Channel.png" width="200" alt="Website – channel, live (desktop)"></a><br><sub>Website – channel, live (desktop)</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Bell.png"><img src="../wireframes/png/website/Web-Bell.png" width="200" alt="Website – first bell (desktop)"></a><br><sub>Website – first bell (desktop)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/website/Web-Phone-Home.png"><img src="../wireframes/png/website/Web-Phone-Home.png" width="200" alt="Website in a phone browser – Get the app"></a><br><sub>Website in a phone browser – Get the app</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Phone-Bell.png"><img src="../wireframes/png/website/Web-Phone-Bell.png" width="200" alt="Website in a phone browser – bell tap"></a><br><sub>Website in a phone browser – bell tap</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Phone-Home-pa.png"><img src="../wireframes/png/website/Web-Phone-Home-pa.png" width="200" alt="Website in a phone browser – Get the app (PA)"></a><br><sub>Website in a phone browser – Get the app (PA)</sub></td><td valign="top"><a href="../wireframes/png/website/Web-Phone-Bell-pa.png"><img src="../wireframes/png/website/Web-Phone-Bell-pa.png" width="200" alt="Website in a phone browser – bell tap (PA)"></a><br><sub>Website in a phone browser – bell tap (PA)</sub></td></tr>
</table>

## Search, location, alerts, admin lists

**Search (FR-13)**
- "Find by name": results replace the list as you type (from 2 letters, after a short pause), as full rows; no dropdown. The keyboard's Search key only closes the keyboard; Clear brings the list back.
- While searching, the place card and distance buttons are hidden and a line says the search covers all channels.
- Matches channel and Gurdwara names in English or Punjabi, cities, and common spellings (Gurudwara, Saheb), without explaining this on screen.
- A city with Gurdwaras also offers "Set Edmonton as your place".
- Nothing found: what to try, and "Suggest a channel".

**Location (FR-2, FR-3)**
- "Find Gurdwaras near me" brings up the phone's own question right away; the button already says why. The reason line is ours and can be in Punjabi; the rest follows the phone's language.
- Turned off: a clear card, the "Type a place instead" button highlighted, and a button to the phone's settings.

**Alerts (FR-12, FR-15, FR-31, NFR-5)**
- Go-live: the channel's name in the user's language, then the stream title as YouTube gives it. Tapping opens that stream.
- One alert per channel going live; a second stream on a live channel sends none.
- Suggestion added: to everyone who suggested it. New suggestion: admins only.

**Admin lists (FR-19, FR-20)**
- Channels: find by name, @handle or city; Active and Removed filters; Edit on each row.
- Edit channel: YouTube details are read-only (refreshed every few days); display names and the Gurdwara can change. Remove is separate, at the bottom, and explains what happens.
- Gurdwaras: find and edit; changes apply to all of a Gurdwara's channels. New ones come from Add channel.
- Duplicate: when the lookup at approval finds the handle already listed, the group is linked to that channel and its senders still get the "now in the app" alert.

<table>
<tr><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-2-city.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-2-city.png" width="200" alt="Search – typed a city (EN)"></a><br><sub>Search – typed a city (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-3-spelling.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-3-spelling.png" width="200" alt="Search – other spelling (EN)"></a><br><sub>Search – other spelling (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-4-none.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-4-none.png" width="200" alt="Search – nothing found (EN)"></a><br><sub>Search – nothing found (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Location-1-prompt.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Location-1-prompt.png" width="200" alt="Location – phone asks (EN)"></a><br><sub>Location – phone asks (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Location-2-off.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Location-2-off.png" width="200" alt="Location – turned off (EN)"></a><br><sub>Location – turned off (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Alerts-lock-screen.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Alerts-lock-screen.png" width="200" alt="Alerts on the lock screen (EN)"></a><br><sub>Alerts on the lock screen (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-2-city-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-2-city-pa.png" width="200" alt="Search – typed a city (PA)"></a><br><sub>Search – typed a city (PA)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-3-spelling-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-3-spelling-pa.png" width="200" alt="Search – other spelling (PA)"></a><br><sub>Search – other spelling (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Search-4-none-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Search-4-none-pa.png" width="200" alt="Search – nothing found (PA)"></a><br><sub>Search – nothing found (PA)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Location-1-prompt-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Location-1-prompt-pa.png" width="200" alt="Location – phone asks (PA)"></a><br><sub>Location – phone asks (PA)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Location-2-off-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Location-2-off-pa.png" width="200" alt="Location – turned off (PA)"></a><br><sub>Location – turned off (PA)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Alerts-lock-screen-pa.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Alerts-lock-screen-pa.png" width="200" alt="Alerts on the lock screen (PA)"></a><br><sub>Alerts on the lock screen (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Admin-7-channels.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Admin-7-channels.png" width="200" alt="Admin – channels (EN)"></a><br><sub>Admin – channels (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Admin-8-edit-channel.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Admin-8-edit-channel.png" width="200" alt="Admin – edit channel (EN)"></a><br><sub>Admin – edit channel (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Admin-9-gurdwaras.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Admin-9-gurdwaras.png" width="200" alt="Admin – Gurdwaras (EN)"></a><br><sub>Admin – Gurdwaras (EN)</sub></td><td valign="top"><a href="../wireframes/png/search-location-alerts-admin-lists/Admin-10-duplicate.png"><img src="../wireframes/png/search-location-alerts-admin-lists/Admin-10-duplicate.png" width="200" alt="Admin – approval found a duplicate (EN)"></a><br><sub>Admin – approval found a duplicate (EN)</sub></td></tr>
</table>

## Short lists and edge states

**Short lists**
- Directions (FR-30): on iPhone, a short list of the map apps installed. Android uses the phone's own chooser; the website opens Google Maps.
- Alert tone (FR-33): on iPhone, a short list with Play buttons; this phone only. Android opens the phone's own settings for the "Live alerts" channel.

**Edge states**
- No place found: says what to try next. (No channels found is with Search.)
- No internet: the last list stays (NFR-22) with when it was from and "Try again".
- Suggest: daily limit of 5, and "already suggested" while your own suggestion is pending (FR-14, NFR-27).
- After Delete my account: the app starts fresh at first launch with a short confirmation (FR-34).

<table>
<tr><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Directions-list.png"><img src="../wireframes/png/short-lists-and-edge-states/Directions-list.png" width="200" alt="Directions – map apps (iPhone) (EN)"></a><br><sub>Directions – map apps (iPhone) (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Alert-tone-list.png"><img src="../wireframes/png/short-lists-and-edge-states/Alert-tone-list.png" width="200" alt="Alert tone (iPhone) (EN)"></a><br><sub>Alert tone (iPhone) (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Place-no-match.png"><img src="../wireframes/png/short-lists-and-edge-states/Place-no-match.png" width="200" alt="Change place – no match (EN)"></a><br><sub>Change place – no match (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Offline.png"><img src="../wireframes/png/short-lists-and-edge-states/Offline.png" width="200" alt="Home – no internet (EN)"></a><br><sub>Home – no internet (EN)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Suggest-limit.png"><img src="../wireframes/png/short-lists-and-edge-states/Suggest-limit.png" width="200" alt="Suggest – daily limit (EN)"></a><br><sub>Suggest – daily limit (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Suggest-pending.png"><img src="../wireframes/png/short-lists-and-edge-states/Suggest-pending.png" width="200" alt="Suggest – already suggested (EN)"></a><br><sub>Suggest – already suggested (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Fresh-start.png"><img src="../wireframes/png/short-lists-and-edge-states/Fresh-start.png" width="200" alt="After deleting the account (EN)"></a><br><sub>After deleting the account (EN)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Directions-list-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Directions-list-pa.png" width="200" alt="Directions – map apps (iPhone) (PA)"></a><br><sub>Directions – map apps (iPhone) (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Alert-tone-list-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Alert-tone-list-pa.png" width="200" alt="Alert tone (iPhone) (PA)"></a><br><sub>Alert tone (iPhone) (PA)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Place-no-match-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Place-no-match-pa.png" width="200" alt="Change place – no match (PA)"></a><br><sub>Change place – no match (PA)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Offline-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Offline-pa.png" width="200" alt="Home – no internet (PA)"></a><br><sub>Home – no internet (PA)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Suggest-limit-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Suggest-limit-pa.png" width="200" alt="Suggest – daily limit (PA)"></a><br><sub>Suggest – daily limit (PA)</sub></td></tr>
<tr><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Suggest-pending-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Suggest-pending-pa.png" width="200" alt="Suggest – already suggested (PA)"></a><br><sub>Suggest – already suggested (PA)</sub></td><td valign="top"><a href="../wireframes/png/short-lists-and-edge-states/Fresh-start-pa.png"><img src="../wireframes/png/short-lists-and-edge-states/Fresh-start-pa.png" width="200" alt="After deleting the account (PA)"></a><br><sub>After deleting the account (PA)</sub></td></tr>
</table>
