### ਵਾਹਿਗੁਰੂ ਜੀ ਕਾ ਖ਼ਾਲਸਾ, ਵਾਹਿਗੁਰੂ ਜੀ ਕੀ ਫਤਿਹ 
### Waheguru Ji Ka Khalsa, Waheguru Ji Ki Fateh
## Gurdwara YouTube Live Alerts
App idea and guidance from [Gurbani Sewa](https://www.gurbanisewa.org/).

By Waheguru ji’s grace, we are making an app that lets the Sangat know when nearby Gurdwaras go live on YouTube. Users can find the YouTube channels of nearby Gurdwaras and tap the bell to receive a push notification as soon as a livestream starts on one of those channels. The app will be available on iOS and Android phones and tablets, as well as on desktop browsers. It will be available in both English and Punjabi.

This repository currently holds the analysis and design. Code shall come later. Rules for AI assistants working here are in [CLAUDE.md](CLAUDE.md).

## Design documents

| Document | What it covers |
| --- | --- |
| [Functional requirements](docs/functional-requirements.md) | FR-1 to FR-38: user app, admin and backend |
| [Non-functional requirements](docs/non-functional-requirements.md) | NFR-1 to NFR-31: elderly-friendly UI, performance, reliability, cost, security and rate limits |
| [Tech stack](docs/tech-stack.md) | The tools only: React Native (Expo) with Uniwind and React Native Reusables, Supabase, Firebase Cloud Messaging, Cloudflare Pages, MapLibre with OpenFreeMap (admin map), and a place list from GeoNames and OpenStreetMap |
| [Implementation notes](docs/implementation-notes.md) | How we plan to build things the requirements leave open: alerts and push IDs, account deletion, hosting |
| [Use case diagram](docs/use-case-diagram.md) | Actors and use cases |
| [Live status checking](docs/live-status-checking.md) | How YouTube is watched within the daily API quota, and when go-live alerts are sent |
| [Conceptual ERD](docs/conceptual-erd.md) | Entities, relationships and design decisions (Chen notation) |
| [Logical data model](docs/logical-data-model.md) | The ERD mapped to 16 tables: relational schema with domains, a diagram of the tables with sample rows, integrity rules |
| [Normalization](docs/normalization.md) | Every table checked up to 3NF, with a worked example |
| [Physical data model](docs/physical-data-model.md) | How the tables are built in Supabase Postgres: types, views, access rules; the schema is in [supabase](supabase/README.md) |
| [Wireframes](https://claude.ai/artifact/SdHcbwAWUsSitDkjbDxesX) | The screens of the apps and website in English and Punjabi, with notes beside each set (design canvas, view only) |

## Diagrams

The diagrams in [`diagrams/`](diagrams/) are `.drawio.svg` files: they show as normal images on GitHub and anywhere else that shows SVG, and they open for editing in [draw.io](https://app.diagrams.net) (File > Open) or the draw.io extension for VS Code. Save them back as `.drawio.svg` to keep both.

- [conceptual-erd.drawio.svg](diagrams/conceptual-erd.drawio.svg)
- [use-case-diagram.drawio.svg](diagrams/use-case-diagram.drawio.svg)
- [live-status-checking.drawio.svg](diagrams/live-status-checking.drawio.svg)
- [logical-data-model.drawio.svg](diagrams/logical-data-model.drawio.svg)

## Wireframes

> **Punjabi wording is a draft.** Many of the words on the Punjabi screens are still to be reviewed and will change; the layouts and the English screens are the reference until then.

They are kept only on the [design canvas](https://claude.ai/artifact/SdHcbwAWUsSitDkjbDxesX), not in this repository.

The desktop website uses the tablet layouts, only wider (NFR-30): the same labelled side rail, one channel per row, and the place and search controls in a column beside the list. The canvas draws only the desktop screens that differ from the tablet ones.

## Data credits

Place names come from [GeoNames](https://www.geonames.org/) (CC BY 4.0) and © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL). The place list built from them is shared under the [Open Database License](https://opendatacommons.org/licenses/odbl/). The admin's map uses [MapLibre](https://maplibre.org/) with tiles from [OpenFreeMap](https://openfreemap.org/), also built from OpenStreetMap data; the map shows its own credits.

## Status

Done: requirements, tech stack, use case diagram, live status checking, the conceptual ERD and low-fidelity wireframes, with a manual review of them all; the logical data model, normalized to 3NF; the database schema, with tests.
Next: the physical database, high-fidelity screens, and implementation.
