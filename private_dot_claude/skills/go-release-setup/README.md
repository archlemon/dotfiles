# go-release-setup skill

Applies the `go-release-template` release setup onto an **existing** Go repo,
adapting to its module path, package layout, binary name, and Go version instead
of clobbering the user's code.

## Layout

- `SKILL.md` — frontmatter + the apply procedure the agent follows.
- `assets/` — verbatim copies of the template's shipped files:
  - `ci.yaml`, `release.yaml` → `.github/workflows/`
  - `Makefile`, `Dockerfile`
  - `gitignore` (`/bin/`, `/dist/`)

## Refreshing assets

`assets/` mirror the `go-release-template` repo. When the template changes:

```sh
tpl=/path/to/go-release-template
cp "$tpl"/.github/workflows/ci.yaml       assets/ci.yaml
cp "$tpl"/.github/workflows/release.yaml  assets/release.yaml
cp "$tpl"/Makefile                        assets/Makefile
cp "$tpl"/Dockerfile                      assets/Dockerfile
```
