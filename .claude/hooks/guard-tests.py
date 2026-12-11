#!/usr/bin/env python3
"""PreToolUse hook for Edit/Write: only the test-writer subagent writes Apex tests,
and the test-writer writes nothing else.

Protected tests: force-app/**/classes/*Test.cls, TestDataFactory.cls and their -meta.xml.
Exit 2 blocks the tool call and shows stderr to Claude.
Any other exit code lets the call through, so every internal error exits 2 (fail closed).
"""
import json
import re
import sys

TEST_WRITER = "test-writer"
TEST_FILE = re.compile(
    r"(^|/)force-app/.*/classes/(\w*Test|TestDataFactory)\.cls(-meta\.xml)?$"
)


def main():
    data = json.load(sys.stdin)
    path = data["tool_input"]["file_path"]
    is_test = bool(TEST_FILE.search(path))
    is_test_writer = data.get("agent_type") == TEST_WRITER

    if is_test and not is_test_writer:
        reason = f"{path} is a protected Apex test: only the test-writer subagent writes tests"
    elif is_test_writer and not is_test:
        reason = f"test-writer only writes Apex tests, not {path}"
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