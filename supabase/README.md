# Database

The Supabase project: the Postgres schema as migrations, sample data and tests. How the tables follow from the logical model is in [Physical data model](../docs/physical-data-model.md).

| Path | What it is |
| --- | --- |
| `migrations/` | The schema, applied in order of file name. A migration that is on `main` is never edited; a change is a new migration |
| `seed.sql` | Made-up sample rows for local development, never loaded in production |
| `tests/` | pgTAP tests of the integrity rules, access rules, views and cleanup |
| `config.jsonc` | Settings of the local Supabase stack, most of them also for the hosted project ([Hosted project settings](../docs/implementation-notes.md#hosted-project-settings)) |

With Docker running:

```
npx supabase start        # start the local stack, with the migrations and sample rows
npx supabase db reset     # rebuild the database from the migrations
npx supabase db lint --schema public,private --level warning --fail-on warning
npx supabase test db
```

The lint checks only our own schemas, because the extensions (such as PostGIS) have warnings of their own. GitHub Actions runs the same lint and tests on every pull request that changes this folder.
