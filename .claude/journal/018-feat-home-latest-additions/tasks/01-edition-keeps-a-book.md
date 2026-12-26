# Task 01 — Una edición nunca se queda sin libros

Branch: feat/home-latest-additions
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Impedir que se borre el último Libro-Edición (`Book_Edition__c`) de una edición, uno a uno o
en bloque, sin bloquear el borrado en cascada con la edición.

## Context (spec slice)

Copiado del spec (`018-spec.md`). El ejecutor no necesita abrir el spec.

- Regla: toda edición (`Edition__c`) está vinculada al menos a un libro mediante
  `Book_Edition__c`. Hoy se puede romper de dos formas: borrando a mano el único
  Libro-Edición de una edición, o cargando una edición con `Skip_Copy_Guard__c` («Saltar
  control de copia»), que no pasa por `BookService`.
- Borrar el último Libro-Edición de una edición, desde la interfaz o por API/cargas de
  datos, se impide con «Una edición siempre tiene al menos un libro: no se puede quitar el
  último.», como error del registro (no de un campo).
- Si en una misma operación se borran varios Libro-Edición de la misma edición y la
  dejarían sin libros, se rechazan todos los de esa edición en esa operación, cada uno con
  ese mensaje. Los de otras ediciones de la misma operación se borran con normalidad.
- Se sigue permitiendo el borrado de los Libro-Edición en cascada con su edición (al
  borrarla a mano o al borrarse sola al quedarse sin copias).
- Cambiar el libro de un Libro-Edición sigue permitido (la edición no pierde vínculos).
- Descartado: borrar la edición con sus copias al quitarle el último libro.
- Excepción aceptada por el propietario: una edición creada con `Skip_Copy_Guard__c`
  (cargas masivas o por script: datos de muestra, tests) se guarda antes que sus
  Libro-Edición, así que al guardarla no se exige que tenga libros. `Skip_Copy_Guard__c` no
  se quita.
- Datos que ya existen: no hay ninguna edición sin libros (org consultada el 2026-12-26).
  Sin arreglo de datos.
- Fuera del alcance: cualquier cambio en objetos, campos, otros triggers o `BookService`.

### Lo que ya existe

- `BookEditionTrigger` (eventos: before insert, before update, after insert, after update,
  after delete). En after llama a `BookEditionHandler.recalculateBookOwnership` y
  `maintainDefaultEdition`; en before (insert/update) a
  `enforceOneLinkPerBookAndEdition`. No tiene before delete.
- `Book_Edition__c.Edition__c` es master-detail no reasignable. Los hijos de un
  master-detail borrados en cascada **no lanzan su propio trigger** (lección de la rama 015,
  en `.claude/rules/apex-lessons.md`): por eso una comprobación en el before delete de
  `Book_Edition__c` no afecta al borrado en cascada con la edición.
- Datos de muestra: `node scripts/sample-data.js clean` borra en orden inverso de carga
  (copias antes que Libro-Edición). Las 3 ediciones de muestra tienen copia, así que se
  borran solas con su última copia y sus Libro-Edición caen en cascada; el script los da
  por «ya no existían». La regla nueva no lo rompe; el script no se toca.

## Work order

Orden: trigger y handler sin lógica nueva (stub) → tests (`test-writer`) → red →
implementación. No hay metadata nueva ni permisos nuevos: `LibraryManager` ya tiene borrado
en `Book_Edition__c`.

### 1. Stub — agente principal

- `BookEditionTrigger`: añadir el evento `before delete`. Estructura final:

  ```apex
  trigger BookEditionTrigger on Book_Edition__c(
    before insert,
    before update,
    before delete,
    after insert,
    after update,
    after delete
  ) {
    if (Trigger.isAfter) {
      BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old);
      BookEditionHandler.maintainDefaultEdition(Trigger.new, Trigger.old);
    } else if (Trigger.isDelete) {
      BookEditionHandler.preventRemovingLastBook(Trigger.old);
    } else {
      BookEditionHandler.enforceOneLinkPerBookAndEdition(
        Trigger.new,
        Trigger.oldMap
      );
    }
}
  ```

- `BookEditionHandler`: método nuevo, vacío en el stub, con su ApexDoc:

  ```apex
  /**
   * @description Rejects the delete of the links that would leave their edition without
   * books: if every remaining link of an edition is deleted in this operation, each of them
   * gets «Una edición siempre tiene al menos un libro: no se puede quitar el último.» as a
   * record error. Links deleted in cascade with their edition do not fire this trigger.
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void preventRemovingLastBook(List<Book_Edition__c> oldRecords) {
  }
  ```

### 2. Tests — `test-writer`

Delegar en `test-writer`: en la clase existente **`BookEditionTriggerTest`**, un test nuevo
por criterio D1–D4 de la «Definition of done», y el ajuste de los dos tests existentes de
abajo. Indicaciones:

- Mensaje exacto: `Una edición siempre tiene al menos un libro: no se puede quitar el último.`
- Un rechazo se comprueba con `Database.delete(…, false)`: `isSuccess()` falso, exactamente
  un error, `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, `getFields()` vacío (error del
  registro) y el mensaje exacto; y el Libro-Edición sigue existiendo.
- Datos como el resto de la clase: `TestDataFactory.insertDefaultAuthor()`, libros con
  `Skip_Author_Guard__c = true`, ediciones con `Skip_Copy_Guard__c = true` y los helpers
  `newBook`, `newEdition`, `newLink` que ya tiene la clase.
- D4 (lote): 200 ediciones con dos Libro-Edición cada una (dos libros distintos); en una
  sola operación `Database.delete(…, false)` se borra uno de cada edición (200 borrados).

### Existing tests to adjust

Los dos borran el único Libro-Edición de una edición, que ahora se rechaza. Se ajustan
para que la edición conserve otro libro; lo que comprueban no cambia:

- `BookEditionTriggerTest.unlinkingOnlyEditionWithCopyClearsBookOwned`: la edición recibe
  también un Libro-Edición de un segundo libro antes del borrado. Sigue comprobando que el
  libro A deja de ser «Lo tengo» al borrar su único vínculo.
- `BookEditionTriggerTest.deletingMarkedLinkMarksOldestByDateNotById`: la edición 1 recibe
  también un Libro-Edición de un segundo libro (distinto del libro A) antes del borrado.
  Sigue comprobando que la marca del libro A pasa al más antiguo por fecha (L3) y no a L2.

Revisados sin cambios: `BookDefaultEditionTest`, `BookOwnershipTest`, `BookTriggerTest`,
`EditionTriggerTest`, `CopyTriggerTest`, `BookServiceTest` (ninguno borra un Libro-Edición
directamente). No revisados enteros: `BookSearchControllerTest` y los demás; la suite
completa del pre-push los cubre. Análisis parcial.

### 3. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)                               | Esperado en red     | Por qué                                                                   |
| --------------------------------------------- | ------------------- | ------------------------------------------------------------------------- |
| D1 — último Libro-Edición rechazado           | Rojo en la aserción | Hoy el borrado se hace sin error.                                         |
| D2 — uno de dos se borra                      | Pasa                | Guarda negativa: atrapa una implementación que rechace cualquier borrado. |
| D3 — misma operación, dos ediciones           | Rojo en la aserción | Hoy se borran los dos de E1.                                              |
| D4 — lote de 200                              | Pasa                | Guarda negativa: atrapa un rechazo de más o una consulta por registro.    |
| `unlinkingOnlyEditionWithCopyClearsBookOwned` | Pasa                | Ajuste: el comportamiento que comprueba ya existe.                        |
| `deletingMarkedLinkMarksOldestByDateNotById`  | Pasa                | Ajuste: el comportamiento que comprueba ya existe.                        |

No probado:

- Borrado en cascada con la edición (a mano o sola al quedarse sin copias): la cascada no
  lanza el trigger de `Book_Edition__c` (plataforma). Ya lo cubren
  `CopyTriggerTest.deleteLastCopyDeletesEdition` y
  `EditionTriggerTest.deleteAnthologyWithoutCopiesMovesDefaultMarks`, que corren en la
  suite completa del pre-push (no en el deploy de esta tarea).
- Cambiar el libro de un Libro-Edición: es un update, el código nuevo no lo toca.
- La excepción de `Skip_Copy_Guard__c`: no hay código nuevo para ella.

### 4. Implementación — agente principal

`preventRemovingLastBook(oldRecords)`:

1. Agrupa los registros de `oldRecords` por `Edition__c` (lista de los que se borran de cada
   edición).
2. Una sola consulta agregada, en modo usuario, con los Libro-Edición que tiene hoy cada una
   de esas ediciones (en before delete los que se borran aún están en la base):
   `SELECT Edition__c, COUNT(Id) total FROM Book_Edition__c WHERE Edition__c IN :editionIds WITH USER_MODE GROUP BY Edition__c`.
3. Para cada edición, si `total` menos los que se borran en esta operación es 0 (o menos),
   `record.addError(MESSAGE)` en cada uno de sus registros de `oldRecords` (error del
   registro, sin campo). El mensaje va en una constante privada de la clase.

Con `Database.delete(…, false)` la plataforma vuelve a lanzar el trigger solo con los que
no fallaron: los de E1 ya no están y los de otras ediciones se borran.

## Definition of done

**Automatic checks (agent verifies, in order):**

`BookEditionTriggerTest`:

- [ ] D1 — Una edición con un solo Libro-Edición: al borrarlo, se rechaza con el mensaje
      exacto, como error del registro, y el Libro-Edición sigue existiendo.
- [ ] D2 — Una edición con dos Libro-Edición: al borrar uno, se borra; el otro sigue.
- [ ] D3 — En una sola operación `Database.delete(…, false)`, los dos Libro-Edición de la
      edición E1 (que tiene solo esos dos) y uno de los dos de la edición E2: los dos de E1
      se rechazan, cada uno con el mensaje exacto como error del registro, y siguen
      existiendo; el de E2 se borra y E2 conserva el otro.
- [ ] D4 — Lote: 200 ediciones con dos Libro-Edición cada una; en una sola operación se
      borra uno de cada edición: los 200 borrados tienen éxito y quedan 200 Libro-Edición,
      uno por edición.
- [ ] Los dos tests existentes ajustados pasan.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `EditionTrigger`, `EditionHandler`, `CopyHandler`, `BookService` y cualquier otro trigger
  o clase que no sean `BookEditionTrigger` y `BookEditionHandler`.
- Objetos, campos, layouts, permission sets.
- Arreglo de datos y `scripts/sample-data.js`.
- La plantilla, la home y los LWC (tareas 02–04); `docs/behaviour/` (tarea 05).
