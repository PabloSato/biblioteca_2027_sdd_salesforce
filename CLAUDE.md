# Library — Salesforce app

Personal app to manage a home library. Salesforce DX project; the org is `biblioteca` (Developer Edition, alias `biblioteca`).

## Environment (mandatory)

- You run inside a container as `workshop`: no sudo, do not install system packages or global tools.
- Internet goes only through a proxy with an allowlist. If something needs a new package or domain, stop and tell me; do not look for workarounds.
- No browsers and no Playwright. Anything in the Salesforce UI is done by me.
- Use `sf`, never `sfdx`.

## Project rules

- **Everything as metadata in git** (`force-app/`), including picklist values. If something cannot be done as metadata, stop and tell me: I do it by hand and it is recorded as an exception.
- **API names in English, labels in Spanish**: `Book__c` → "Libro". Never invent object, field or relationship names: if I have not given them, ask.
- **Never invent picklist values or names.** If I have not given them, ask once and wait.
- **Before creating metadata**, check `force-app/` for something equivalent. If it exists, ask whether to reuse, extend or create new, and stop until I answer.
- **Create metadata with the `sf` generators** (`sf apex generate class`, `sf apex generate trigger`…), never by hand: a class without its `-meta.xml` does not deploy.
- **Never present a dependency or impact analysis as complete.**
- The org has **no source tracking**: always deploy and retrieve with `--source-dir`, `--metadata` or `--manifest`.

## Commands

- Deploy: `sf project deploy start --source-dir force-app --target-org biblioteca`
- Retrieve: `sf project retrieve start --metadata <Type:Name> --target-org biblioteca`
- Lint gate (Code Analyzer on Apex, LWC and Flows): `scripts/gates/run-lint.sh`
- Test gate (Jest, plus a dry-run deploy that runs Apex tests against the local code and checks ≥ 90 % coverage per class): `scripts/gates/run-tests.sh`
- Apex tests against what is already deployed: `sf apex run test --target-org biblioteca --test-level RunLocalTests --code-coverage --result-format human --wait 10`
- Jest: `npm run test:unit` (coverage: `npm run test:unit:coverage`)
- ESLint (LWC): `npm run lint`
- Prettier: `npm run prettier:verify`

My full command cheat sheet is in `docs/command-sheet.md`. Read it only when you need it.

## Quality gates

- Every commit runs `.husky/pre-commit`: `force-app` fully staged, Prettier/ESLint/Jest on staged files, `run-lint.sh` and `run-tests.sh`. If one fails, there is no commit.
- **Never bypass the gates** (`--no-verify`, `HUSKY=0`, `core.hooksPath`) and never try to edit them. If a gate or a hook blocks you, report it to me; do not work around it.
- Stage everything under `force-app/` before asking to commit: the gates test the files on disk.

## Definition of done

1. `scripts/gates/run-lint.sh` green: Code Analyzer with no Critical or High violations.
2. `scripts/gates/run-tests.sh` green: Apex tests passing **in the org** against the local code, with coverage ≥ 90 % **per class**, and Jest passing if there is LWC. Write the failing test first, then the code.
3. Deploy to `biblioteca` with no errors.

Do not say something is done without pasting the output of those checks.
