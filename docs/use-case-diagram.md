# Use case diagram

![Use case diagram: 7 actors, 29 use cases](../diagrams/use-case-diagram.drawio.svg)

The four views (nearby, search, saved, all channels) are kinds of Browse channels, so Save channel and Turn on bell extend all four at once. Turning on a bell always saves the channel («include»); allowing notifications happens only the first time («extend»). Set Gurdwara location is optional for channels that don't belong to one place. Pick a place from the list searches the app's own place list (FR-3), which a script rebuilds outside the app, so the list needs no use case or actor of its own. The editable source is [diagrams/use-case-diagram.drawio.svg](../diagrams/use-case-diagram.drawio.svg); open it in draw.io to change it.

\* How often each video is checked, and in what order, is set by priority in [Live status checking](live-status-checking.md).

YouTube takes part in Manage channels and Review suggestions because adding, approving or restoring a channel is when its details are looked up (FR-19, FR-20). Receive channel-added alert covers both a suggested channel being added and a removed channel coming back (FR-15). Suggestion alerts, to admins and back to the users who suggested a channel, are delivered through FCM like go-live alerts (FR-15, FR-31). Recording admin actions (FR-29) is done by the system as part of each admin use case, so it has no use case of its own. Timing of the scheduled work is set in [Live status checking](live-status-checking.md).
