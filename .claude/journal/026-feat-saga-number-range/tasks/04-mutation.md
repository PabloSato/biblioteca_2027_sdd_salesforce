# Task 04 — Mutación

Branch: feat/saga-number-range
Depends on: 03
Next: 05

## Objective

Comprobar con `mutation-tester` que los tests de Apex de la rama detectan fallos.

## Context

Se ejecuta como describe `ejecutar` § Mutation task.

## Files to read

- `.claude/journal/026-feat-saga-number-range/026-spec.md` — juzgar los supervivientes.
- `.claude/journal/026-feat-saga-number-range/026-decisions.md` — juzgar los supervivientes.
- `.claude/rules/testing.md` — qué casos llevan test.

## Work order

- Mutantes asignados a `mutation-tester`.
- El ejecutor añade aquí los tests y arreglos aprobados tras su Gate A.

### Resultado (Gate A aprobado, 2026-12-30)

15 mutantes: 11 detectados, 4 supervivientes, ninguno dudoso. Ningún fallo en el código.

| Id  | Dónde                 | Qué dejaría de funcionar                                                             | Decisión   |
| --- | --------------------- | ------------------------------------------------------------------------------------ | ---------- |
| 5   | `BookHandler.cls:329` | Un libro sin saga con `3-1` muestra el error de orden en vez del de falta de saga    | Falta test |
| 6   | `BookHandler.cls:329` | Se guarda un rango `0-0`                                                             | Falta test |
| 13  | `BookHandler.cls:362` | La regla de número repetido no se aplica al 0                                        | Falta test |
| 15  | `BookHandler.cls:363` | El segundo de dos libros `3-1` de una misma carga recibe además el error de repetido | Falta test |

### Tests — asignados a `test-writer`

En la clase existente `force-app/main/default/classes/BookTriggerTest.cls`, en la sección «Rango en
el número de la saga». Un test nuevo por criterio; los tests que ya existen no se cambian. No hay
stub ni cambio de código: la lógica ya está implementada en `BookHandler`, así que los cuatro son
`Expected green`.

Contrato: `Book__c` con `Saga__c`, `Saga_Number__c` (primer número) y `Saga_Number_End__c` (último).
Todos los libros se insertan con `Skip_Author_Guard__c = true` y con el autor por defecto creado
(`TestDataFactory.insertDefaultAuthor()`). Los errores son `FIELD_CUSTOM_VALIDATION_EXCEPTION`.

- **M5 — Expected green.** Insertar un libro sin saga con primer número 3 y último 1 → se rechaza con
  exactamente dos errores, uno en `Saga_Number__c` y otro en `Saga_Number_End__c`, los dos con el
  mensaje «El número en la saga solo se puede indicar si el libro pertenece a una saga.».
- **M6 — Expected green.** Insertar un libro con saga, primer número 0 y último 0 → se rechaza con un
  único error en `Saga_Number_End__c`: «El último número del rango debe ser mayor que el primero.».
- **M13 — Expected green.** Con un libro ya guardado con el número 0 (sin último) en una saga,
  insertar otro libro con el número 0 en la misma saga → se rechaza con un único error en
  `Saga_Number__c`: «Ya existe un libro con ese número en esta saga.». En la saga queda un solo libro.
- **M15 — Expected green.** Insertar en una misma carga (parcial, `allOrNone = false`) dos libros de
  la misma saga, los dos con primer número 3 y último 1 → cada uno se rechaza con un único error en
  `Saga_Number_End__c`: «El último número del rango debe ser mayor que el primero.». Ninguno recibe el
  error de número repetido y no se guarda ningún libro.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los supervivientes tienen una decisión del propietario.
- [x] Si hay tests o arreglos: los mutantes relanzados mueren, y `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Escribir un test o un arreglo que el propietario no haya aprobado.
