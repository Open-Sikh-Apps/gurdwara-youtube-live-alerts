# Gurdwara YouTube Live Alerts

An app that tells people, many of them elderly, when nearby Gurdwaras go live on YouTube. Users find Gurdwara channels near them, save the ones they care about, and turn on a bell to get a push notification the moment a stream starts. It runs as iOS and Android apps for phones and tablets and a website for desktop browsers, in English and Punjabi.

This repository holds the analysis and design. Code comes later.

![Conceptual ERD](diagrams/conceptual-erd.drawio.svg)

## Design documents

| Document | What it covers |
| --- | --- |
| [Functional requirements](docs/functional-requirements.md) | FR-1 to FR-34: user app, admin and backend |
| [Non-functional requirements](docs/non-functional-requirements.md) | NFR-1 to NFR-29: elderly-friendly UI, performance, reliability, cost, security and rate limits |
| [Tech stack](docs/tech-stack.md) | The tools only: React Native (Expo), Supabase, Firebase Cloud Messaging, Cloudflare Pages; geocoding still to choose |
| [Use case diagram](docs/use-case-diagram.md) | Actors and use cases |
| [Live status checking](docs/live-status-checking.md) | How YouTube is watched within the daily API quota, and when go-live alerts are sent |
| [Conceptual ERD](docs/conceptual-erd.md) | Entities, relationships and design decisions (Chen notation) |
| [Initial discussion](docs/initial-discussion.md) | First notes from Dec 1, 2026, kept as history; out of date |

## Diagrams

The diagrams in [`diagrams/`](diagrams/) are `.drawio.svg` files: they show as normal images on GitHub and anywhere else that shows SVG, and they open for editing in [draw.io](https://app.diagrams.net) (File > Open) or the draw.io extension for VS Code. Save them back as `.drawio.svg` to keep both.

- [conceptual-erd.drawio.svg](diagrams/conceptual-erd.drawio.svg)
- [use-case-diagram.drawio.svg](diagrams/use-case-diagram.drawio.svg)

## Status

Done: requirements, tech stack, use case diagram, live status checking and the conceptual ERD.
Next: screen mockups (low-fidelity wireframes first), then the logical data model, physical database and implementation.
