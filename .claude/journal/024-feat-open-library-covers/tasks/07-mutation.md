# Task 07 — Mutación

Branch: feat/open-library-covers
Depends on: 06
Next: 08

## Objective

Comprobar con `mutation-tester` que los tests de Apex de la rama detectan fallos.

## Context

Se ejecuta como describe `ejecutar` § Mutation task.

## Files to read

- `.claude/journal/024-feat-open-library-covers/024-spec.md` — juzgar los supervivientes.
- `.claude/journal/024-feat-open-library-covers/024-decisions.md` — juzgar los supervivientes.
- `.claude/rules/testing.md` — qué casos llevan test.

## Work order

- Mutantes asignados a `mutation-tester`.
- El ejecutor añade aquí los tests y arreglos aprobados tras su Gate A.

### Resultado de la mutación (Gate A aprobado, 2026-12-29)

65 mutantes, 53 detectados, 12 supervivientes, 0 dudosos. Ningún fallo en el código.

| Id  | Línea                    | Qué deja de funcionar                                           | Decisión        |
| --- | ------------------------ | --------------------------------------------------------------- | --------------- |
| 14  | FindCoversController:111 | Un ISBN guardado con guiones se consulta sin limpiar            | No importa      |
| 17  | FindCoversController:121 | Una respuesta ilegible de Google no deja la búsqueda incompleta | Falta test (T1) |
| 19  | FindCoversController:134 | Que Open Library no responda no deja la búsqueda incompleta     | Falta test (T2) |
| 28  | OpenLibraryService:69    | Un carácter especial altera la petición                         | Falta test (T3) |
| 29  | OpenLibraryService:69    | Consultar sin ISBN lanza un error                               | No importa      |
| 34  | OpenLibraryService:89    | Un libro con formato inesperado lanza un error                  | Falta test (T4) |
| 36  | OpenLibraryService:102   | Un JSON que no es un objeto lanza un error                      | Falta test (T5) |
| 40  | OpenLibraryService:117   | Una portada que no es texto lanza un error                      | Falta test (T6) |
| 42  | OpenLibraryService:127   | Un autor con formato inesperado lanza un error                  | Falta test (T6) |
| 44  | OpenLibraryService:144   | Un texto en blanco llega como cadena vacía                      | Falta test (T6) |
| 46  | NewBookController:334    | Buscar sin ISBN lanza un error                                  | Falta test (T7) |
| 55  | NewBookController:363    | Con el ISBN vacío se consulta igualmente Open Library           | Falta test (T7) |

- 14: la regla de validación `ISBN_Format` no deja guardar guiones ni espacios.
- 29: ningún llamador consulta sin ISBN; formularios, botón y script lo descartan antes.
- Sin test: el corte por tiempo de espera (FindCoversController:59 y 66). Habría que cambiar el
  código solo para probarlo, y no se comprobaría el tiempo medido.

### Tests to add — acceptance criteria

Assigned to `test-writer`. The code already exists and does not change: every test is
`Expected green`. Add them to the existing test classes, one test per criterion, without
changing the existing tests. A mock may be extended if the criterion needs it.

`FindCoversControllerTest` — `FindCoversController.findCovers(Id bookId)` returns `Result`
(`searched`, `found`, `incomplete`):

- **T1** (mutant 17, Expected green): a book with one edition with ISBN `9788401462238` and no
  cover. Google answers 200 `{"totalItems":1}` and Open Library 200 `{}` → `searched` 1,
  `found` 0, `incomplete` true, `Cover_URL__c` still empty.
- **T2** (mutant 19, Expected green): same edition. Google answers 200 `{"totalItems":0}` and
  Open Library 503 → `searched` 1, `found` 0, `incomplete` true, `Cover_URL__c` still empty.

`OpenLibraryServiceTest` — `OpenLibraryService.findCover(String isbn)` returns `Result`
(`coverUrl`, `answered`); `OpenLibraryService.findBook(String isbn)` returns `Book` (`answered`,
`found`, `title`, `subtitle`, `authorNames` as `List<Object>`, `pages`, `coverUrl`):

- **T3** (mutant 28, Expected green): `findCover('978#1')`, Open Library answers 200 `{}` → the
  endpoint of the only request is exactly
  `callout:OpenLibrary/api/books?bibkeys=ISBN:978%231&format=json&jscmd=data`.
- **T4** (mutant 34, Expected green): `findCover('9788401462238')`, answer 200
  `{"ISBN:9788401462238":"x"}` → no exception, `answered` true, `coverUrl` null.
- **T5** (mutant 36, Expected green): `findCover('9788401462238')`, answer 200 `[]` → no
  exception, `answered` false, `coverUrl` null.
- **T6** (mutants 40, 42 and 44, Expected green): `findBook('9788401462238')`, answer 200
  `{"ISBN:9788401462238":{"title":"Contacto","subtitle":"   ","authors":["Carl Sagan",{"name":"Ann Druyan"}],"cover":{"large":123}}}`
  → no exception, `answered` true, `found` true, `title` `Contacto`, `subtitle` null,
  `authorNames` holds only `Ann Druyan`, `coverUrl` null.

`NewBookControllerTest` — `NewBookController.searchIsbn(String isbn)` returns `IsbnResult`
(`status`, …):

- **T7** (mutants 46 and 55, Expected green): `searchIsbn(null)` and `searchIsbn(' - ')`, in one
  test → no exception, `status` `KO` in both, and no request at all to Google or Open Library.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los supervivientes tienen una decisión del propietario.
- [x] Si hay tests o arreglos: los mutantes relanzados mueren, y `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Escribir un test o un arreglo que el propietario no haya aprobado.
