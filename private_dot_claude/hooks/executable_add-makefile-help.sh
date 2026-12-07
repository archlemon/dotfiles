#!/usr/bin/env bash
# PostToolUse(Write) hook: when a new Makefile is created, append a self-documenting
# `help` target that lists all targets annotated with `## comment`.
set -u

f=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty')
[ -n "$f" ] || exit 0

case "$(basename "$f")" in
  Makefile|makefile|GNUmakefile) ;;
  *) exit 0 ;;
esac

[ -f "$f" ] || exit 0

# Skip if a help target already exists
grep -qE '^help[[:space:]]*:' "$f" && exit 0

cat >> "$f" <<'EOF'

.PHONY: help
help: ## Show this help
	@grep -hE '^[a-zA-Z0-9_.-]+:.*?## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'
EOF

echo '{"systemMessage": "Added help target to '"$(basename "$f")"'"}'
