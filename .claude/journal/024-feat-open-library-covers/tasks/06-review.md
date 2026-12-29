# Task 06 — Revisión

Branch: feat/open-library-covers
Depends on: 01, 02, 03, 04, 05
Next: 07

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/024-feat-open-library-covers/024-spec.md` — contrastar los hallazgos.
- `.claude/journal/024-feat-open-library-covers/024-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

### Hallazgos y decisión del propietario (Gate A aprobado el 2026-12-29)

`C` = `code-reviewer`, `S` = `spec-reviewer`.

| N.º | Rev. | Hallazgo                                                                                        | Decisión                             |
| --- | ---- | ----------------------------------------------------------------------------------------------- | ------------------------------------ |
| 1   | C    | `FindCoversController.cls:79`: puede sobrescribir una portada puesta a mano durante la búsqueda | Arreglar                             |
| 2   | S    | `NewBookControllerTest.cls:1209`: sin test de Google sin portada y Open Library sin portada     | Arreglar (test)                      |
| 3   | C    | `FindCoversController.cls:56`: sin test del corte antes del límite de llamadas                  | Arreglar (test)                      |
| 4   | C    | `findCovers.js:19`: ninguna señal mientras busca                                                | Arreglar: aviso «Buscando portadas…» |
| 5   | C    | `newBook.js:585`, `newEdition.js:291`: una segunda búsqueda conserva datos de la anterior       | Se deja: lo pide la spec             |
| 6   | C    | `edition-open-library-covers.apex:8`: repetido, pregunta primero por las mismas y no informa    | Ya aprobado (tarea 03; spec)         |
| 7   | S    | `edition-open-library-covers.apex:19`: con servicios lentos para antes de preguntar por todas   | Ya aprobado (plan)                   |
| 8   | S    | `FindCoversController.cls:55`: el botón deja ediciones sin preguntar                            | Ya aprobado (plan)                   |
| 9   | C    | `findCovers.js:35`: búsqueda a medias sale como éxito                                           | Ya aprobado (tarea 02)               |
| 10  | S    | `FindCoversController.cls:88`: única portada no guardable sale como búsqueda incompleta         | Ya aprobado (plan)                   |
| 11  | C, S | Layout de libro: posición de «Edit» y lista de acciones                                         | Ya aprobado (plan)                   |
| 12  | C    | `FindCoversController.cls:105`: no comprueba el ISBN del resultado de Google                    | Se deja                              |
| 13  | C    | `edition-open-library-covers.apex:25`: posible límite de ritmo de Open Library                  | Se deja                              |
| 14  | C    | `findCovers.js:25`: una edición abierta no refresca la portada                                  | Se deja                              |

### Contrato de los tests Apex

Las clases de `force-app/main/default/classes/`. Ninguna firma cambia:
`FindCoversController.findCovers(Id bookId)` devuelve `Result { searched, found, incomplete }`
y `NewBookController.searchIsbn(String isbn)` devuelve `IsbnResult`. Los tests van en
`FindCoversControllerTest` y `NewBookControllerTest`, que ya existen con sus mocks.

- **AC1 (n.º 1) — `Expected red`.** Un libro con una edición con ISBN y sin portada. Google
  responde con portada, y mientras responde (dentro del mock) la edición se guarda con otra
  `Cover_URL__c`, como si se escribiera a mano. Resultado: la edición conserva la URL escrita
  a mano; `searched` = 1, `found` = 0, `incomplete` = false. Tiene que haber una sola llamada:
  después de un DML el mock no puede haber otra.
- **AC2 (n.º 2) — `Expected green`.** Google encuentra el libro (título y páginas) sin
  portada y Open Library responde 200 con `{}`. `searchIsbn` devuelve `FOUND`, el título y las
  páginas de Google y `coverUrl` null, con una petición a Open Library.
- **AC3 (n.º 3) — `Expected green`.** Un libro con 51 ediciones con ISBN y sin portada;
  ningún servicio conoce el ISBN (dos llamadas por edición). No hay excepción: `searched` = 50,
  `found` = 0, `incomplete` = true y 100 peticiones.

### Aviso mientras busca (n.º 4, Jest, lo escribe el ejecutor)

- **AC4.** Al pulsar «Buscar portadas» sale enseguida el aviso «Buscando portadas…»
  (`info`, se cierra solo) y, al terminar, el aviso del resultado de siempre.
- **AC5.** Un segundo clic con la búsqueda en curso no saca otro aviso ni llama otra vez.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los hallazgos tienen una decisión del propietario.
- [x] Si hay arreglos: Jest de los LWC tocados, `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
