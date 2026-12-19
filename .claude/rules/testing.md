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
- **Bulk: one test of 200 records per trigger**, as a guard against governor limits. Logic
  inside one load (e.g. "the first record wins") is tested with 2–3 records, not 200.
- **One case, one test.** No variants of the same case (deleting after removing the children
  vs. after moving them is the same case: "no children, delete succeeds").
- **Do not test the platform.** No tests for what Salesforce does by itself (trimming `Name`,
  required lookups, native Restrict, field types). Test only what the project's code decides.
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
