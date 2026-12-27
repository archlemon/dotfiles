---
name: kickoff
description: >
  Plan and then build a project with the owner's usual stack and way of working.
  Three modes: new (from scratch), saas (a hosted product around an existing app
  or CLI), rewrite (an old project in a new language or design).
argument-hint: "[new|saas|rewrite] <idea, or path to the existing project>"
disable-model-invocation: true
---

# Kickoff

Request: $ARGUMENTS

If the request is empty, ask what to build and stop. The request overrides anything below that it contradicts.

## Standing rules

These apply from the first question to the last milestone.

### Permission

- Typing `/kickoff` is the owner's explicit instruction to commit, push, open pull requests and merge them, once they have approved the plan. It covers the repositories this kickoff creates, and an existing app they named as part of it. It covers no other repository.
- Everything else in the owner's `CLAUDE.md` still applies, including authorship, mentions and comments.

### When to stop

After the plan is approved, go through all milestones without asking to continue. Stop only for:

- a product decision that changes what gets built
- something only the owner can do, such as an account, a key, DNS or a server
- anything public, paid or irreversible: changing a repository's visibility, releasing a public tool, deploying to a live server, deleting data
- a pause that was agreed in the plan

When one task has to wait, give its issue the label `needs-owner` or `blocked-upstream` and work on another. Stop only when nothing else can move.

### Blockers in the owner's own tools

Never work around a bug or a missing feature in one of the tools in `reference/stack.md`.

1. Reproduce it in a minimal case.
2. Search the tool's issues, then open a generalised one. Those repositories are public, so name nothing from this project: no product name, no schema, no paths.
3. Label the local issue `blocked-upstream`, link the upstream one, and carry on with other work.
4. Watch `gh release list -R <repo>` in the background for a newer version. Don't wait to be told about it.
5. When one appears, run the reproduction against it. If it passes, update the version and resume. If not, say so on the issue and keep watching.

### Ideas along the way

Record ideas for later, from the owner or your own, as issues labelled `idea`. Don't build them unless asked.

## Procedure

### 1. Choose the mode

| Mode | When | Read |
|---|---|---|
| `new` | Nothing exists yet | `${CLAUDE_SKILL_DIR}/modes/new.md` |
| `saas` | An app or CLI exists and becomes a hosted product | `${CLAUDE_SKILL_DIR}/modes/saas.md` |
| `rewrite` | An old project is replaced | `${CLAUDE_SKILL_DIR}/modes/rewrite.md` |

If the request doesn't start with a mode, infer it and say which one you chose.

Read the mode file and `${CLAUDE_SKILL_DIR}/reference/stack.md` now. For anything with a website, also read `${CLAUDE_SKILL_DIR}/reference/launch.md`.

### 2. Look before asking

- List the working directory and the repositories in the owner's GitHub org whose name resembles the project. An old landing page or prototype often settles the look and the prices.
- Read the newest reference implementation listed in `reference/stack.md`.
- Check that the tools you need are installed: `gh auth status`, `docker info`, `act --version`, `golangci-lint version`. Ask for everything that is missing at once.

### 3. Ask about the product

Ask until you are ready to build, in rounds of up to four questions, with your recommendation first. Ask every question with `AskUserQuestion`, so each has options to pick from. Never list open questions only in text.

- Ask only what changes the product and has no clear answer. The mode file lists the usual topics.
- Don't ask about anything `reference/stack.md` settles.
- When you are confident in an answer, don't ask. Write it in the plan under "Defaults to confirm".

### 4. Write the plan

Write `docs/plan.md`, and show a summary with the "Defaults to confirm" in full. Sections:

1. What it is, in two sentences
2. How it works, as numbered steps with named people
3. Decisions, as a table
4. Defaults to confirm
5. Not in the first release
6. Technology, and what was skipped and why
7. Access control: each database role and its purpose
8. Running locally without outside accounts
9. Milestones
10. Needed from the owner, with the milestone that needs it

Then wait for approval. Create no repository before it.

### 5. Set up

1. Create the private repositories.
2. Copy the skeleton from the reference implementation, as `reference/stack.md` describes.
3. Write `CLAUDE.md` from `${CLAUDE_SKILL_DIR}/templates/CLAUDE.md`. Later sessions see only that file, not this skill.
4. Create the labels, the milestones, and an issue for each task.
5. Commit the plan and `CLAUDE.md` to `main`, then disable the workflows that `act` replaces.

### 6. Build

- One branch and one pull request for each issue. Write the tests first.
- Run `make ci` before every merge, and say in the pull request what ran. Squash and delete the branch.
- Before the launch milestone, have a subagent that hasn't seen your reasoning review the access rules, sign-in, billing and every place that takes outside input. Fix what it finds.
- Keep `docs/plan.md` true. When a decision changes, change the plan in the same pull request.

### 7. Hand over

Start the project locally, check it in a browser, and report:

- the local addresses
- what works, and what was not tested
- what only the owner can do next, in order
- open issues labelled `needs-owner`, `blocked-upstream` and `idea`
