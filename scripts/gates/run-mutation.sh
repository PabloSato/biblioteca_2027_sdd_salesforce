#!/usr/bin/env bash
# Mutation testing: validates every mutant of .git/mutation/mutants.json in ONE dry-run
# deploy and says which ones the Apex tests detect. Reads force-app, never changes it, and
# saves nothing in the org. If it is interrupted, run it again: it resumes the same deploy.
# Exit code is 0 when the result is valid, even with survivors; non-zero otherwise.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
exec python3 scripts/gates/mutation.py