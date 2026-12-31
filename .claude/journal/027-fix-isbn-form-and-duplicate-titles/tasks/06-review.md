# Task 06 — Revisión

Branch: fix/isbn-form-and-duplicate-titles
Depends on: 01, 02, 03, 04, 05
Next: 07

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-spec.md` — contrastar los hallazgos.
- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

## Hallazgos aprobados (Gate A, 2026-12-31)

| #   | Revisor     | Hallazgo                                                                              | Decisión                             |
| --- | ----------- | ------------------------------------------------------------------------------------- | ------------------------------------ |
| 1   | code        | Buscar un ISBN mientras una ventana «Nuevo» está creando da error o elige el registro | Arreglar                             |
| 2   | code        | Reintentar una búsqueda que falla borra lo escrito                                    | Sin cambios: la spec lo pide         |
| 3   | code        | Un ISBN solo de guiones vacía el formulario                                           | Arreglar                             |
| 4   | code        | Dos tests de Apex comprueban el mismo caso                                            | Arreglar                             |
| 5   | spec        | «Nueva edición» no aplica el idioma de la búsqueda                                    | Ya aprobado (2026-12-30, punto 3)    |
| 6   | spec y code | Texto no numérico puede seguir a la vista                                             | Ya aprobado (tarea 01)               |
| 7   | spec        | No se asegura que no quede nada (depende del 6)                                       | Ya aprobado (tarea 01)               |
| 8   | spec        | Lo escrito con la búsqueda en marcha se conserva                                      | Ya aprobado (2026-12-30, punto 1)    |
| 9   | spec        | 14 mutantes frente a 7 en la tabla                                                    | Ya aprobado (2026-12-30, punto 4)    |
| 10  | spec        | Se borran seis tests                                                                  | Ya aprobado (2026-12-30)             |
| 11  | spec        | No se ve si los tests de #35 pasan a la primera                                       | Falso positivo: pasaron (tarea 04)   |
| 12  | spec        | No se ve quién escribió los tests de Apex                                             | Falso positivo: `test-writer` y hook |
| 13  | spec        | No se ha visto pasar la suite completa                                                | Sin cambios: corre en el pre-push    |
| 14  | spec        | La documentación describe la regla anterior                                           | Tarea 08, que ya lo incluye          |

### Criterios de los arreglos

Los tests de Jest los escribe el ejecutor. No hay tests de Apex nuevos ni se lanza `run-red.sh`.

- [x] A1 — `newBook`: si la creación de un autor, saga o universo termina después de que una búsqueda
      haya cerrado la ventana, el registro entra en su lista, sin elegir, y sin errores.
- [x] A2 — `copyLocation`: lo mismo con casa, habitación, estantería y balda.
- [x] A3 — `editionFields`: lo mismo con la colección.
- [x] A4 — `isbnLookup`: un ISBN hecho solo de guiones o espacios muestra «Escribe un ISBN para
      buscar.», no avisa de `search` ni busca.
- [x] A5 — Regresión del arreglo 1 (segunda pasada de `code-reviewer`, aprobada el 2026-12-31):
      en `newBook`, `editionFields` y `copyLocation`, si la pantalla se desconecta mientras se
      crea un registro y la creación termina antes de volver, al volver la ventana está cerrada
      y el registro, elegido.

### Existing tests to adjust

Quitar este método entero, con su `@IsTest`. Los métodos auxiliares se quedan.

| Clase             | Método que se quita                                        | Lo cubre                                 |
| ----------------- | ---------------------------------------------------------- | ---------------------------------------- |
| `BookTriggerTest` | `renameCollidingWithSeveralAuthorsListsThemAlphabetically` | `severalAuthorsAreSortedIgnoringAccents` |

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los hallazgos tienen una decisión del propietario.
- [x] Si hay arreglos: Jest de los LWC tocados, `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
