# Task 05 — Quitar seis tests repetidos

Branch: fix/isbn-form-and-duplicate-titles
Depends on: none
Next: 06

## Objective

Quitar seis tests de Apex cuyo caso ya comprueba otro test, sin perder detección.

## Context

- El propietario aprobó estos seis, y solo estos, el 2026-12-30.
- `EditionTriggerTest` tiene métodos con los mismos nombres que dos de ellos
  (`insertWithoutSkipFlagIsRejected` e `insertWithSkipFlagSavesAndClearsFlag`): prueban las ediciones y
  no se tocan.

## Files to read

- `force-app/main/default/classes/BookTriggerTest.cls` — pierde cinco métodos.
- `force-app/main/default/classes/NewBookControllerTest.cls` — pierde un método.
- `force-app/main/default/classes/BookServiceTest.cls` — tiene uno de los tests que cubren; no se cambia.

## Work order

1. Antes de quitar nada, comprobar que los tests de la columna «Lo cubre» siguen existiendo y comprueban
   el caso. Si alguno no lo hace, parar y avisar al propietario.
2. Quitar los métodos, asignado a `test-writer`.

### Tests — `test-writer`

Ninguno nuevo. Solo los cambios de la sección siguiente. No se lanza `run-red.sh`.

### Existing tests to adjust

Quitar estos métodos enteros, con su `@IsTest`:

| Clase                   | Método que se quita                        | Lo cubre                                                                                                             |
| ----------------------- | ------------------------------------------ | -------------------------------------------------------------------------------------------------------------------- |
| `BookTriggerTest`       | `insertWithSkipFlagSavesAndClearsFlag`     | `bulkSkipFlagInsertLinksOneDefaultAuthorEach`                                                                        |
| `BookTriggerTest`       | `skipFlagInsertLinksDefaultAuthor`         | `bulkSkipFlagInsertLinksOneDefaultAuthorEach`                                                                        |
| `BookTriggerTest`       | `insertWithoutSkipFlagIsRejected`          | `bulkInsertWithoutSkipFlagIsRejected`                                                                                |
| `BookTriggerTest`       | `negativeNumberIsRejected`                 | `negativeNumberIsNotCheckedForDuplicates`                                                                            |
| `BookTriggerTest`       | `rangeWithoutSagaIsRejectedOnBothNumbers`  | `reversedRangeWithoutSagaShowsMissingSagaOnBothNumbers`                                                              |
| `NewBookControllerTest` | `saveBookWithEditionCreatesEditionAndCopy` | `BookServiceTest.createBookWithEditionBlock` y `NewBookControllerTest.saveBookWithMalformedIsbnReportsEditionErrors` |

Los métodos auxiliares y las constantes se quedan: los usan otros tests.

### Expected red

Ninguno: no hay tests nuevos.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — Los seis métodos ya no están, y el diff de `force-app/` solo contiene su borrado.
- [ ] C2 — Los tests de la columna «Lo cubre» siguen ahí, sin cambios.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier otro test, aunque parezca repetido.
- Las clases que no son de test.
