---
paths:
  - "**/*.cls"
  - "**/*.trigger"
  - "**/lwc/**"
---

# Testing — TDD, red-green

- **Red-green-refactor is mandatory for logic:** write the failing test first, then the
  minimum code to make it pass, then refactor. Applies to Apex classes, triggers and any
  LWC JavaScript that transforms data or decides behaviour.
- **Test by value and risk.** Deep tests where bugs actually live: Apex logic, triggers,
  edge cases, error paths. Triggers are tested in bulk (200 records), not only with one.
  Shallow smoke tests for purely presentational LWC with no logic — just "it renders
  without errors".
- **Assertion quality matters more than the number.** No tests that pass no matter what;
  no test whose only check is that something exists. Coverage guarantees quantity; good
  assertions guarantee value. Both are required.
- **Apex tests only run in the org.** `scripts/gates/run-tests.sh` runs them with a dry-run
  deploy to `biblioteca` against the local code, without saving anything.
- **Coverage gate: ≥ 90 % PER CLASS, enforced — it blocks the commit.** Not a global
  average: one untested class cannot hide behind well-tested ones. Salesforce itself only
  requires 75 % in production; this gate is stricter on purpose. Trivial code gets a cheap
  test to satisfy it — an accepted trade for the safety net.
- **Jest must pass** for every LWC touched.
- **A task is not done until its test exists and passes.**
- **Apex tests are written only by the `test-writer` subagent**, before the implementation,
  when the task assigns them. A hook (`.claude/hooks/guard-tests.py`) blocks everyone else
  from editing them, and `guard-bash.py` blocks them through the shell.
- **Naming:** every Apex test class ends in `Test` (`BookTriggerHandlerTest`); the test data
  factory is `TestDataFactory`. A test with another name is not protected: never create one.
- **If a test looks wrong, stop and tell the owner.** Never work around it, never weaken it.
