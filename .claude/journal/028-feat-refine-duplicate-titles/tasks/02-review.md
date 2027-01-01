# Task 02 — Revisión

Branch: feat/refine-duplicate-titles
Depends on: 01
Next: 03

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/028-feat-refine-duplicate-titles/028-spec.md` — contrastar los hallazgos.
- `.claude/journal/028-feat-refine-duplicate-titles/028-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

### Hallazgos y decisión del propietario (Gate A aprobado el 2027-01-01)

| #      | Hallazgo                                                                               | Decisión                                                                                                   |
| ------ | -------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| F1     | `docs/behaviour/Book__c.md` describe la regla antigua                                  | Arreglar en la tarea 04                                                                                    |
| F2     | `docs/behaviour/Book_Author__c.md` (y `Author__c.md:33`) igual                         | Arreglar en la tarea 04                                                                                    |
| F3a    | Sin test de «otro cómic con este título»                                               | Arreglar (AC1)                                                                                             |
| F3b    | Sin test del primero en orden alfabético                                               | Arreglar (AC2, AC3)                                                                                        |
| F3c    | No se prueban todas las variantes con varios autores                                   | Falso positivo: los dos ejes se deciden por separado y `BookTriggerTest` cubre los dos valores de cada uno |
| F3d    | «Nuevo libro» sin test con cómic ni subtítulo                                          | Falso positivo: el alta devuelve el mensaje del trigger                                                    |
| F3e    | Sin test de «existe sin subtítulo, se añade con él»                                    | Falso positivo: caso simétrico                                                                             |
| F3f    | Sin test de libro y cómic con el mismo subtítulo relleno                               | Falso positivo: la casilla entra en la clave aparte del subtítulo                                          |
| F4     | «En verde» no se ve leyendo                                                            | Sin arreglo: deploy de la tarea 01 y suite en el pre-push                                                  |
| F5, F6 | Con más de 200 libros, liberar u ocupar e intercambiar pueden rechazarse entre bloques | Se acepta; documentar en la tarea 04                                                                       |
| C1     | `Is_Comic__c` vacío por Apex o API podría colar un duplicado                           | Test (AC4); arreglar solo si sale rojo                                                                     |
| C2     | Comentario de `createBook` en `BookService.cls` habla solo de «same title»             | Arreglar (solo el comentario)                                                                              |
| N1     | Skill `tickets` en el diff, no pedida                                                  | Sin arreglo: herramienta de trabajo                                                                        |

### Criterios de aceptación de los tests

VV.AA. debe existir (`TestDataFactory`). El autor es «Ana Pérez».

- **AC1** (`BookAuthorTriggerTest`, `Expected green`): Ana tiene el cómic «La Isla» sin
  subtítulo. Al vincularle otro cómic «La Isla» sin subtítulo, se rechaza con error de
  registro: «Ana Pérez ya tiene otro cómic con este título: «La Isla».».
- **AC2** (`BookTriggerTest`, `Expected green`): Ana tiene dos libros que ya chocan entre sí,
  «La Ísla» (creado primero) y «La Isla». La regla impide crearlos así: vincular «La Ísla»,
  borrar ese libro, crear y vincular «La Isla» y restaurar «La Ísla» (`undelete`). Renombrar
  un tercer libro de Ana a «La Isla» se rechaza en el campo Título con «Ana Pérez ya tiene
  otro libro con este título: «La Isla».» (el primero en orden alfabético).
- **AC3** (`BookAuthorTriggerTest`, `Expected green`): misma preparación que AC2. Vincular a
  Ana un tercer libro «La Isla» se rechaza con el mismo mensaje, como error de registro.
- **AC4** (`BookTriggerTest`, verde o rojo según lo que entregue la plataforma): Ana tiene el
  libro «La Isla» y el cómic «La Isla». Editar el cómic con `Is_Comic__c = null` se rechaza en
  el campo Título con «Ana Pérez ya tiene otro libro con este título: «La Isla».» y sigue
  siendo cómic. Si sale rojo, el arreglo trata `null` como `false` en `combinationKey` y en
  los dos mensajes de `BookAuthorHandler`.

**AC4 retirado** (propietario, 2027-01-01): salió rojo porque la plataforma rechaza
`Is_Comic__c = null` con su propio error y no se guarda nada. Es comportamiento de la
plataforma: sin test y sin cambios en el código de la regla.

## Existing tests to adjust

- `BookTriggerTest.clearingComicFlagWithNullIntoSameTitleBookIsRejected`: quitar el método
  entero (y solo lo que solo use él). No tocar nada más. No hace falta ejecutar
  `run-red.sh`: el deploy de la tarea ejecuta los tests.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los hallazgos tienen una decisión del propietario.
- [x] Si hay arreglos: `scripts/gates/run-lint.sh` y `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
