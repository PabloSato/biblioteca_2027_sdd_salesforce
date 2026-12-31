# Plan — 027 fix/isbn-form-and-duplicate-titles

Status: In progress

<!-- Pick exactly one: In definition | In progress | On review | Complete -->

## Tasks

<!-- Ordered. Each line links its self-contained work order in tasks/.
     Tick [ ] -> [x] ONLY when the task is truly complete (Gate B approved). -->

- [x] 01 — new-book-reset → tasks/01-new-book-reset.md
- [x] 02 — new-edition-reset → tasks/02-new-edition-reset.md <!-- depends on: 01 -->
- [x] 03 — duplicate-titles → tasks/03-duplicate-titles.md
- [x] 04 — text-normalizer-tests → tasks/04-text-normalizer-tests.md
- [ ] 05 — remove-repeated-tests → tasks/05-remove-repeated-tests.md
- [ ] 06 — review → tasks/06-review.md <!-- depends on: 01, 02, 03, 04, 05 -->
- [ ] 07 — mutation → tasks/07-mutation.md <!-- depends on: 06 -->
- [ ] 08 — documentation → tasks/08-documentation.md <!-- always last; always present -->
