# Use case diagram

![Use case diagram: 7 actors, 26 use cases](../diagrams/use-case-diagram.drawio.svg)

The four views (nearby, search, saved, all channels) are kinds of Browse channels, so Save channel and Turn on bell extend all three at once. Turning on a bell always saves the channel («include»); allowing notifications happens only the first time («extend»). Set Gurdwara location is optional for channels that don't belong to one place. The editable source is [diagrams/use-case-diagram.drawio.svg](../diagrams/use-case-diagram.drawio.svg); open it in draw.io to change it.

\* How often each video is checked, and in what order, is set by priority in [Live status checking](live-status-checking.md).

None of the scheduled work runs as one batch. The RSS check runs every 10 minutes with its requests spread across the window (FR-23). The renewal scheduler runs hourly and renews only leases ending within about 2 days, so each channel renews about once a day and renewals are spread across the day (FR-21). Admins' suggestion alerts are delivered through FCM, like go-live alerts (FR-31).
