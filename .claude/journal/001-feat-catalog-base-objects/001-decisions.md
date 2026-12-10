# Journal 001 — feat/catalog-base-objects — Decisions

Branch: feat/catalog-base-objects

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-10 — Task 01: GVS XML generated from the task tables

Decision: The four `*.globalValueSet-meta.xml` files were produced by a throwaway script
(scratchpad, not committed) that parses the value tables of `tasks/01-global-value-sets.md`
and writes standard GlobalValueSet XML (UTF-8, `sorted=false`, defaults only on
`Language.Spanish` and `ReadingStatus.Pending`).
Why: avoid transcription errors in the 117 `Tag` values; no `sf` generator exists for GVS.
Alternatives rejected: typing the 117 values by hand.
Files touched: force-app/main/default/globalValueSets/{EditionType,Tag,Language,ReadingStatus}.globalValueSet-meta.xml

### 2026-12-10 — Task 01: `__gvs` suffix in deploy warnings is not the API name

Decision: Keep the GVS API names without suffix (`EditionType`, `Tag`, `Language`,
`ReadingStatus`). The dry-run and the real deploy (API v68.0) print warnings like
`GlobalValueSet, EditionType__gvs, returned from org, but not found in the local project`,
but `sf org list metadata --metadata-type GlobalValueSet` shows `fullName` = `EditionType`
etc., and retrieve by `GlobalValueSet:<Name>` works. The warnings are harmless noise.
Why: verified in the org after deploy (owner approved the deploy to check it).
Alternatives rejected: renaming files to `<Name>__gvs` — not the real API name.
Files touched: none.

### 2026-12-10 — Task 01: retrieve-for-verification command — `--output-dir` fails outside the project

Decision: To retrieve metadata into the scratchpad for verification, use
`sf project retrieve start --metadata <Type:Name> ... --target-org biblioteca --target-metadata-dir <scratchpad>/<dir> --unzip`
(metadata format; files end up under `<dir>/unpackaged/unpackaged/<type folder>/`).
The command written in the task, `... --output-dir <scratchpad>/gvs`, FAILED with
`Error (OutputDirOutsideProjectError): The output directory must be inside the current
project.` — `--output-dir` only accepts paths inside the project. Future tasks that verify
by retrieve should use `--target-metadata-dir` (owner asked to record this).
Why: keeps the repo clean (nothing retrieved into the project tree) while still comparing
org vs local.
Alternatives rejected: `--output-dir` to a folder inside the project (would pollute the
working tree / risk being staged).
Files touched: none.
