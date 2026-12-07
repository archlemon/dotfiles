---
name: go-release-setup
description: >
  Add Go release automation (GitHub Actions CI + tag-driven release,
  cross-compiled binaries, checksums, generated notes, optional multi-arch
  GHCR Docker image, Makefile, version stamping) to an EXISTING Go repo.
  Adapts to the repo's module path, package layout, and binary name; never
  overwrites app code. Trigger: "add go release setup", "set up releases for
  this go project", "apply go-release-template", "/go-release-setup".
---

Graft the `go-release-template` release setup onto an **existing** Go repo.
Adapt to the repo's real module path, package layout, binary name, and Go
version — never overwrite the user's application code.

Bundled source of truth: `assets/` in this skill dir. Copy those into the target
repo, editing only the documented substitution points. Do not paste file bodies
from memory; read them from `assets/`.

## What gets installed (target repo)

- `.github/workflows/ci.yaml` — `go vet`, `go test -race`, optional docker build
- `.github/workflows/release.yaml` — tag `v*` → tests, cross-compile 5 platforms,
  tar.gz/zip archives, `checksums.txt`, GitHub release with generated notes,
  optional multi-arch GHCR image
- `Makefile` — `build test lint docker-build release`
- `Dockerfile` — only if the project ships an image
- version stamping wired into the project's actual main package
- `/bin/` + `/dist/` appended to `.gitignore`

## Substitution points (the only edits to assets)

These are the same "change together" knobs the template documents:

- **`MAIN_PACKAGE` / `MAIN`** — main-package path: `.` (root) or `./cmd/<name>`.
  Appears in `release.yaml` (`env.MAIN_PACKAGE`), `Makefile` (`MAIN ?=`), and
  `Dockerfile` (`ARG MAIN_PACKAGE`). Set all three the same.
- **`GO_VERSION`** — from the repo's `go.mod` `go X.Y`. Appears in both workflow
  `env.GO_VERSION` and the `Dockerfile` `golang:X.Y-alpine` base.
- **`NAME`** — binary name = last segment of the module path (Makefile `NAME ?=`
  auto-derives from dir; only pin if dir name differs from the wanted binary).
- **Docker on/off** — if the project ships no image, delete the `Dockerfile` and
  the `docker:` job from **both** workflows.

## Procedure

### 1. Preconditions
- `go.mod` must exist in cwd. If not: stop, tell the user to `go mod init` first.
- Must be a git repo (`git rev-parse --is-inside-work-tree`). If not, warn but
  may proceed (workflows are inert until pushed to GitHub).

### 2. Detect repo shape (read-only)
- Module path: `module` line in `go.mod`. Binary name = last path segment.
- Go version: `go X.Y` line in `go.mod` → `GO_VERSION` and Docker base. Keep the
  repo's declared version; do not downgrade to the template's 1.26.
- Main package: find `package main` with a `func main`.
  `grep -rl 'func main' --include='*.go'`. If in repo root → `MAIN_PACKAGE=.`.
  If under `cmd/<x>/` → `MAIN_PACKAGE=./cmd/<x>`. If multiple mains, ask which
  one the release builds.
- Owner/repo: `git remote get-url origin` (for GHCR path `ghcr.io/<owner>/<repo>`
  and the release URL). No remote → note it; workflows work once a remote exists.

### 3. Ask about Docker (once)
Does this project ship a container image?
- **Yes** → include `Dockerfile` + keep `docker:` jobs.
- **No** → omit `Dockerfile`, strip the `docker:` job from both workflows.

Skip the question if the user already stated it.

### 4. Wire version stamping (never overwrite app code)
Version is stamped via `-ldflags "-X main.version=..."`; the main package needs a
package-level `var version = "dev"`.
- If the main file already declares a package-level `version` var → leave it.
- Else add, via a targeted Edit matching existing style:
  ```go
  // version is stamped at build time via -ldflags "-X main.version=...".
  var version = "dev"
  ```
  Place it near the top of the main file. Show the diff. Do **not** replace the
  file or add flag-parsing logic the user didn't ask for.

### 5. Copy + adapt assets
For each, apply the substitutions from §"Substitution points":
- `assets/ci.yaml`      → `.github/workflows/ci.yaml`
- `assets/release.yaml` → `.github/workflows/release.yaml`
- `assets/Makefile`     → `Makefile`
- `assets/Dockerfile`   → `Dockerfile`   (docker=yes only)
- `assets/gitignore`    → append `/bin/` and `/dist/` to `.gitignore`
  (create if missing; never duplicate an existing line).

### 6. Conflict rule — never silently overwrite
For every target path that already exists and differs from what you'd write:
- **Workflows** (`ci.yaml`/`release.yaml`): usually new; if present, show the
  diff and ask before replacing.
- **Makefile**: if one exists, do not clobber. Offer to merge the
  `build/test/lint/docker-build/release` targets into it, or write
  `Makefile.release` and tell the user. Watch for target-name collisions.
- **Dockerfile**: if one exists, show the diff and ask; do not overwrite.
- **.gitignore**: append only the missing lines.
Prefer writing alongside (`<file>.new`) + reporting over overwriting when unsure.

### 7. Verify + summarize
Run the checks in §Verification that the environment allows, then summarize:
files added/changed, the resolved `MAIN_PACKAGE`/`GO_VERSION`/binary name,
docker on/off, and the next step:
```
make release      # or: git tag vX.Y.Z && git push origin vX.Y.Z
```

## Verification

Run what the environment supports (skip missing tools, report which ran):
- `go vet ./...` — passes.
- `go build -ldflags "-X main.version=v9.9.9" -o /tmp/gr_check <MAIN_PACKAGE>`
  then `/tmp/gr_check -version` (if the main parses a `-version` flag) or
  inspect the binary — version stamping works.
- Workflows parse: `actionlint` or `yamllint` if available. Confirm the `docker:`
  job is present iff Docker=yes.
- `make build test` run; `make help` lists targets.
- docker=yes: `docker build .` (or dry-parse the Dockerfile if no daemon).
- Re-invoking on the same repo triggers the conflict rule (no silent overwrite).

## Maintenance

`assets/` are verbatim copies of the `go-release-template` repo files. If that
template changes, refresh them:
`cp <template>/.github/workflows/*.yaml <template>/Makefile <template>/Dockerfile assets/`.
