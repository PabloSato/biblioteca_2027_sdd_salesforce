#!/usr/bin/env bash
# Real deploy of what the task changed, with its tests, in a single trip to the org.
# If a test fails, Salesforce rolls back and nothing is saved.
# Deploys only the files of force-app created or changed in the working tree: with
# RunSpecifiedTests, Salesforce demands 75 % coverage of every class in the package.
# Tests:
#   - TestDataFactory changed, or Apex without any test of its own: all local tests.
#   - Otherwise: the new or changed test classes, plus <Class>Test of each changed class.
#   - No Apex at all: no tests.
set -euo pipefail

TARGET_ORG=biblioteca

cd "$(git rev-parse --show-toplevel)"

SOURCE_ARGS=()
TEST_ARGS=()
declare -A SEEN=()
FACTORY_CHANGED=0
APEX_CHANGED=0

add_source() {
  [ -z "${SEEN["src:$1"]:-}" ] || return 0
  SEEN["src:$1"]=1
  SOURCE_ARGS+=(--source-dir "$1")
}

add_test() {
  [ -z "${SEEN["test:$1"]:-}" ] || return 0
  SEEN["test:$1"]=1
  TEST_ARGS+=(--tests "$1")
}

while IFS= read -r -d '' entry; do
  status="${entry:0:2}"
  path="${entry:3}"
  # With -z, a rename is followed by the old path: skip it.
  case "$status" in *R* | *C*) IFS= read -r -d '' _ ;; esac

  # LWC and Aura are deployed as whole bundles.
  if [[ "$path" =~ ^(force-app/.*/(lwc|aura)/[^/]+)/ ]]; then
    [ ! -d "${BASH_REMATCH[1]}" ] || add_source "${BASH_REMATCH[1]}"
    continue
  fi
  case "$path" in */lwc/* | */aura/*) continue ;; esac
  [ -f "$path" ] || continue

  add_source "$path"

  file="${path##*/}"
  file="${file%-meta.xml}"
  case "$file" in
    TestDataFactory.cls) FACTORY_CHANGED=1 ;;
    *Test.cls) add_test "${file%.cls}" ;;
    *.cls | *.trigger)
      APEX_CHANGED=1
      name="${file%.*}"
      if [ -n "$(find force-app -name "${name}Test.cls")" ]; then
        add_test "${name}Test"
      fi
      ;;
  esac
done < <(git status --porcelain -z --untracked-files=all -- force-app)

if [ "${#SOURCE_ARGS[@]}" -eq 0 ]; then
  echo "No changes to deploy in force-app." >&2
  exit 1
fi

if [ "$FACTORY_CHANGED" -eq 1 ]; then
  LEVEL_ARGS=(--test-level RunLocalTests)
elif [ "${#TEST_ARGS[@]}" -gt 0 ]; then
  LEVEL_ARGS=(--test-level RunSpecifiedTests "${TEST_ARGS[@]}")
elif [ "$APEX_CHANGED" -eq 1 ]; then
  LEVEL_ARGS=(--test-level RunLocalTests)
else
  LEVEL_ARGS=(--test-level NoTestRun)
fi

echo "== REAL deploy on $TARGET_ORG: ${LEVEL_ARGS[*]} =="
printf '%s\n' "${SOURCE_ARGS[@]}" | grep -v '^--source-dir$'
exec sf project deploy start \
  "${SOURCE_ARGS[@]}" \
  --target-org "$TARGET_ORG" \
  "${LEVEL_ARGS[@]}" \
  --wait 30