# Task 10 — Prune the Apex tests to the "one case, one test" rules

Branch: feat/book-edition-service
Depends on: 01–09 (every test class of the branch exists and passes)
Next: 11
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Remove from every Apex test class the methods that are variants of another case, by
applying the five rules of § 1 `Existing tests to adjust`. Tests only: no production code,
no metadata, no new test methods, no stub.

## Context (spec slice)

Owner's request (2026-12-22): after tasks 04–09 the suite still holds methods that are not
separate cases under `.claude/rules/testing.md` § "One case, one test" and § "Do not test
the platform". The spec does not change: this task only removes tests. Owner decisions:

- The rules apply to **every** Apex test class, not only those of this branch.
- The whole task is `test-writer`'s. No implementation and no stub.
- Every remaining test must pass: in the red table all of them are "expected to pass".
- Coverage stays at 90 % or more per class. If removing a test lowers it below 90 %, the
  test stays and the report says so.
- `test-writer`'s report lists every removed method, its class and the rule that removes
  it, and the total of test methods before and after.
- Rule 1, "own update path" (owner, 2026-12-22): the uniqueness checks recompute the key
  on update and only recheck a record whose key changed. That counts as an own path, but
  only **one** update test stays per rule: the one that changes a record to a value already
  used and asserts the rejection (it proves both that the key is recomputed and that it is
  rechecked). The update tests "the key is recomputed / follows the change" and "changing
  to a free value saves" of that rule are removed.

### Facts from the production code

`test-writer` does not read production Apex, so the facts the rules depend on are given
here (checked by the planner against the code on 2026-12-22):

- **Same code on insert and update (no own update path):**
  - clearing `Book__c.Skip_Author_Guard__c` and `Edition__c.Skip_Copy_Guard__c`: the same
    statement runs on insert and update;
  - overwriting a manual `Unique_Key__c` / `Order_Key__c` / `Position_Key__c`: the key is
    computed by the same code on insert and update;
  - required name or title: the same code on insert and update.
- **Own update path:**
  - every uniqueness check (`RecordNameUniqueness`, `LocationHandler`,
    `BookListNumbering`, saga number in `BookHandler`, author pair in `BookAuthorHandler`,
    `BookEditionHandler`, ISBN in `EditionHandler`, `BookListItemHandler`,
    `BookListItemLinkHandler`, `BookListThreadItemHandler`): on update the record is
    checked only if its key / name changed (see the owner decision above);
  - `Book_Author__c.Replace_Default_Author__c`: on insert the flag removes VV.AA.; on update
    the flag is only cleared and nothing else happens (different code);
  - `Copy__c`: only an update that changes `Edition__c` deletes the emptied edition (a
    change of shelf does nothing).
- **Precedence decided by the code (the test stays under rule 3):**
  - `BookHandler`: a negative saga number is never checked as repeated; on delete, a book
    with editions gets only the editions message, never the lists one;
  - `EditionHandler`: a malformed ISBN is never checked as repeated (the format error is a
    declarative validation rule: also an Apex–validation-rule interaction, rule 4);
  - `BookListItemLinkHandler`: an item from another list is never checked as "same item"
    nor as a repeated pair;
  - `BookListThreadItemHandler`: an item from another list is never checked as repeated;
  - `BookListItemHandler.blockDeleteWithLinks`: an item linked on both sides gets one error
    (the B pass skips records that already have the A error);
  - `BookListNumbering`: an invalid number is never checked as repeated;
  - `UniverseTrigger`: a universe with sagas and books gets one combined message, not two;
  - `BookAuthorHandler.protectLastAuthor`: when VV.AA.'s link is among the deleted ones,
    only that link is rejected and the others are deleted.
- **No precedence (each rule adds its own error independently):**
  - `BookHandler` saga rules (number required, number without saga, own universe, negative);
  - `BookListPhase` order (`BookListNumbering`) and name (`LocationHandler`);
  - `BookListItem` phase of another list and lane of another list; position
    (`BookListNumbering`) and repeated book;
  - `BookListThreadItem` other list and order (`BookListNumbering`);
  - `BookListItemLink` missing A and missing B.
- **Declarative validation rules** (the only ones in `force-app/`, all on `Edition__c`):
  `ISBN_Format`, `Pages_Positive_Integer`, `Collection_Number_Requires_Collection`,
  `Collection_Number_Positive_Integer`.

## Work order

### 1. Tests — `test-writer`

No metadata, no stub, no new methods. Invoke `@agent-test-writer` with this task file path.
Before accepting the result, read every changed test file (Read tool, no deploy) and check
each removal against the rule its report gives. If it stops, or a remaining method fails:
STOP and report to the owner.

#### Existing tests to adjust (owner-approved exception in `test-writer.md`)

These rules apply to **every** Apex test class in `force-app/main/default/classes/`. The
only change allowed is removing **whole methods**. A helper or constant left unused after
the removals is removed too (only within the same class). No remaining method is edited.
Nothing is added.

- **Rule 1 — Insert and update of the same rule are one case.** The update test is
  removed, unless the code has its own path for the update (see Facts and the owner
  decision in Context: per uniqueness rule, only the "change to a value already used →
  rejected" update test stays). The rename-to-duplicate tests in the wiring classes are
  removed (the mechanism classes cover that update path). A case that can only happen on
  update and is not a variant of any insert case stays: an unchanged record is not
  rechecked, two records swap values in one update, a record keeps its own value with
  other casing, the update of `Replace_Default_Author__c` does nothing but clear it, moving
  a copy to another edition.
- **Rule 2 — Symmetric variants are one case** (the record as side A or as side B): one
  stays, the side A one; the side B one is removed. Two different fields checked by the
  same rule (phase and lane) are not sides: both stay. «A|B and B|A are the same pair» is
  its own rule, not a symmetric variant: it stays.
- **Rule 3 — Two rules broken at once:** the test is removed when each rule has its own
  test and there is no precedence (see Facts). It stays when the code decides which error
  wins.
- **Rule 4 — Declarative validation rules are not tested:** their tests are removed,
  except those that check how they interact with an Apex rule.
- **Rule 5 — The list delete cascade test stays:**
  `BookListTriggerTest.deletingListDeletesEverythingInside`.

Guards (they win over the rules):

- The one 200-record test of each trigger is never removed. If a rule would remove it,
  keep it and report it.
- A method a rule does not clearly hit stays. If you are unsure, keep it and list it under
  **Ambiguities**.

**Known applications.** The planner applied the rules to the classes below. Remove exactly
these methods; then apply the rules to every other method of every test class and remove
only what a rule clearly hits, reporting each one with its rule. If a method listed here
does not exist: STOP and report.

| Class                           | Method                                        | Rule                                                                                    |
| ------------------------------- | --------------------------------------------- | --------------------------------------------------------------------------------------- |
| `HouseTriggerTest`              | `renameToExistingNameFails`                   | 1 (rename in wiring class)                                                              |
| `CollectionTriggerTest`         | `renameToExistingNameFails`                   | 1                                                                                       |
| `SagaTriggerTest`               | `renameToExistingNameFails`                   | 1                                                                                       |
| `UniverseTriggerTest`           | `renameToExistingNameFails`                   | 1                                                                                       |
| `AuthorTriggerTest`             | `renameToExistingNameFails`                   | 1                                                                                       |
| `BookListTriggerTest`           | `renameToExistingNameIsRejected`              | 1                                                                                       |
| `BookListLaneTriggerTest`       | `renameToExistingNameIsRejected`              | 1                                                                                       |
| `BookListThreadTriggerTest`     | `renameToExistingNameIsRejected`              | 1                                                                                       |
| `BookListPhaseTriggerTest`      | `renameToExistingNameIsRejected`              | 1                                                                                       |
| `BookcaseTriggerTest`           | `renameToSiblingNameIsRejected`               | 1                                                                                       |
| `ShelfTriggerTest`              | `renameToSiblingNameIsRejected`               | 1                                                                                       |
| `LocationHandlerTest`           | `userValueIsOverwrittenOnUpdate`              | 1 (same code as `userValueIsOverwrittenOnInsert`)                                       |
| `LocationHandlerTest`           | `renameRecomputesKey`                         | 1 (key recomputed)                                                                      |
| `LocationHandlerTest`           | `renameToSiblingNameIsRejected`               | 1 (the rule's "value already used" update test is `moveToParentWithSameNameIsRejected`) |
| `LocationHandlerTest`           | `moveToParentWithoutSameNameSucceeds`         | 1 (change to a free value)                                                              |
| `BookTriggerTest`               | `uniqueKeyFollowsChanges`                     | 1 (key recomputed)                                                                      |
| `BookTriggerTest`               | `updateClearsSkipFlag`                        | 1 (same code as `insertWithSkipFlagSavesAndClearsFlag`)                                 |
| `BookTriggerTest`               | `severalBrokenRulesShowAllErrors`             | 3 (no precedence)                                                                       |
| `EditionTriggerTest`            | `updateClearsSkipFlag`                        | 1 (same code as `insertWithSkipFlagSavesAndClearsFlag`)                                 |
| `EditionTriggerTest`            | `validIsbnsSave`                              | 4 (`ISBN_Format`)                                                                       |
| `EditionTriggerTest`            | `malformedIsbnIsRejected`                     | 4 (`ISBN_Format`)                                                                       |
| `EditionTriggerTest`            | `pagesMustBePositiveInteger`                  | 4 (`Pages_Positive_Integer`)                                                            |
| `EditionTriggerTest`            | `collectionNumberWithoutCollectionIsRejected` | 4 (`Collection_Number_Requires_Collection`)                                             |
| `EditionTriggerTest`            | `collectionNumberMustBePositiveInteger`       | 4 (`Collection_Number_Positive_Integer`)                                                |
| `BookAuthorTriggerTest`         | `uniqueKeyRecomputedWhenAuthorChanges`        | 1 (key recomputed)                                                                      |
| `BookEditionTriggerTest`        | `changingBookToNewOneSucceeds`                | 1 (change to a free value)                                                              |
| `BookListItemTriggerTest`       | `changeBookToNewOneSucceeds`                  | 1 (change to a free value)                                                              |
| `BookListItemTriggerTest`       | `deletingItemLinkedAsBIsBlocked`              | 2 (`deletingItemLinkedAsAIsBlocked` stays)                                              |
| `BookListItemTriggerTest`       | `phaseAndLaneFromOtherListShowTogether`       | 3                                                                                       |
| `BookListItemTriggerTest`       | `invalidPositionAndRepeatedBookShowTogether`  | 3                                                                                       |
| `BookListItemLinkTriggerTest`   | `changeBToNewItemSucceeds`                    | 1 (change to a free value)                                                              |
| `BookListItemLinkTriggerTest`   | `missingBIsRejected`                          | 2 (`missingAIsRejected` stays)                                                          |
| `BookListItemLinkTriggerTest`   | `bFromOtherListIsRejected`                    | 2 (`aFromOtherListIsRejected` stays)                                                    |
| `BookListItemLinkTriggerTest`   | `bothMissingShowTogether`                     | 3                                                                                       |
| `BookListPhaseTriggerTest`      | `invalidOrderAndDuplicateNameShowTogether`    | 3                                                                                       |
| `BookListThreadItemTriggerTest` | `otherListAndInvalidOrderShowTogether`        | 3                                                                                       |

36 methods. These stay, although a rule seems to touch them (do not remove them):

| Class                           | Method                                                                                                                                                              | Why it stays                                              |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------- |
| `RecordNameUniquenessTest`      | `unchangedNameIsNotRecheckedEvenIfDuplicateExists`, `changedNameIsCheckedAgainstDatabase`, `renameOwnNameWithOtherCasingIsAllowed`, `swapNamesInOneUpdateIsAllowed` | own update path                                           |
| `LocationHandlerTest`           | `moveToParentWithSameNameIsRejected`, `renameChangingOnlyCaseOfItselfIsAllowed`                                                                                     | own update path                                           |
| `BookListNumberingTest`         | `unchangedKeyIsNotRechecked`, `changedNumberIsCheckedAgainstDatabase`                                                                                               | own update path                                           |
| `BookListNumberingTest`         | `invalidNumbersAreNotCheckedAsRepeated`                                                                                                                             | precedence                                                |
| `BookTriggerTest`               | `changingToTakenNumberIsRejected`                                                                                                                                   | own update path ("value already used")                    |
| `BookTriggerTest`               | `negativeNumberIsNotCheckedForDuplicates`, `bookWithEditionsAndListsShowsOnlyEditionsMessage`                                                                       | precedence                                                |
| `BookTriggerTest`               | `uniqueKeyIsAlwaysOverwritten`                                                                                                                                      | one method; insert and update inside it: not edited       |
| `EditionTriggerTest`            | `changingIsbnToTakenOneIsRejected`                                                                                                                                  | own update path                                           |
| `EditionTriggerTest`            | `malformedDuplicateIsbnShowsOnlyFormatError`                                                                                                                        | precedence and validation-rule interaction                |
| `EditionTriggerTest`            | `editionsWithoutIsbnAreAllowed`                                                                                                                                     | Apex rule (blank ISBN not checked), not a validation rule |
| `BookAuthorTriggerTest`         | `changingAuthorToOneAlreadyInBookIsRejected`, `updateClearsReplaceFlagAndKeepsLinks`                                                                                | own update path                                           |
| `BookAuthorTriggerTest`         | `deleteAllAuthorsIncludingDefaultRejectsOnlyDefault`                                                                                                                | precedence                                                |
| `BookAuthorTriggerTest`         | `manualUniqueKeyIsOverwritten`                                                                                                                                      | one method; insert and update inside it: not edited       |
| `BookEditionTriggerTest`        | `changingBookToOneAlreadyInEditionIsRejected`                                                                                                                       | own update path                                           |
| `BookListItemTriggerTest`       | `changeBookToOneAlreadyInListIsRejected`                                                                                                                            | own update path                                           |
| `BookListItemTriggerTest`       | `itemInSeveralLinksGetsOneError`                                                                                                                                    | precedence                                                |
| `BookListItemTriggerTest`       | `phaseFromOtherListIsRejected`, `laneFromOtherListIsRejected`                                                                                                       | two fields, not two sides                                 |
| `BookListItemLinkTriggerTest`   | `changeBToRepeatPairIsRejected`                                                                                                                                     | own update path                                           |
| `BookListItemLinkTriggerTest`   | `otherListWinsOverSameItem`                                                                                                                                         | precedence                                                |
| `BookListItemLinkTriggerTest`   | `reversedPairIsRejected`                                                                                                                                            | own rule (order does not matter)                          |
| `BookListThreadItemTriggerTest` | `otherListIsNotCheckedAsRepeated`                                                                                                                                   | precedence                                                |
| `UniverseTriggerTest`           | `deleteUniverseWithSagaAndBookShowsCombinedMessage`                                                                                                                 | precedence (combined message)                             |
| `BookListTriggerTest`           | `deletingListDeletesEverythingInside`                                                                                                                               | rule 5                                                    |
| `CopyTriggerTest`               | the tests that move a copy to another edition or change only its shelf                                                                                              | own update path                                           |

Classes the planner did not go through method by method: `BookServiceTest`,
`CopyTriggerTest`, `RoomTriggerTest`, `BookListNumberingTest` (beyond the lines above) and
the methods of the other classes not named in either table. Apply the rules to them.

#### Report (besides the usual sections of `test-writer.md`)

- A table of every removed method: class, method, rule (1–5) and, for rule 1 and 3, the
  test that keeps the case.
- The total of Apex test methods (all classes) before and after, and per class before →
  after for every class that changed.
- Under **Red**: every remaining method of the changed classes passed in `run-red.sh`.

### 2. Expected result at red

| Test                                      | At red           | Why                                                                  |
| ----------------------------------------- | ---------------- | -------------------------------------------------------------------- |
| every remaining method of a changed class | expected to pass | Only whole methods are removed; the production code does not change. |

Any failure is a STOP: report it to the owner.

### 3. Coverage (≥ 90 % per class)

`run-red.sh` does not measure coverage; only the pre-commit (`scripts/gates/run-tests.sh`,
full suite) does. Do it this way:

1. At commit, if the pre-commit reports one or more classes or triggers under 90 %, the
   commit does not happen. Do not bypass it.
2. For each class under 90 %, its test class is: `XTrigger` / `XHandler` →
   `XTriggerTest`; `RecordNameUniqueness`, `LocationHandler`, `BookListNumbering` → their
   `…Test`; `BookService` → `BookServiceTest`; `CopyHandler` / `CopyTrigger` →
   `CopyTriggerTest`.
3. Get the removed methods of that test class with `git diff -- <test file>` (read-only;
   announce it) and invoke `test-writer` again with this task file and that text: it puts
   back **every** method removed from that test class, unchanged (and the helpers they
   need), and nothing else. Then `run-red.sh`, deploy and commit again.
4. Those methods are listed in the final report as «se queda por cobertura», with the
   class and its coverage before they came back.

If a class is still under 90 % with all its removed methods back: STOP and report to the
owner (the drop does not come from this task).

### 4. No implementation

No production code, metadata, data or `TestDataFactory` changes.

### 5. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Only whole methods were removed (plus helpers and constants left unused), each one
      hit by a rule of § 1; the 36 known applications are all removed; no method of the
      "stay" table is removed; nothing was added or edited.
- [ ] Every trigger still has exactly one 200-record test, and
      `BookListTriggerTest.deletingListDeletesEverythingInside` exists.
- [ ] `test-writer`'s report lists every removed method with its class and rule, and the
      totals before and after.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-red.sh`: every test of the changed classes passes (read the
      `Test Results Summary`, not the exit code).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] The pre-commit (full suite) passes with coverage ≥ 90 % per class, following § 3 if
      a class falls under it.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Production code, triggers, metadata, data, `TestDataFactory`.
- New test methods or changes inside a remaining method.
- `docs/behaviour/` (task 11).
