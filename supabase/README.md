# Database

The Supabase project: the Postgres schema as migrations, sample data and tests. How the tables follow from the logical model is in [Physical data model](../docs/physical-data-model.md).

| Path | What it is |
| --- | --- |
| `migrations/` | The schema, applied in order of file name. A migration that is on `main` is never edited; a change is a new migration |
| `seed.sql` | Made-up sample rows for local development, never loaded in production |
| `tests/` | pgTAP tests of the integrity rules, access rules, views and cleanup |
| `config.jsonc` | Settings of the local Supabase stack, most of them also for the hosted project ([Hosted project settings](../docs/implementation-notes.md#hosted-project-settings)) |

## What you need

- **Docker**, installed and running: [Docker Desktop](https://docs.docker.com/desktop), or another tool Supabase supports, such as [OrbStack](https://orbstack.dev/) on a Mac ([Supabase: CLI getting started](https://supabase.com/docs/guides/local-development/cli/getting-started)).
- **Node.js 20 or later**, for `npx`. There is nothing else to install: `npx` offers to download the Supabase CLI the first time; answer `y`.
- **About 10 GB of free disk space** for the Docker images.

No Supabase account, keys or `.env` file are needed.

## First run

Run every command from the repository's main folder (the one that contains `supabase/`), not from inside `supabase/`:

```
git clone https://github.com/Open-Sikh-Apps/gurdwara-youtube-live-alerts.git
cd gurdwara-youtube-live-alerts
npx supabase start
```

The first start downloads the Docker images, so it can take several minutes; later ones are much faster. It then builds the database from the migrations, adds the sample rows, and prints the local addresses and keys.

The local keys are the same on every computer, and other devices on your network can reach the stack. So keep only made-up data in it, and stop it when you are on a public network.

To check that it worked, open Studio, the local dashboard, at <http://127.0.0.1:54323>. In the Table Editor, the `channel` table in the `public` schema has the sample channels. Then run the lint and tests below.

## Commands

| Command | What it does |
| --- | --- |
| `npx supabase start` | Starts the local stack. The migrations and sample rows are applied only when there is no local database yet |
| `npx supabase status` | Shows the local addresses and keys again |
| `npx supabase db lint --schema public,private --level warning --fail-on warning` | Lints the database; it should find no schema errors |
| `npx supabase test db` | Runs the tests; it should end with `Result: PASS` |
| `npx supabase db reset` | **Deletes all local data**, then rebuilds the database from the migrations and sample rows. Run it after pulling or writing a new migration |
| `npx supabase stop` | Stops the stack and keeps its data |

The stack must be running for the lint, the tests and the reset. After a change to `config.jsonc`, stop and start it again.

The lint checks only our own schemas, because the extensions (such as PostGIS) have warnings of their own. GitHub Actions runs the same lint and tests on every pull request that changes this folder.

## If something goes wrong

| Problem | What to do |
| --- | --- |
| It can't connect to the Docker daemon | Start Docker, wait until it is ready, and try again |
| A port is already in use | Another program, or another Supabase project, is using it. Stop that project with `npx supabase stop --project-id <its-project-id>` |
| `No such container` | The stack isn't running, or you are in another folder. Go to the main folder and run `npx supabase start` |
