#!/usr/bin/env bash
# Gate: static analysis of Apex, LWC and Flows with Salesforce Code Analyzer.
# Fails (non-zero exit) on any Critical or High violation.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

sf code-analyzer run \
 --rule-selector Recommended \
 --target force-app \
 --severity-threshold 2 \
 --view table