---
paths:
  - "data/**"
  - "scripts/sample-data.js"
---

# Data lessons

Durable lessons on seed and sample data, moved from `status.md` (branches 001–010). Full
detail lives in each branch's `NNN-decisions.md`.

- Seed data (e.g. «VV.AA.») lives in `data/seed/`, loaded with `sf data import tree` with
  owner approval; sample data goes to `data/sample/`, never mixed — owner decision.
- Sample data is temporary test data (load → test → clean): no collision pre-checks —
  owner. `data/sample/loaded-ids.json` is git-ignored.
- `node scripts/sample-data.js load` / `clean` take more than 2 minutes: run them in the
  background.
- `sf data import tree --plan` loses the Ids already created when a later file fails
  (plugin-data 5.1.32): `scripts/sample-data.js` imports one object per `--files` call and
  resolves the `@Ref` itself — owner-approved (branch 010).
