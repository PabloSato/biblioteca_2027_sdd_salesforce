#!/usr/bin/env bash
# Gate: Jest tests for LWC, and Apex tests with per-class coverage.
# Apex tests run in the org against the local code via a dry-run deploy: nothing is saved.
# Fails (non-zero exit) on any failing test or any Apex class below MIN_COVERAGE.
set -euo pipefail

MIN_COVERAGE=90
TARGET_ORG=biblioteca

cd "$(git rev-parse --show-toplevel)"

# 1. Jest, only if there are LWC tests
if [ -n "$(find force-app -path '*/lwc/*/__tests__/*' -name '*.test.js')" ]; then
  echo "== Jest =="
  npm run test:unit
else
  echo "== Jest: no LWC tests, skipped =="
fi

# 2. Dry-run deploy + Apex tests, only if there is deployable metadata
if [ -z "$(find force-app -name '*-meta.xml')" ]; then
  echo "== Apex: no metadata in force-app, skipped =="
  exit 0
fi

RESULTS_DIR="$(mktemp -d)"
trap 'rm -rf "$RESULTS_DIR"' EXIT

echo "== Dry-run deploy + Apex tests on $TARGET_ORG =="
sf project deploy start \
  --source-dir force-app \
  --target-org "$TARGET_ORG" \
  --dry-run \
  --test-level RunLocalTests \
  --coverage-formatters json-summary \
  --results-dir "$RESULTS_DIR" \
  --wait 30

# 3. Per-class coverage, only if there is Apex code
if [ -n "$(find force-app \( -name '*.cls' -o -name '*.trigger' \))" ]; then
  echo "== Apex coverage (min ${MIN_COVERAGE}% per class) =="
  node -e '
    const fs = require("fs");
    const summary = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const min = Number(process.argv[2]);
    const low = Object.entries(summary)
      .filter(([name, data]) => name !== "total" && data.lines.pct < min);
    for (const [name, data] of low) {
      console.error(`Coverage ${data.lines.pct}% < ${min}% in ${name.replace(/^no-map\//, "")}`);
    }
    if (low.length === 0) console.log("All Apex classes meet the minimum coverage.");
    process.exit(low.length ? 1 : 0);
  ' "$RESULTS_DIR/coverage/coverage-summary.json" "$MIN_COVERAGE"
fi