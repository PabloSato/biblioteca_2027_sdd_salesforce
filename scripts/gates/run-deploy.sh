#!/usr/bin/env bash
# Real deploy of force-app with the task's tests, in a single trip to the org.
# If a test fails, Salesforce rolls back and nothing is saved.
# Tests, according to what changed in the working tree:
#   - TestDataFactory, or Apex without any new or changed test: all local tests.
#   - New or changed test classes: only those.
#   - No Apex at all: no tests.
set -euo pipefail

TARGET_ORG=biblioteca

cd "$(git rev-parse --show-toplevel)"

TEST_CLASSES=()
CHANGED=0
FACTORY_CHANGED=0
APEX_CHANGED=0

while IFS= read -r line; do
  CHANGED=1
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
    force-app/*.cls | force-app/*.trigger) APEX_CHANGED=1 ;;
  esac
done < <(git status --porcelain --untracked-files=all -- force-app)

if [ "$CHANGED" -eq 0 ]; then
  echo "No changes in force-app: nothing to deploy." >&2
  exit 1
fi

if [ "$FACTORY_CHANGED" -eq 1 ]; then
  TEST_ARGS=(--test-level RunLocalTests)
elif [ "${#TEST_CLASSES[@]}" -gt 0 ]; then
  TEST_ARGS=(--test-level RunSpecifiedTests)
  for class in "${TEST_CLASSES[@]}"; do
    TEST_ARGS+=(--tests "$class")
  done
elif [ "$APEX_CHANGED" -eq 1 ]; then
  TEST_ARGS=(--test-level RunLocalTests)
else
  TEST_ARGS=(--test-level NoTestRun)
fi

echo "== REAL deploy on $TARGET_ORG: ${TEST_ARGS[*]} =="
exec sf project deploy start \
  --source-dir force-app \
  --target-org "$TARGET_ORG" \
  "${TEST_ARGS[@]}" \
  --wait 30