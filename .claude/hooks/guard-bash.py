#!/usr/bin/env python3
"""PreToolUse hook for Bash: blocks commands that bypass the quality gates.

Exit 2 blocks the tool call and shows stderr to Claude.
Any other exit code lets the call through, so every internal error exits 2 (fail closed).
"""
import json
import re
import sys

PROTECTED = [
    "code-analyzer.yml",
    "eslint.config.js",
    ".husky",
    "scripts/gates",
    ".claude/hooks",
    ".claude/settings",
]

# Running a gate script on its own is allowed, so the agent can check its work.
GATE_RUN = re.compile(r"^\s*(\./)?scripts/gates/[\w-]+\.sh\s*$")
# Apex tests: guard-tests.py protects them from Edit/Write; nobody touches them through the shell.
TEST_NAME = re.compile(r"\b(\w*Test|TestDataFactory)\b")

RULES = [
    (re.compile(r"--no-verify"), "skipping git hooks (--no-verify)"),
    (re.compile(r"\bgit\b[^;&|]*\bcommit\b[^;&|]*\s-[a-zA-Z]*n"), "skipping git hooks (git commit -n)"),
    (re.compile(r"\bHUSKY\s*="), "disabling husky (HUSKY=)"),
    (re.compile(r"core\.hooksPath", re.IGNORECASE), "changing the git hooks path (core.hooksPath)"),
    (re.compile(r"\b(ba|z|da)?sh\s+-[a-zA-Z]*c\b"), "indirect execution (sh -c)"),
    (re.compile(r"\beval\b"), "indirect execution (eval)"),
]


def main():
    data = json.load(sys.stdin)
    if data.get("tool_name") != "Bash":
        return 0
    command = data["tool_input"]["command"]

    reasons = [message for pattern, message in RULES if pattern.search(command)]
    if not GATE_RUN.match(command):
        hits = [path for path in PROTECTED if path in command]
        if hits:
            reasons.append("touching protected gate files through the shell: " + ", ".join(hits))
        tests = sorted(set(TEST_NAME.findall(command)))
        if tests:
            reasons.append("touching protected Apex tests through the shell: " + ", ".join(tests))

    if reasons:
        print(
            "BLOCKED by .claude/hooks/guard-bash.py: " + "; ".join(reasons)
            + ". Do not look for a workaround: tell the user what you needed and why.",
            file=sys.stderr,
        )
        return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except BaseException as error:
        print(f"BLOCKED: guard-bash hook failed ({error!r}), failing closed.", file=sys.stderr)
        sys.exit(2)