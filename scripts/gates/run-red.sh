#!/usr/bin/env bash
# Red check for test-writer: runs only the Apex test classes created or changed in the
# working tree (all local tests if TestDataFactory changed), via a dry-run deploy.
# No coverage check: at red it never passes. Nothing is saved in the org.
# Exit code is the deploy's: non-zero when tests fail, which is expected at red.
set -euo pipefail

TARGET_ORG=biblioteca

cd "$(git rev-parse --show-toplevel)"

TEST_CLASSES=()
FACTORY_CHANGED=0

while IFS= read -r line; do
  status="${line:0:2}"
  path="${line:3}"
  path="${path##* -> }"
  case "$status" in *D*) continue ;; esac
  case "$path" in
    force-app/*/classes/TestDataFactory.cls) FACTORY_CHANGED=1 ;;
    force-app/*/classes/*Test.cls)
      name="${path##*/}"
      TEST_CLASSES+=("${name%.cls}")
      ;;
  esac
done < <(git status --porcelain --untracked-files=all -- force-app)

if [ "$FACTORY_CHANGED" -eq 1 ]; then
  echo "== TestDataFactory changed: running all local tests on $TARGET_ORG =="
  exec sf project deploy start \
    --source-dir force-app \
    --target-org "$TARGET_ORG" \
    --dry-run \
    --test-level RunLocalTests \
    --wait 30
fi

if [ "${#TEST_CLASSES[@]}" -eq 0 ]; then
  echo "No new or changed Apex test classes in force-app: nothing to run." >&2
  exit 1
fi

TEST_ARGS=()
for class in "${TEST_CLASSES[@]}"; do
  TEST_ARGS+=(--tests "$class")
done

echo "== Dry-run deploy + red check on $TARGET_ORG: ${TEST_CLASSES[*]} =="
exec sf project deploy start \
  --source-dir force-app \
  --target-org "$TARGET_ORG" \
  --dry-run \
  --test-level RunSpecifiedTests \
  "${TEST_ARGS[@]}" \
  --wait 30