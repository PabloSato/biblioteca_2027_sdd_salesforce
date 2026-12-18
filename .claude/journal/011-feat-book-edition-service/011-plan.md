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
- [ ] 03 — edition-insert-guard → tasks/03-edition-insert-guard.md <!-- depends on: 02 -->
- [ ] 04 — replace-default-author → tasks/04-replace-default-author.md <!-- depends on: 02 -->
- [ ] 05 — last-author-delete → tasks/05-last-author-delete.md <!-- depends on: 04 -->
- [ ] 06 — last-copy-delete → tasks/06-last-copy-delete.md <!-- depends on: 03 -->
- [ ] 07 — book-service → tasks/07-book-service.md <!-- depends on: 02, 03, 05 -->
- [ ] 08 — sample-data-reload → tasks/08-sample-data-reload.md <!-- depends on: 01–07 -->
- [ ] 09 — documentation → tasks/09-documentation.md <!-- always last; always present -->
