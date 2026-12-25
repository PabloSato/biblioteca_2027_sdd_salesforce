# Task 03 — edition-delete

Branch: feat/book-default-edition
Depends on: 01, 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Al borrarse una edición (a mano, si no tiene copias, o sola, al perder su última copia), sus
Libro-Edición se borran en cascada sin lanzar su trigger; cada libro que pierde así su
vínculo marcado pasa la marca «Por defecto» (`Book_Edition__c.Is_Default__c`) al más
antiguo de los que le quedan.

## Context (spec slice)

Copiado del spec (`015-spec.md`). El ejecutor no necesita abrir el spec.

### Modelo que interviene

- `Edition__c` (Edición): solo existe mientras tenga al menos una copia: al borrar o mover su
  última copia, se borra sola.
- `Copy__c` (Copia): el ejemplar físico de una edición.
- `Book_Edition__c` (Libro-Edición, «el vínculo»): `Edition__c` es master-detail sin
  reparenting: borrar la edición borra sus vínculos, **sin lanzar sus triggers**.
- Antología: una edición con varios libros; puede ser la marcada de un libro y no de otro.

### Reglas (las de esta tarea)

1. Todo libro con ediciones tiene exactamente un vínculo marcado. Un libro sin ediciones no
   tiene ninguno.
2. Al borrar el marcado, la marca pasa al más antiguo de los que quedan. También cuando el
   vínculo se borra en cascada con su edición, incluido el borrado automático de la edición
   al perder su última copia, y cuando se borra a mano una edición sin copias.

- «El más antiguo» es el vínculo con la `CreatedDate` del propio vínculo más antigua; a igual
  fecha, gana el de Id menor.
- Funciona con varios registros a la vez, en lotes de 200, también con antologías y con
  varios libros afectados en la misma operación.
- Si el mantenimiento de la marca falla, falla la operación entera (borrar o mover la copia;
  borrar la edición) con el mensaje de la plataforma, sin texto propio.

Acceptance del spec: al borrar o mover la última copia de una edición, la edición se borra
sola y, en cada libro cuyo marcado era el de esa edición, la marca pasa al más antiguo de los
que le quedan; un libro que se queda sin vínculos no tiene marca. Igual al borrar a mano una
edición sin copias.

### Lo que ya existe y no cambia

- `EditionTrigger` (before insert, before update, before delete, after update, after
  delete): en before delete, `LocationHandler.blockDeleteWithChildren(...)` rechaza borrar
  una edición con copias; en after, `EditionHandler.deleteEmptiedCollections(...)` borra la
  colección que queda vacía.
- `CopyTrigger` (after insert/update/delete) → `CopyHandler.deleteEditionsLeftWithoutCopies`
  borra con `delete as user` las ediciones que se quedan sin copias. Ese borrado lanza
  `EditionTrigger` (before delete y after delete) como uno a mano. `CopyHandler` no cambia.
- `BookOwnership.booksOfEditions(Set<Id> editionIds)` (rama 014): los `Book__c` de los
  `Book_Edition__c` de esas ediciones (vacío sin consulta si `editionIds` es vacío o nulo).
- `BookDefaultEdition.apply(Set<Id> bookIds)` (tareas 01 y 02): deja cada libro con
  exactamente un vínculo marcado (el marcado que ya tenía si le queda alguno; si no, el más
  antiguo; ninguno si no tiene vínculos) y guarda solo los que cambian, en
  `AccessLevel.USER_MODE`. Devuelve cuántos guardó.

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva. Sin
stub: los tests prueban solo por DML.

### 1. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done», todas en
**`EditionTriggerTest`** (existente): E1 nuevo; E2 amplía un test que ya existe.

Indicaciones para `test-writer`:

- Ediciones con `buildEdition` de la clase (`Skip_Copy_Guard__c = true`); libros con
  `Skip_Author_Guard__c = true` y `TestDataFactory.insertDefaultAuthor()` antes.
- Vínculos de partida con `Is_Default__c` explícito y coherente con la regla 1 (el primero de
  cada libro `true`, los demás `false`, cada uno en su propio `insert`, en el orden en que
  se nombran abajo).
- El valor se comprueba releyendo `Is_Default__c`; que un libro no tenga vínculos, con
  `SELECT COUNT() … WHERE Book__c = :id`.

### Existing tests to adjust

- `EditionTriggerTest.bulkDeleteBlocksOnlyEditionsWithCopies`: se amplía para que sea el test
  de 200 de esta tarea (una sola prueba de 200 por trigger). Se crean 100 libros; el libro k
  (k de 0 a 99) se vincula primero (un `insert` de 100 vínculos, todos con `Is_Default__c` =
  true) a la edición impar `2k + 1`, que se borra, y después (otro `insert` de 100, todos en
  false) a la edición par `2k`, que tiene copia y no se borra (200 ediciones, índices 0 a 199). Después del borrado se comprueba además que
  los 100 libros tienen exactamente un vínculo (el de su edición par) y que está en true. Las
  aserciones que ya tiene se quedan tal cual.

No se cambia nada más en métodos existentes. `CopyTriggerTest.bulkMoveDeletesEachSourceEdition`
pasa ahora también por este código (200 ediciones borradas solas, cada una con el único
vínculo de su libro): no se cambia, y vigila los límites de ese camino. Análisis parcial: el
resto de la suite se comprueba en el pre-push.

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                                                                                                        |
| --------------- | ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| E1              | Rojo en la aserción | El borrado en cascada no lanza el trigger de Libro-Edición: A2 y A3 se quedan en false. B y C pasan: son las guardas de la antología y del libro sin vínculos. |
| E2              | Rojo en la aserción | Los 100 vínculos que quedan siguen en false (las aserciones de antes pasan, como hoy).                                                                         |

No probado:

- El borrado automático de la edición al perder su última copia: `CopyHandler` la borra con
  `delete as user`, que lanza el mismo `EditionTrigger` que E1; es el mismo camino.
- El libro que se queda sin vínculos no tiene marca: no queda nada que marcar (libro C de E1
  es la guarda de que no falla).
- Borrar una edición con copias: lo rechaza la regla que ya existe y no borra vínculos.
- Todo o nada si el mantenimiento falla: plataforma.
- Restaurar desde la papelera: fuera del alcance.

### 3. Implementación

- **`EditionHandler`**: dos métodos públicos nuevos y un mapa estático privado
  `Map<Id, Set<Id>>` (edición → libros):
  - `rememberBooksOfDeletedEditions(List<Edition__c> oldRecords)` (before delete): guarda,
    para cada edición de `oldRecords`, los `Book__c` de sus `Book_Edition__c`, en una sola
    consulta `WITH USER_MODE` (los vínculos aún existen en before delete).
  - `restoreDefaultEditions(List<Edition__c> oldRecords)` (after delete): junta los libros
    guardados de las ediciones de `oldRecords`, los quita del mapa y, si hay alguno, llama a
    `BookDefaultEdition.apply(bookIds)`. Sin `try/catch` (todo o nada).
- **`EditionTrigger`**: en la rama before delete, después de
  `LocationHandler.blockDeleteWithChildren(...)`, `EditionHandler.rememberBooksOfDeletedEditions(Trigger.old)`;
  en la rama after, solo en delete y antes de `deleteEmptiedCollections`,
  `EditionHandler.restoreDefaultEditions(Trigger.old)`. Las demás llamadas no cambian.
- Si E1 muestra que en after delete los vínculos de la edición borrada todavía se ven en la
  consulta de `apply`, parar y avisar al owner: el diseño supone que ya no están.
- `CopyHandler`, `CopyTrigger`, `BookEditionHandler`, `BookEditionTrigger`, `BookService` y
  `BookDefaultEdition` no cambian.

## Definition of done

**Automatic checks (agent verifies, in order):**

Edición (`EditionTriggerTest`):

- [ ] E1 — Borrar a mano una antología sin copias: la edición E, sin copias, está vinculada a
      tres libros. A tiene A–E (true), A2 (false) y A3 (false); B tiene B0 (true) y B–E
      (false); C solo tiene C–E (true). Se borra E → A2 true y A3 false; B0 sigue true; C no
      tiene vínculos.
- [ ] E2 — Lote de 200 (test ampliado `bulkDeleteBlocksOnlyEditionsWithCopies`): se intenta
      borrar las 200 ediciones; las 100 impares (sin copias) se borran y las 100 pares (con
      copia) se rechazan → además de lo que ya comprueba, los 100 libros tienen exactamente un
      vínculo (el de su edición par), en true; sin pasar los límites.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Crear, editar o borrar vínculos directamente: tareas 01 y 02.
- `CopyHandler` y `CopyTrigger`.
- El script de datos existentes: tarea 04.
- `docs/behaviour/`: tarea 05.
- Papelera.
