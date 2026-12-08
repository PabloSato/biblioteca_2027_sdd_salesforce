#!/usr/bin/env bash
# Gate: force-app must have no unstaged or untracked changes,
# so the other gates test exactly what is being committed.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

status="$(git status --porcelain --untracked-files=all -- force-app)"
dirty="$(printf '%s\n' "$status" | grep -v '^. ' || true)"

if [ -n "$dirty" ]; then
  echo "force-app has changes that are not staged. Stage or discard them before committing:" >&2
  echo "$dirty" >&2
  exit 1
fi