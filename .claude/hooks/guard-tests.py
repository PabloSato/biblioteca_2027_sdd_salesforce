#!/usr/bin/env python3
"""PreToolUse hook for Edit/Write: only the test-writer subagent writes Apex tests, and the
test-writer writes nothing else. The mutation-tester subagent only writes its list of mutants.

Protected tests: force-app/**/classes/*Test.cls, TestDataFactory.cls and their -meta.xml.
Exit 2 blocks the tool call and shows stderr to Claude.
Any other exit code lets the call through, so every internal error exits 2 (fail closed).
"""
import json
import re
import sys

TEST_WRITER = "test-writer"
MUTATION_TESTER = "mutation-tester"
TEST_FILE = re.compile(
    r"(^|/)force-app/.*/classes/(\w*Test|TestDataFactory)\.cls(-meta\.xml)?$"
)
MUTANTS_FILE = re.compile(r"(^|/)\.mutation/mutants\.json$")


def main():
    data = json.load(sys.stdin)
    path = data["tool_input"]["file_path"]
    agent = data.get("agent_type")
    is_test = bool(TEST_FILE.search(path))

    if is_test and agent != TEST_WRITER:
        reason = f"{path} is a protected Apex test: only the test-writer subagent writes tests"
    elif agent == TEST_WRITER and not is_test:
        reason = f"test-writer only writes Apex tests, not {path}"
    elif agent == MUTATION_TESTER and not MUTANTS_FILE.search(path):
        reason = f"mutation-tester only writes .mutation/mutants.json, not {path}"
    else:
        return 0

    print(
        "BLOCKED by .claude/hooks/guard-tests.py: " + reason
        + ". Do not look for a workaround: tell the user what you needed and why.",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except BaseException as error:
        print(f"BLOCKED: guard-tests hook failed ({error!r}), failing closed.", file=sys.stderr)
        sys.exit(2)