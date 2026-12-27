# <repository>

<One sentence: what this is and who uses it.> Read `docs/plan.md` for the design and the decisions.

## Commands

| Command | Does |
|---|---|
| `make dev` | Runs everything locally, at `http://<name>.localhost` |
| `make test` | Tests that need no database |
| `make test-db` | Every test, against a disposable PostgreSQL |
| `make ci` | The CI workflow, with `act` |

## Layout

<One line for each directory that isn't obvious from its name.>

## Rules

- Tests first. Show the failing test before the code that fixes it.
- Change `db/schema/`, then generate the migration with pgy. Never edit a file in `db/migrations/`.
- Every table has row-level security. A new table comes with tests that show who can't read it.
- Never publish ports in `compose.yaml`.
- Never work around a bug in pgy, noty, pdbr, pdbq or alpakr. Open a generalised issue on its repository in the `suprbdev` org, label ours `blocked-upstream`, and work on something else until the fix is released. Those repositories are public, so name nothing from here.
- Everything must run locally without outside accounts.

## Workflow

- One issue, one branch, one pull request. Commit messages and pull request titles follow Conventional Commits.
- The owner allows committing, pushing and merging in this repository without asking, once `make ci` passes. The pull request says what ran. Squash and delete the branch.
- Ask before anything public, paid or irreversible, and before deploying to a live server.
- The CI workflow is disabled on GitHub to save minutes. `make ci` replaces it.
- Ideas for later become issues labelled `idea`.
