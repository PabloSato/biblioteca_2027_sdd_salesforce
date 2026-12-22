# Plan — 011 feat/book-edition-service

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

## Tasks

<!-- Ordered. Each line links its self-contained work order in tasks/.
     Tick [ ] -> [x] ONLY when the task is truly complete (Gate B approved AND, if
     required, owner-verified). "Waiting for feedback" is not complete: the box stays [ ]
     and status.md carries On review. -->

- [x] 01 — author-code → tasks/01-author-code.md
- [x] 02 — book-insert-guard → tasks/02-book-insert-guard.md <!-- depends on: 01 -->
- [x] 03 — edition-insert-guard → tasks/03-edition-insert-guard.md <!-- depends on: 02 -->
- [x] 04 — trim-existing-tests → tasks/04-trim-existing-tests.md <!-- depends on: 03 -->
- [x] 05 — replace-default-author → tasks/05-replace-default-author.md <!-- depends on: 02, 04 -->
- [x] 06 — last-author-delete → tasks/06-last-author-delete.md <!-- depends on: 05 -->
- [x] 07 — last-copy-delete → tasks/07-last-copy-delete.md <!-- depends on: 03, 04 -->
- [x] 08 — book-service → tasks/08-book-service.md <!-- depends on: 02, 03, 06, 07 -->
- [x] 09 — sample-data-reload → tasks/09-sample-data-reload.md <!-- depends on: 01–08 -->
- [x] 10 — prune-tests → tasks/10-prune-tests.md <!-- depends on: 01–09 -->
- [ ] 11 — documentation → tasks/11-documentation.md <!-- always last; always present -->
