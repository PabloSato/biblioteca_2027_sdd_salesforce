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
  edge cases, error paths. Shallow smoke tests for purely presentational LWC with no
  logic — just "it renders without errors".
- **Shared logic is tested once.** A mechanism used by several objects (e.g.
  `RecordNameUniqueness`, `LocationHandler`) is tested in depth only in its own test class.
  Each object that uses it gets only wiring tests: one case per behaviour it inherits
  (e.g. one duplicate rejected, one blank name rejected), not the mechanism's edge cases again.
  A rename that creates a duplicate is the mechanism's update path, not a wiring test.
- **Bulk: one test of 200 records per trigger**, as a guard against governor limits. Logic
  inside one load (e.g. "the first record wins") is tested with 2–3 records, not 200.
- **One case, one test.** No variants of the same case (deleting after removing the children
  vs. after moving them is the same case: "no children, delete succeeds"). In particular:
  - Insert and update of the same rule are one case. The update gets its own test only when
    the code has its own update path (e.g. the key is recalculated when the parent changes).
  - Uniqueness rules: only one update test stays, "change to a value already used →
    rejected". No update tests for "key recalculated" or "change to a free value" — owner
    (branch 011).
  - Symmetric variants (the record as side A or as side B) are one case.
  - Two rules broken at once get no test when each rule has its own. They get one only when
    the code decides which error wins (precedence), because that is a decision of ours.
- **Do not test the platform.** No tests for what Salesforce does by itself (trimming `Name`,
  required lookups, native Restrict, field types, declarative validation rules). Test only
  what the project's code decides. A declarative validation rule gets a test only when our
  Apex interacts with it (e.g. which error shows when it and an Apex rule both fail).
- **Assertion quality matters more than the number.** No tests that pass no matter what;
  no test whose only check is that something exists. Coverage guarantees quantity; good
  assertions guarantee value. Both are required.
- **Negative guards may pass at red.** A test that checks something does NOT happen (e.g. a
  record is not rejected) can pass before the implementation exists; it is accepted when it
  catches a plausible wrong implementation — owner (branch 011).
- **Apex tests only run in the org**, with a dry-run deploy to `biblioteca` against the local
  code, without saving anything: `scripts/gates/run-red.sh` for the task's tests,
  `scripts/gates/run-tests.sh` (pre-commit) for the full suite.
- **`run-red.sh` can exit 1 with `Status: Failed` while all its tests pass**: the dry-run
  lists org coverage warnings below 75 % for classes whose tests did not run. Read the
  `Test Results Summary` (Passing / Failing), not the exit code. Never launch it twice in a
  row: the runs queue behind each other in the org (branch 011).
- **Coverage gate: 90 % or more per class, enforced — it blocks the commit.** Not a global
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
