# CLAUDE.md

Rules for AI assistants (such as Claude) working in this repository. People reading the project should start with the [README](README.md).

## Where things live

Each fact has one home. Other files link to it instead of repeating it.

| What | Where |
| --- | --- |
| What the app must do | [Functional requirements](docs/functional-requirements.md) |
| How well it must do it (accessibility, cost, privacy, limits) | [Non-functional requirements](docs/non-functional-requirements.md) |
| Which tools we use, and what we ruled out | [Tech stack](docs/tech-stack.md) |
| How we plan to build things that aren't requirements | [Implementation notes](docs/implementation-notes.md) |
| WebSub, check timing and go-live alert rules | [Live status checking](docs/live-status-checking.md) |
| Data model | [Conceptual ERD](docs/conceptual-erd.md) (entities and relationships), [Logical data model](docs/logical-data-model.md) (tables, keys and integrity rules), [Normalization](docs/normalization.md), [Physical data model](docs/physical-data-model.md) (how it is built in Postgres; the schema itself is `supabase/migrations`) |
| Local and hosted Supabase settings | `supabase/config.jsonc`; what the hosted project needs, and why, is in [Implementation notes](docs/implementation-notes.md#hosted-project-settings) |
| Actors and use cases | [Use case diagram](docs/use-case-diagram.md) |
| Screens and their wording | The design canvas linked from the README (not in this repository) |

## Writing the docs

- Describe the current design only. Don't write what changed or what an earlier version said.
- When you move or trim text, leave a pointer to the doc where that logic now lives.
- Prefer a table when it reads more clearly than prose.
- When one requirement points to another, add a pointer back.
- FR and NFR numbers are never renumbered. A new one takes the next free number and goes in its topic's section, so the numbers aren't in order.
- When the docs name an ERD attribute, write it as the ERD does, with underscores (for example, Next_Check_At).
- Treat the term Gurdwara with respect. What the app adds, edits or deletes is a Gurdwara *record* or a Gurdwara's *details*, never the Gurdwara itself (for example, "the Gurdwara record will be deleted", "Edit Gurdwara details").
- No course, lecture or assignment references.
- Don't write the app's final name until the maintainer confirms it.
- Check every claim about an outside service (YouTube, Firebase, Supabase, Expo, hosting plans and limits) against that service's own documentation before writing it.
- Update the date line at the top of a doc when you change it.

## Diagrams

The files in `diagrams/` are `.drawio.svg`: an SVG picture with the draw.io source inside it (the source may be compressed). Open them in draw.io, edit, and save back as `.drawio.svg` so the picture and the source stay together. After changing a diagram:

- update the counts and descriptions in its doc (for example, "12 entities, 17 relationships");
- look at the rendered picture before committing.

## Database (SQL)

- Every schema change is a new migration in `supabase/migrations`. Never edit a migration that is on `main`.
- A rule that several columns share is a domain (for example, `latitude`, `youtube_channel_id`), written once in the setup migration.
- When a column always holds one domain, make the domain its type. When a check needs to ask whether a value fits a domain (for example, a column that can hold either of two), use `pg_input_is_valid(value, 'public.<domain>')`, never a `::` conversion: a conversion raises the domain's own error instead of giving false, so it can't be used as a condition, and the error wouldn't name the check.
- Every foreign key states its delete rule: `on delete cascade`, `set null` or `restrict`.
- Give each table-level check a name that says its rule (for example, `app_user_gps_or_place`).
- Write every check that has a condition as a `case`, with a comment on a branch where it helps. Lay it out with `case` on its own line, each `when … then` on its own line with its demand indented below it, and `else` last. Every `case` needs an `else`, since a check that gives null passes: `else true` when other rows have no rule, and `else false` for a branch per value or per allowed form, so anything else is refused until its rule is written. The `else` is only ever `true` or `false`: every case that has a demand, or every allowed form, gets its own `when`, the last one included. Simple checks with no condition (a range, a pattern, not empty) stay plain. Don't use `num_nonnulls` or the `not A or B` form.
- Helper and trigger functions go in the `private` schema, with execute revoked from `public`. Grant each table to each role explicitly.
- In a server function, unlink rows and delete their parent in separate statements (one transaction), since `restrict` checks after each statement.
- Every new rule or access change gets pgTAP tests in `supabase/tests`, both ways: a named check that a valid row is accepted, and one for each way of breaking the rule (each branch of a `case`). Rows inserted as setup don't count as the valid case. A refusal test uses `throws_like` with the constraint's name, so it proves the right rule refused the row.

## Supabase settings

- The shared part of `supabase/config.jsonc` is for local development, and a config push sends it to the hosted project too. A value that differs there goes in [the `remotes` block](docs/implementation-notes.md#the-remotes-block).
- When a setting is changed from its default, add a comment with the reason, or a pointer to it.
- Never write a secret in the file: use `env(…)`. The values go in files git ignores (`supabase/.env.local`, and `supabase/functions/.env` for the functions).
- After changing the file, restart the local stack and run the lint and tests. GitHub Actions starts only the database, so it doesn't check the other services.
- Never run `config push` or change the hosted project without the maintainer's okay.

## Git and pull requests

- Work on a branch and open a pull request to `main`. Pull requests are squash merged.
- Only the maintainer merges into `main`. Never merge, even when asked; leave the pull request ready for review.
- Never force-push `main`, or a pull request branch either. To bring a branch up to date, merge `main` into it; the squash merge folds it all into one commit.
- The maintainer also pushes to pull request branches, so fetch the branch before editing it.
- Propose changes and wait for an okay before applying them, unless the maintainer has already said to go ahead.
- Run the lint and build before a code change is merged. For the database, that is in the [database README](supabase/README.md).
- End every commit message with these lines:

```
Co-authored-by: Gurbani Sewa <noreply@gurbanisewa.org>
Co-authored-by: Jasdeep Singh <5167015+cingh-jasdeep@users.noreply.github.com>
```

followed by a `Co-Authored-By:` line for the AI assistant that made the commit, if any.
