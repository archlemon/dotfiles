# Mode: rewrite

An old project is replaced. There are two kinds, and they follow opposite rules.

| Kind | Goal | The old code is |
|---|---|---|
| `port` | The same behaviour in another language | The specification |
| `redesign` | A better system for the same people | Evidence of what is needed, never a template |

"In Rust", "in Go" or "feature parity" point to `port`. "Modernise", "from scratch" or "merge these services" point to `redesign`. If it isn't clear, ask this before anything else.

## Both kinds

- The old projects are read-only. The exception is cloning a repository that is missing locally.
- Write tests first. For behaviour that nobody documented, write down what the old system does before changing it.
- **Compare against the old system.** Build a tool that sends the same requests or input to both and reports the differences. Start with reads. It runs locally, not in CI.
- If old and new are used side by side, say in the plan who wins when both change the same data.

## Port

1. **Write the contract first,** in `DESIGN.md`:
   - each old package and the new module it becomes
   - each old dependency and its replacement
   - the core types that everything else uses
   - what must stay compatible byte for byte: settings files, protocols, storage keys, database schemas, error messages, log fields
   - what is out of scope
2. **Read a package in full, with its tests,** before porting it. Port the tests with it.
3. **Record every known difference** in `notes/<module>.md`. A difference that isn't written down is a bug.
4. **Run the old project's end-to-end suite against both binaries.** A check that fails on both is an old bug: list it separately, and don't fix it silently in the port.
5. **Benchmark both** in the same way, and keep the results in `BENCHMARKS.md`.

Once the contract is fixed, modules that don't depend on each other can go to parallel subagents.

The stack in `reference/stack.md` doesn't apply to a port. Use what the old project uses, with the closest equivalents in the new language. The rules about git, CI and compose files still apply.

Milestones: contract and skeleton, base modules, core, the remaining modules by dependency, full parity suite, benchmarks.

## Redesign

1. **Take stock.** For each old project: what it does, who calls it, what it stores, what is broken. List the ones nothing needs, so the owner can drop them from the scope.
2. **Keep the findings.** Security problems go into one file and are only linked from elsewhere.
3. **Question the data model.** Don't carry over tables, columns or names because they exist. Say what each one is for, or leave it out.
4. **Reduce the number of services.** Propose the new boundaries, with what each absorbs.
5. **Look at the clients too.** Apps often contain rules that belong in the service.
6. **Put as much business logic as is sensible in PostgreSQL:** constraints, functions and policies.
7. **Describe the API in OpenAPI** before writing a handler, and give each error a unique code that support can look up.

8. **Write everything in English,** also when the old code, its docs or its data are in another language.
9. **Add `CONTRIBUTING.md`, `SECURITY.md` and `CHANGELOG.md`** to each repository, because a team will take it over.

With several services, create `<prefix>-planning` first. It holds the architecture, one file per decision, notes about each old project, and numbered open questions. Ask for the prefix, and which GitHub account the repositories belong to.

**Moving data** is a tool of its own, `<prefix>-bridge`. The new services contain nothing for it.

- It reads the old databases with a login that can only read.
- It moves people in groups: staff, then testers, then everyone.
- It can show what it would do, repeat safely, compare one person side by side, and undo.
- It is archived when the old system ends.

**For the team,** write a comparison of old and new at the end: what is fixed, better, faster, new, and missing.

Topics to ask about:

- Whether apps that people already have installed must work against the new system
- Which parts go first
- Whether accounts and sign-ins carry over, and whether people may be asked to sign in again
- Which names are only names of the prototype
- Which rules differ between old projects, such as limits and retention, and which value is right

Milestones: stock-taking and decisions, identity or whatever everything else needs, one service at a time, gateway and operations, bridge, comparison.
