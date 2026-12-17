# Use case diagram

Dec 16, 2026

![Use case diagram: 7 actors, 31 use cases](../diagrams/use-case-diagram.drawio.svg)

The four views (nearby, search, saved, all channels) are kinds of Browse channels, so Save channel and Turn on bell extend all four at once. Turning on a bell always saves the channel («include»). Allow notifications extends Turn on bell, Suggest a channel and Sign in, because each of them can make a device need alerts: a bell that is on, a pending suggestion, or an account with admin rights; FR-10 says when the app asks. Sign out takes the device off the account, so it stops getting that account's alerts (FR-34, FR-10). Link channel to a Gurdwara (picking an existing Gurdwara or adding a new one, FR-35) is optional for channels that don't belong to one place. Edit Gurdwara details is its own admin use case, done from the Gurdwara list, and also extends Manage channels because a channel's Gurdwara can be edited from that channel (FR-36). Manage channels extends Review suggestions because approving a suggestion adds a channel or restores a removed one (FR-38). Pick a place from the list searches the app's own place list (FR-3), which a script rebuilds outside the app, so the list needs no use case or actor of its own. The editable source is [diagrams/use-case-diagram.drawio.svg](../diagrams/use-case-diagram.drawio.svg); open it in draw.io to change it.

\* How often each video is checked, and in what order, is set by priority in [Live status checking](live-status-checking.md).

YouTube takes part in Manage channels and Review suggestions because adding, approving or restoring a channel is when its details are looked up (FR-19, FR-37, FR-38). Receive channel-added alert covers both a suggested channel being added and a removed channel coming back (FR-15). Suggestion alerts, to admins and back to the users who suggested a channel, are delivered through FCM like go-live alerts (FR-15, FR-31). Recording admin actions (FR-29) is done by the system as part of each admin use case, so it has no use case of its own. Timing of the scheduled work is set in [Live status checking](live-status-checking.md).
