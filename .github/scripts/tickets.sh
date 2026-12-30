#!/usr/bin/env bash
# Trae las issues abiertas de GitHub a .github/tickets/ de la rama actual
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

git fetch -q origin +tickets:refs/remotes/origin/tickets
git restore --source=origin/tickets --worktree -- .github/tickets

# Solo se quedan en local las abiertas. El estado va en la línea 3, que escribe el workflow
for file in .github/tickets/*.md; do
  if [[ "$(sed -n 3p "$file")" == "- Estado: CLOSED" ]]; then
    rm "$file"
  else
    head -n1 "$file"
  fi
done