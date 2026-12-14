# Task 01 — Sample data set, `load` / `clean` script and full cycle against `biblioteca`

Branch: feat/sample-data
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver the sample data set in `data/sample/` (20 JSON files + 1 plan file), one Node
script `scripts/sample-data.js` with two options (`load`, `clean`) that records the loaded
Ids in a git-ignored file and deletes only those Ids, and prove load → clean → reload
against `biblioteca` with per-object counts.

## Context (spec slice)

Goal (spec): the owner can fill the org `biblioteca` with a sample data set of real, well-known
books that covers every object of the app, to browse it without typing data by hand; and
can remove it afterwards without ever touching a record the data set did not load (their
real books and the seed author «VV.AA.» live in the same org).

Spec rules, verbatim in meaning:

- Sample data lives in `data/sample/`, never mixed with seed data (`data/seed/`). The seed
  author «VV.AA.» and the seed file are not used, modified or deleted. `Skill_Probe__c`
  gets no sample data. No change at all under `force-app/`.
- Only the fields listed below are loaded; every other optional field stays empty (no
  ISBN, synopsis, subtitle, tags, cover URL, collection number). `Languages__c` is not
  loaded (it takes its default). No key field (`Unique_Key__c`, `Order_Key__c`,
  `Position_Key__c`) is loaded: the system computes them.
- `sf data import tree` only links records of the same import: the data set cannot point
  to records that already exist in the org.
- **Load**: if the Ids file already exists, load nothing and say so. Otherwise load the
  data set and save the Ids of everything created to a file that is not in git. No
  pre-check for collisions with other org data (temporary test data): if a unique name
  already exists, the load fails with the platform message. If the load fails part-way,
  the script says it failed, shows the error and still saves to the Ids file everything it
  did create, so a normal clean removes it and a fresh load can follow.
- **Clean**: delete only the records whose Ids the load saved, in an order that respects
  the delete restrictions (dependants first, houses last), then delete the Ids file. Never
  delete «VV.AA.» or any record not in the Ids file. Normal delete (records go to the
  recycle bin), not hard delete. An Id that no longer exists in the org is skipped without
  error and the clean continues. If a delete fails (something blocks it), the clean stops,
  shows the error and leaves the Ids file with only what is still to be deleted, to retry
  later. If the Ids file does not exist, delete nothing and say so.
- **Usage**: one script, two options `load` and `clean`. Always against the org
  `biblioteca`; the org is not a parameter. No interactive confirmation (the owner approves
  the command before it runs). The Ids file lives in `data/sample/`, next to the JSON
  files, and is in `.gitignore`.
- Constraints: `jq` is not in the container (use Node). Every data write to the org
  (load, delete, create) needs the owner's approval of the exact command. No browser:
  everything is checked with queries from the terminal.

Delete restrictions that the clean order must respect (from `docs/behaviour/`): an author
with Book-Author records, a book with Book-Edition records or in a list, a saga or universe
with books (and a universe with sagas), a collection with editions, an edition or a shelf
with copies, and each location level with children cannot be deleted; inside a list, a list
item with diálogos and a phase or lane with items cannot be deleted directly.

Platform fact checked in Phase 2 (`@salesforce/plugin-data` 5.1.32,
`lib/api/data/tree/importPlan.js`): with `--plan`, the CLI sends one sObject Tree request
per file in order; when a request fails it throws and the Ids already created by earlier
requests are NOT in the output. Each single request is all-or-nothing. Therefore the
script imports **one object file per `sf data import tree --files` call** and resolves the
`@references` itself (see Work order § 3).

## Work order

### 1. Data files — `data/sample/<ObjectApiName>.json`

Format identical to `data/seed/Author__c.json`: `{ "records": [ { "attributes": { "type":
"<ObjectApiName>", "referenceId": "<RefId>" }, <fields> } ] }`. References to another
record are the string `"@<RefId>"`. Exactly these 20 files, records and fields (41
records). Values are exact, including accents and capitals; numbers are JSON numbers.

| File                            | RefId             | Fields                                                                                                                                                   |
| ------------------------------- | ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `House__c.json`                 | `HouseRef1`       | `Name` «Casa de ejemplo»                                                                                                                                 |
| `Room__c.json`                  | `RoomRef1`        | `Name` «Salón», `House__c` `@HouseRef1`                                                                                                                  |
| `Bookcase__c.json`              | `BookcaseRef1`    | `Name` «Estantería del salón», `Room__c` `@RoomRef1`                                                                                                     |
| `Shelf__c.json`                 | `ShelfRef1`       | `Name` «Balda 1», `Bookcase__c` `@BookcaseRef1`                                                                                                          |
|                                 | `ShelfRef2`       | `Name` «Balda 2», `Bookcase__c` `@BookcaseRef1`                                                                                                          |
| `Author__c.json`                | `AuthorRef1`      | `Name` «J.R.R. Tolkien»                                                                                                                                  |
|                                 | `AuthorRef2`      | `Name` «Jorge Luis Borges»                                                                                                                               |
| `Universe__c.json`              | `UniverseRef1`    | `Name` «Tierra Media»                                                                                                                                    |
| `Saga__c.json`                  | `SagaRef1`        | `Name` «El Señor de los Anillos», `Universe__c` `@UniverseRef1`                                                                                          |
| `Book__c.json`                  | `BookRef1`        | `Name` «La Comunidad del Anillo», `Saga__c` `@SagaRef1`, `Saga_Number__c` 1, `Reading_Status__c` `InProgress`                                            |
|                                 | `BookRef2`        | `Name` «Las Dos Torres», `Saga__c` `@SagaRef1`, `Saga_Number__c` 2, `Reading_Status__c` `Pending`                                                        |
|                                 | `BookRef3`        | `Name` «El Hobbit», `Universe__c` `@UniverseRef1`, `Reading_Status__c` `Read`                                                                            |
|                                 | `BookRef4`        | `Name` «Ficciones», `Reading_Status__c` `Pending`                                                                                                        |
|                                 | `BookRef5`        | `Name` «El Aleph», `Reading_Status__c` `Pending`                                                                                                         |
| `Book_Author__c.json`           | `BookAuthorRef1`  | `Book__c` `@BookRef1`, `Author__c` `@AuthorRef1`, `Role__c` `Author`                                                                                     |
|                                 | `BookAuthorRef2`  | `Book__c` `@BookRef2`, `Author__c` `@AuthorRef1`, `Role__c` `Author`                                                                                     |
|                                 | `BookAuthorRef3`  | `Book__c` `@BookRef3`, `Author__c` `@AuthorRef1`, `Role__c` `Author`                                                                                     |
|                                 | `BookAuthorRef4`  | `Book__c` `@BookRef4`, `Author__c` `@AuthorRef2`, `Role__c` `Author`                                                                                     |
|                                 | `BookAuthorRef5`  | `Book__c` `@BookRef5`, `Author__c` `@AuthorRef2`, `Role__c` `Author`                                                                                     |
| `Collection__c.json`            | `CollectionRef1`  | `Name` «Booket»                                                                                                                                          |
| `Edition__c.json`               | `EditionRef1`     | `Name` «El Hobbit», `Edition_Type__c` `Pocket`, `Pages__c` 320, `Collection__c` `@CollectionRef1`                                                        |
|                                 | `EditionRef2`     | `Name` «La Comunidad del Anillo», `Edition_Type__c` `Hardcover`, `Pages__c` 576                                                                          |
|                                 | `EditionRef3`     | `Name` «Ficciones / El Aleph», `Edition_Type__c` `Cartone`, `Pages__c` 400                                                                               |
| `Book_Edition__c.json`          | `BookEditionRef1` | `Book__c` `@BookRef3`, `Edition__c` `@EditionRef1`                                                                                                       |
|                                 | `BookEditionRef2` | `Book__c` `@BookRef1`, `Edition__c` `@EditionRef2`                                                                                                       |
|                                 | `BookEditionRef3` | `Book__c` `@BookRef4`, `Edition__c` `@EditionRef3`                                                                                                       |
|                                 | `BookEditionRef4` | `Book__c` `@BookRef5`, `Edition__c` `@EditionRef3`                                                                                                       |
| `Copy__c.json`                  | `CopyRef1`        | `Edition__c` `@EditionRef1`, `Shelf__c` `@ShelfRef1`                                                                                                     |
|                                 | `CopyRef2`        | `Edition__c` `@EditionRef2`, `Shelf__c` `@ShelfRef1`                                                                                                     |
|                                 | `CopyRef3`        | `Edition__c` `@EditionRef3`, `Shelf__c` `@ShelfRef2`                                                                                                     |
| `Book_List__c.json`             | `BookListRef1`    | `Name` «Clásicos de la fantasía»                                                                                                                         |
| `Book_List_Phase__c.json`       | `PhaseRef1`       | `Name` «Primeros pasos», `Book_List__c` `@BookListRef1`, `Order__c` 1                                                                                    |
|                                 | `PhaseRef2`       | `Name` «Profundizar», `Book_List__c` `@BookListRef1`, `Order__c` 2                                                                                       |
| `Book_List_Lane__c.json`        | `LaneRef1`        | `Name` «Tolkien», `Book_List__c` `@BookListRef1`                                                                                                         |
| `Book_List_Thread__c.json`      | `ThreadRef1`      | `Name` «Tierra Media», `Book_List__c` `@BookListRef1`                                                                                                    |
| `Book_List_Item__c.json`        | `ItemRef1`        | `Book_List__c` `@BookListRef1`, `Book__c` `@BookRef3`, `Position__c` 1, `Phase__c` `@PhaseRef1`, `Lane__c` `@LaneRef1`, `Inclusion_Status__c` `Included` |
|                                 | `ItemRef2`        | `Book_List__c` `@BookListRef1`, `Book__c` `@BookRef1`, `Position__c` 2, `Phase__c` `@PhaseRef2`, `Lane__c` `@LaneRef1`, `Inclusion_Status__c` `Included` |
|                                 | `ItemRef3`        | `Book_List__c` `@BookListRef1`, `Book__c` `@BookRef4`, `Position__c` 3, `Phase__c` `@PhaseRef2`, `Inclusion_Status__c` `Candidate`                       |
| `Book_List_Thread_Item__c.json` | `ThreadItemRef1`  | `Thread__c` `@ThreadRef1`, `Item__c` `@ItemRef1`, `Order__c` 1                                                                                           |
|                                 | `ThreadItemRef2`  | `Thread__c` `@ThreadRef1`, `Item__c` `@ItemRef2`, `Order__c` 2                                                                                           |
| `Book_List_Item_Link__c.json`   | `LinkRef1`        | `Book_List__c` `@BookListRef1`, `Item_A__c` `@ItemRef1`, `Item_B__c` `@ItemRef3`                                                                         |

Auto-number objects (`Book_Author__c`, `Book_Edition__c`, `Copy__c`, `Book_List_Item__c`,
`Book_List_Thread_Item__c`, `Book_List_Item_Link__c`) carry no `Name`.

### 2. Plan file — `data/sample/sample-plan.json`

A JSON array in the `sf data import tree --plan` format, one entry per file, in exactly
this order (this is the load order; the clean order is its reverse):

`House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`, `Author__c`, `Universe__c`, `Saga__c`,
`Book__c`, `Book_Author__c`, `Collection__c`, `Edition__c`, `Book_Edition__c`, `Copy__c`,
`Book_List__c`, `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`,
`Book_List_Item__c`, `Book_List_Thread_Item__c`, `Book_List_Item_Link__c`.

Each entry: `{ "sobject": "<ObjectApiName>", "files": ["<ObjectApiName>.json"] }`. No
`saveRefs` / `resolveRefs` (deprecated: the CLI warns).

### 3. Script — `scripts/sample-data.js`

Node, CommonJS (`require`), only Node built-ins (`fs`, `path`, `os`, `child_process`). No
npm dependency, no `package.json` change. Run from the repo root as
`node scripts/sample-data.js load` or `node scripts/sample-data.js clean`. Paths are
resolved from the script's location (`path.join(__dirname, '..', 'data', 'sample', …)`).
The org alias is the constant `biblioteca`. `sf` is invoked with
`child_process.spawnSync('sf', [...args, '--target-org', 'biblioteca', '--json'], { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 })`
(argument array, no shell); its stdout is parsed as JSON; a non-zero exit status is a
failure whose error text is the JSON `message` (or stderr if stdout is not JSON).

**Ids file** — `data/sample/loaded-ids.json`: a JSON array (2-space indent), one entry per
created record, in load order: `{ "type": "<ObjectApiName>", "refId": "<RefId>", "id":
"<18-char Id>" }`. Number of Ids = number of entries.

**Option `load`:**

1. If `data/sample/loaded-ids.json` exists: print message L1, write nothing, call no `sf`
   command, exit 0.
2. Read `sample-plan.json`. For each entry in order: read its file; replace every field
   value that is a string starting with `@` by the Id of that RefId (from the records
   created so far in this run). If a `@RefId` is unknown, that is a failure of this object
   (error text `Referencia sin resolver: @<RefId>`) without calling `sf`. Write the
   resolved records to a temporary directory created with
   `fs.mkdtempSync(path.join(os.tmpdir(), 'sample-data-'))` as `<ObjectApiName>.json`
   and run `sf data import tree --files <that path>`. From the JSON `result` (array of
   `{ refId, type, id }`) append the entries to the in-memory list and **rewrite
   `loaded-ids.json` right after each successful object** (so a crash still leaves the
   Ids saved).
3. All objects loaded: remove the temp directory, print L2, exit 0.
4. On the first failure: stop (load no further object), remove the temp directory, print
   L3 with the object and the error, and: if at least one record was created, the Ids file
   holds exactly the created records and the last line is L3a; if none was created, no Ids
   file exists and the last line is L3b. Exit 1.

**Option `clean`:**

1. If `data/sample/loaded-ids.json` does not exist: print C1, call no `sf` command, exit 0.
2. Walk the entries from the last to the first (reverse load order). Entries of one object
   are contiguous; when reaching an object's group, run once
   `sf data query --query "SELECT Id FROM <ObjectApiName> WHERE Id IN ('<id1>','<id2>',…)"`
   with that group's Ids. Ids not returned no longer exist: skip them (count as
   «ya no existían») and drop them from the file. For each Id returned, in reverse file
   order: `sf data delete record --sobject <ObjectApiName> --record-id <Id>` (normal
   delete; no hard delete). After each skip or successful delete, rewrite
   `loaded-ids.json` with the entries still pending, in their original order.
3. All entries done: delete `loaded-ids.json`, print C2, exit 0.
4. On the first failure (query or delete): stop, leave `loaded-ids.json` with exactly the
   entries still pending (the failed one included), print C3 (delete) or C4 (query),
   exit 1.

**Any other argument or none**: print U1, exit 1. No interactive prompt anywhere.

**Messages** (exact text, Spanish; `<…>` are filled in; each line printed with
`console.log`, error lines with `console.error`):

- U1: `Uso: node scripts/sample-data.js load|clean`
- L1: `Los datos de ejemplo ya están cargados (existe data/sample/loaded-ids.json). No se ha cargado nada.`
- L2: `Datos de ejemplo cargados: <N> registros. Ids guardados en data/sample/loaded-ids.json.`
- L3: `La carga ha fallado en <ObjectApiName>:` then, on the next line, the error text.
- L3a: `Se han guardado los Ids de los <N> registros creados en data/sample/loaded-ids.json. Ejecuta "node scripts/sample-data.js clean" para quitarlos.`
- L3b: `No se ha creado ningún registro. Puedes volver a cargar cuando lo hayas resuelto.`
- C1: `No hay datos de ejemplo cargados (no existe data/sample/loaded-ids.json). No se ha borrado nada.`
- C2: `Datos de ejemplo borrados: <B> registros borrados y <S> que ya no existían. Fichero de Ids eliminado.`
- C3: `La limpieza se ha parado al borrar <ObjectApiName> <Id>:` then the error text, then `Quedan <R> Ids en data/sample/loaded-ids.json. Vuelve a ejecutar "node scripts/sample-data.js clean" cuando se haya resuelto.`
- C4: `La limpieza se ha parado al consultar <ObjectApiName>:` then the error text, then the same «Quedan …» line as C3.

### 4. `.gitignore`

Append at the end:

```
# Sample data: Ids of the loaded records (local only)
data/sample/loaded-ids.json
```

### 5. Counting query (used in § 6)

Write the request body once to the session scratchpad as `sample-counts.json`:
`{ "batchRequests": [ … ] }` with 20 sub-requests
`{ "method": "GET", "url": "v68.0/query?q=SELECT+COUNT()+FROM+<ObjectApiName>" }`, one per
object in the plan order. Run it (read-only; announce it; it needs approval):
`sf api request rest /services/data/v68.0/composite/batch --method POST --body @<scratchpad>/sample-counts.json --target-org biblioteca`
and read `totalSize` of each result. If the command does not work, STOP and tell the owner
(do not replace it with something else).

«Baseline» = every object 0 except `Author__c` = 1 («VV.AA.»). «Full» = `House__c` 1,
`Room__c` 1, `Bookcase__c` 1, `Shelf__c` 2, `Author__c` 3, `Universe__c` 1, `Saga__c` 1,
`Book__c` 5, `Book_Author__c` 5, `Collection__c` 1, `Edition__c` 3, `Book_Edition__c` 4,
`Copy__c` 3, `Book_List__c` 1, `Book_List_Phase__c` 2, `Book_List_Lane__c` 1,
`Book_List_Thread__c` 1, `Book_List_Item__c` 3, `Book_List_Thread_Item__c` 2,
`Book_List_Item_Link__c` 1.

### 6. Verification sequence against `biblioteca`

Every `node scripts/sample-data.js …`, `sf data delete` and `sf data create` below writes
(or may write) to the org: announce each one and wait for the owner's approval. Count with
§ 5 after each step. If any result differs from the expected one, STOP and report.

1. Counts = Baseline. (If not, STOP: the org has other data and the expected counts do not
   hold.)
2. `node scripts/sample-data.js clean` → C1, exit 0. Counts = Baseline.
3. **Partial load.** Temporarily set `Pages__c` of `EditionRef2` to `0` in
   `data/sample/Edition__c.json` (validation `Pages_Positive_Integer` rejects it).
   `node scripts/sample-data.js load` → L3 for `Edition__c`, then L3a with 20; exit 1.
   `loaded-ids.json` has 20 entries (`House__c` 1, `Room__c` 1, `Bookcase__c` 1,
   `Shelf__c` 2, `Author__c` 2, `Universe__c` 1, `Saga__c` 1, `Book__c` 5,
   `Book_Author__c` 5, `Collection__c` 1). Counts: those objects as listed (`Author__c` 3),
   all others 0. Restore `Pages__c` of `EditionRef2` to `576` and re-read the file to
   confirm.
4. **Missing Id + blocked delete.** Delete by hand the `Book_Author__c` of `BookAuthorRef1`
   (Id from `loaded-ids.json`):
   `sf data delete record --sobject Book_Author__c --record-id <Id> --target-org biblioteca`.
   Create a blocker book outside the Ids file:
   `sf data create record --sobject Book__c --values "Name='Bloqueo de prueba' Saga__c=<SagaRef1 Id> Saga_Number__c=3 Reading_Status__c=Pending" --target-org biblioteca`
   (note its Id).
   `node scripts/sample-data.js clean` → C3 on `Saga__c <SagaRef1 Id>` with the platform's
   «saga has books» error; exit 1. `loaded-ids.json` has 9 entries: `House__c`, `Room__c`,
   `Bookcase__c`, `Shelf__c` ×2, `Author__c` ×2, `Universe__c`, `Saga__c`. Counts:
   `House__c` 1, `Room__c` 1, `Bookcase__c` 1, `Shelf__c` 2, `Author__c` 3,
   `Universe__c` 1, `Saga__c` 1, `Book__c` 1, all others 0. This run proves the skip: it
   reached `Book__c` and `Saga__c` although `BookAuthorRef1` no longer existed (C3 is on
   `Saga__c`, not on `Book_Author__c`).
5. Delete the blocker: `sf data delete record --sobject Book__c --record-id <blocker Id> --target-org biblioteca`.
   `node scripts/sample-data.js clean` → C2 with «9 registros borrados y 0 que ya no
   existían»; exit 0. `loaded-ids.json` does not exist. Counts = Baseline.
6. **Full load.** `node scripts/sample-data.js load` → L2 with 41; exit 0.
   `loaded-ids.json` has 41 entries. Counts = Full. `git status --short` does not list
   `data/sample/loaded-ids.json`.
7. **Second load.** `node scripts/sample-data.js load` → L1; exit 0. Counts = Full.
8. **Clean.** `node scripts/sample-data.js clean` → C2 with «41 registros borrados y 0
   que ya no existían»; exit 0. `loaded-ids.json` does not exist. Counts = Baseline.
9. **Reload.** `node scripts/sample-data.js load` → L2 with 41; exit 0. Counts = Full.
   The branch ends with the sample data loaded (the owner wants it to browse the app).

Tests: none. This task has no Apex, trigger or LWC change, so there is no `test-writer`
work and no expected-red table.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] The 20 data files and `sample-plan.json` exist exactly as § 1–2; `.gitignore` has
      the § 4 lines; `git diff main --stat -- force-app` is empty.
- [ ] Verification steps 1–9 of § 6 gave exactly the expected messages, exit codes, Ids
      file contents and counts (paste the outputs at Gate B).
- [ ] `npm run prettier:verify` green (the new `.js` and `.json` files are formatted).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors: nothing to deploy (no `force-app/` change) —
      state it at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (spec: manual testing in the browser is out of scope;
everything is checked with terminal queries).

## Out of scope for this task

- Any file under `force-app/`, `data/seed/`, `docs/`, `package.json`.
- Seed author «VV.AA.»: never loaded, referenced, modified or deleted.
- `Skill_Probe__c`.
- Hard delete, emptying the recycle bin, org as a parameter, interactive confirmation,
  collision pre-checks, any option other than `load` and `clean`.
