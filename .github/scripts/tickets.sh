#!/usr/bin/env bash
# Trae las issues de GitHub a .github/tickets/ de la rama actual
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

git fetch -q origin +tickets:refs/remotes/origin/tickets
git restore --source=origin/tickets --worktree -- .github/tickets

head -qn1 .github/tickets/*.md