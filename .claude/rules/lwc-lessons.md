---
paths:
  - "**/lwc/**"
---

# LWC lessons

Durable lessons on Lightning Web Components, moved from `status.md` (branch 019). Full
detail lives in each branch's `NNN-decisions.md`.

## Controls and styles

- Use native HTML controls. No `--slds-c-*` styling hooks and no CSS over the inside of
  base components: SLDS 2 does not support them — owner decision, branch 019.
- Colors live only in the `libraryTheme` module (`--library-color-*`). A component uses
  them with `@import 'c/libraryTheme';` at the top of its CSS — branch 019.
- In Jest, `jest.config.js` already maps `c/libraryTheme` to its `.css`, because the
  `sfdx-lwc-jest` resolver only tries `ts`, `js` and `html` for `c/`. No extra mapping per
  component — branch 019.
