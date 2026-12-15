---
name: decomment
description: >
  Strip low-value narration comments from code while preserving API/doc comments and
  genuinely load-bearing explanations. Assumes an expert reader who needs no hand-holding.
  Use when the user says "clean up comments", "remove verbose comments", "decomment",
  "too many comments", "strip the AI comments", or invokes /decomment. Also use after
  generating a large amount of code that ended up over-commented.
---

Remove comments that narrate code. Keep comments that carry information the code cannot.

Reader is an expert in the language and the codebase. They do not need the obvious explained. They *do* need the non-obvious: why a thing is done, what constraint forced it, what a dense algorithm computes.

## Scope

Default target: files the user names, or the working diff (`git diff`, staged + unstaged) when they say "the code I just wrote" / "this change". Ask before sweeping a whole repo — that is a large blast radius.

**Only comments change.** Never edit code, reformat, rename, or reorder while decommenting. If a comment is wrong because the code is wrong, report it — do not fix it silently.

## Keep

- **Doc comments on exported/public API** — `///`, `/** */`, JSDoc, Go doc comments, Python docstrings, rustdoc, XML doc, Javadoc. These feed LSPs, hover tooltips, and generated docs. Keep even when they restate the signature.
- **Docstrings that tooling reads** — Sphinx, pydoc, `help()`, OpenAPI/Swagger annotations, GraphQL descriptions, protobuf comments, JSON Schema `description`.
- **Type/shape declarations in comments** — JSDoc `@param`/`@returns`/`@typedef`, `# type:` comments, Flow, TS triple-slash directives.
- **Directives and pragmas** — `//nolint`, `# noqa`, `# pylint: disable`, `// eslint-disable`, `// @ts-ignore`, `#pragma`, `//go:build`, `// Deprecated:`, `// SAFETY:`, `// codegen: do not edit`, coverage/ignore markers. These are load-bearing to tools.
- **Licenses / copyright headers / SPDX.**
- **Why-comments** — rationale, tradeoff, rejected alternative, historical reason. "Ordered before X because Y initializes the pool." Applies to comments that predate this session. For comments added in this session, keep only what passes the allowed-comment test in `~/.claude/CLAUDE.md`.
- **External-constraint comments** — upstream bug workarounds, spec/RFC references, protocol quirks, API rate limits, browser/vendor quirks, links to issues or docs.
- **Non-obvious correctness notes** — lock ordering, invariants, thread-safety, overflow/precision, retry semantics, timing/ordering assumptions.
- **Dense-logic explanation** — bit twiddling, math-heavy code, hand-rolled parsers, state machines, dynamic programming, crypto, custom allocators. A one-line summary of *what* the block computes is legitimate here.
- **Regex explanation** — any non-trivial regex gets a plain-language description of what it matches, plus example inputs when they help.
- **`TODO` / `FIXME` / `HACK` / `XXX` / `NOTE`** — leave alone; these are tickets, not prose. (May flag stale ones, do not delete.)
- **Section dividers in genuinely long files** — if the codebase already uses them consistently, keep the convention.
- **Test comments naming the scenario** — "// regression: panics when slice empty" earns its place.

## Delete

- **Restatement** — `// increment counter` above `counter++`. `// loop over users` above `for user := range users`.
- **Signature echo on unexported/private functions** — `// getUser gets the user by ID` on a private `getUser(id)`.
- **Step narration** — `// Step 1: validate input`, `// Now we save to the database`, `// First, ...` / `// Then, ...` / `// Finally, ...` chains describing plain sequential code.
- **Tutorial voice** — comments teaching the language or standard library. `// defer runs at function exit`, `// useEffect runs after render`, `// this is a map from string to int`.
- **Structural labels for obvious blocks** — `// imports`, `// constants`, `// helper functions`, `// error handling`, `// return result`.
- **Ceremony on trivial assignments** — `// initialize empty slice`, `// set default timeout`.
- **Obvious guard narration** — `// check if nil`, `// handle error`, `// early return if not found`.
- **Commented-out code** — delete. Git has it. Exception: adjacent to a comment explaining why it is parked, or explicitly marked to keep.
- **Changelog comments** — `// added 2024-03-01 by mje`, `// modified to fix bug`. That is what blame is for.
- **Redundant inline trailers** — `x := 0 // zero`, `return nil // no error`.
- **Boilerplate doc stubs with no content** — `/** Constructor. */`, `// User struct`, empty `@param` with no description. Delete unless the language's linter requires the comment to exist.
- **Restating a well-named thing** — if the comment adds nothing the identifier already says, it goes.

## Judgment calls

- **Comment says the same as the code but the code is subtle** — keep. Test: could a competent reader mis-read the line at a glance? Then it earns the comment.
- **Comment is stale/wrong** — delete it and mention it in the report. A wrong comment is worse than none.
- **Half-useful comment** — trim to the useful clause rather than deleting whole. `// Parse the token. Must run before validate() because it populates claims.` → keep only the second sentence.
- **Public API doc on a tiny obvious function** — keep. Consumers see it in hover; it costs the reader nothing.
- **Repo already runs a doc-coverage linter** (`golint`, `pydocstyle`, `eslint jsdoc/require-jsdoc`, `missing-docstring`) — do not delete comments it requires. Check config before stripping.
- **Comment density is house style** — if surrounding untouched code is heavily commented and the user is only cleaning one file, match the file's neighbors rather than imposing a new standard. Say so in the report.

## Language notes

- **Go** — doc comments start with the identifier name and must stay on exported items. `// Package foo ...` stays.
- **Python** — module/class/public-function docstrings stay. Delete `# comment` narration inside bodies. Do not convert docstrings to comments or vice versa.
- **TS/JS** — JSDoc that supplies types where TS cannot infer them is load-bearing; do not strip. React: delete `// component renders X`, keep `// memo: parent re-renders on every keystroke`.
- **Rust** — `///` and `//!` stay. `//` narration in bodies goes. Keep `// SAFETY:` on every `unsafe` block — deleting these is a real regression.
- **SQL / YAML / Dockerfile / Terraform** — keep comments explaining a non-obvious flag, index choice, or ordering requirement; drop `# install deps` above `RUN apt-get install`.
- **C/C++** — keep `/* fallthrough */`, alignment/ABI notes, and anything the compiler or a static analyzer reads.

## Process

1. Read the target files fully before editing. Do not decomment from a grep.
2. Check for a doc-coverage linter config that mandates comments.
3. For each comment: keep / delete / trim, per the lists above. Default to **delete** for body narration, **keep** for anything on a public surface or explaining a constraint.
4. Apply edits — comments only.
5. Run the repo's build/lint/test if it is cheap and available. A decomment should be a no-op to behavior; a failure means something load-bearing was removed.
6. Report.

## Report

Terse. Count plus anything the user must look at.

```
decommented: 6 files, 84 comments removed, 9 kept, 3 trimmed
kept: all godoc on exported, 2 SAFETY blocks, regex explainer in parse.go:88
stale (deleted, verify): auth.go:41 said "retries 3x", code retries 5x
skipped: vendor/, generated pb.go
```

Do not list every deleted comment. The diff shows that.

## Never

- Delete a comment you do not understand. Understand it or keep it.
- Touch generated files, `vendor/`, `node_modules/`, or anything with a `do not edit` header.
- Change behavior. If a "comment" turns out to be a directive, it stays.
- Add comments. This skill only removes and trims.
