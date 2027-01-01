# Task 07 — Mutación

Branch: fix/isbn-form-and-duplicate-titles
Depends on: 06
Next: 08

## Objective

Comprobar con `mutation-tester` que los tests de Apex de la rama detectan fallos.

## Context

Se ejecuta como describe `ejecutar` § Mutation task.

## Files to read

- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-spec.md` — juzgar los supervivientes.
- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-decisions.md` — juzgar los supervivientes.
- `.claude/rules/testing.md` — qué casos llevan test.

## Work order

- Mutantes asignados a `mutation-tester`.
- El ejecutor añade aquí los tests y arreglos aprobados tras su Gate A.

### Supervivientes (Gate A)

12 mutantes en `BookHandler.cls`: 7 detectados, 5 supervivientes, ninguno dudoso.

| Id  | Línea | Qué deja de funcionar                                                                       | Decisión           | Motivo                                                                        |
| --- | ----- | ------------------------------------------------------------------------------------------- | ------------------ | ----------------------------------------------------------------------------- |
| 2   | 165   | Falla la carga si un libro que conserva su título solo tiene a VV.AA.                       | Falta un test (C1) | Ningún test mezcla en una carga libros con y sin autor propio.                |
| 4   | 173   | Falla la carga al renombrar un libro que solo tiene a VV.AA. junto a otro con autor propio. | Falta un test (C1) | El mismo caso: una carga mezclada.                                            |
| 5   | 192   | El mensaje cita el título del libro de la carga y no el del ya guardado.                    | No importa         | Exige que el autor ya tenga dos libros con el mismo título; la app lo impide. |
| 8   | 196   | Un autor vinculado dos veces al libro sale repetido en el mensaje.                          | No importa         | Un libro no puede tener dos veces el mismo autor (propietario).               |
| 10  | 215   | Si dos libros de la carga ya comparten título, el mensaje cita el último y no el primero.   | No importa         | Exige el mismo duplicado previo que el 5.                                     |

### Tests to write (`test-writer`)

Clase: `force-app/main/default/classes/BookTriggerTest.cls`, sección «Libros duplicados por autor».
Un solo test nuevo; no se cambia ninguno de los que hay ni `BookHandler.cls`.

- **C1** — Detecta los mutantes 2 y 4. `Expected green`: el código ya lo cumple.
  - Datos: Ana Pérez es autora de «El Faro». «Antología Uno» y «Antología Dos» no tienen ningún
    autor propio, solo VV.AA.
  - Acción: una sola actualización (`Database.update(…, false)`) con los tres libros:
    «El Faro» con `Name` = «La Isla»; «Antología Uno» solo con `Subtitle__c` = «Segunda Parte»;
    «Antología Dos» con `Name` = «Antología Tres».
  - Resultado: los tres se guardan. Los títulos guardados son «La Isla», «Antología Uno» y
    «Antología Tres», y el subtítulo de «Antología Uno» es «Segunda Parte».

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los supervivientes tienen una decisión del propietario.
- [x] Si hay tests o arreglos: los mutantes relanzados mueren, y `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Escribir un test o un arreglo que el propietario no haya aprobado.
