# Plan — 008 feat/app-navigation

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

## Tasks

<!-- Ordered. Each line links its self-contained work order in tasks/.
     Tick [ ] -> [x] ONLY when the task is truly complete (Gate B approved AND, if
     required, owner-verified). "Waiting for feedback" is not complete: the box stays [ ]
     and status.md carries On review. -->

- [x] 01 — remove-list-tabs → tasks/01-remove-list-tabs.md
- [x] 02 — library-app → tasks/02-library-app.md <!-- depends on: 01 -->
- [ ] 03 — book-record-page → tasks/03-book-record-page.md
- [ ] 04 — edition-cover-page → tasks/04-edition-cover-page.md
- [ ] 05 — documentation → tasks/05-documentation.md <!-- always last; always present -->

## Notes

- No Apex in this branch: no task assigns tests to `test-writer`.
- Page layouts: the spec states every layout already has the required related lists and
  that no column or order changes — no task touches layouts.
- No `On review` in this branch (owner decision): verification is deploy + gates (+ retrieve
  checks written in each task).
