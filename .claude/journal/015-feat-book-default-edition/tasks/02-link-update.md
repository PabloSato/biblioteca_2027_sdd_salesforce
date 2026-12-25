# Task 02 — link-update

Branch: feat/book-default-edition
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

«Por defecto» (`Book_Edition__c.Is_Default__c`) se mantiene también al editar un
Libro-Edición: marcarlo o desmarcarlo a mano, cambiarle el libro o editar cualquier otro
campo, con la clase `BookDefaultEdition` de la tarea 01.

## Context (spec slice)

Copiado del spec (`015-spec.md`). El ejecutor no necesita abrir el spec.

### Modelo que interviene

- `Book_Edition__c` (Libro-Edición, «el vínculo»): une un libro con una edición, N:M.
  `Edition__c` es master-detail sin reparenting (no se puede cambiar); `Book__c` es un lookup
  obligatorio que sí se puede cambiar. El mismo libro no puede estar dos veces en una
  edición.
- `Is_Default__c` (tarea 01): Checkbox «Por defecto», editable a mano; `LibraryManager` lo
  lee y edita.

### Reglas (las de esta tarea: editar vínculos)

1. Todo libro con ediciones tiene exactamente un vínculo marcado. Un libro sin ediciones no
   tiene ninguno.
2. Al marcar otro a mano, el anterior se desmarca solo.
3. Al desmarcar el marcado sin marcar otro, la marca pasa al más antiguo de los demás. Si es
   el único, se vuelve a marcar solo.

- Al editar un vínculo (aunque solo cambie otro campo), su libro, y el de origen si cambia de
  libro, quedan cumpliendo la regla 1, aunque antes no la cumplieran (por ejemplo, tras
  restaurar algo de la papelera).
- Si en una misma actualización quedan marcados a mano dos o más vínculos del mismo libro,
  gana el más antiguo de ellos; los demás de esa operación quedan desmarcados, y el que
  estaba marcado antes se desmarca solo. La operación no falla.
- «El más antiguo» es el vínculo con la `CreatedDate` del propio vínculo más antigua; a igual
  fecha, gana el de Id menor.

### Cambio de libro de un vínculo

- Libro de destino con un vínculo marcado: el vínculo que llega queda desmarcado y el destino
  conserva el suyo (como la regla 3), aunque el vínculo viniera marcado.
- Excepción: si en el mismo guardado se cambia el libro y `Is_Default__c` pasa de false a
  true, cuenta como marcado a mano (regla 4): el vínculo que llega queda marcado y el que
  estaba marcado en el destino se desmarca solo.
- Libro de destino sin otros vínculos: el vínculo que llega queda marcado solo (regla 2),
  aunque viniera desmarcado.
- Libro de origen: si el vínculo que se va era su marcado, la marca pasa al más antiguo de
  los que le quedan (como la regla 6); si no le queda ninguno, se queda sin marca.

### Reglas generales

- Todas las reglas funcionan con varios registros a la vez, en lotes de 200.
- Si el mantenimiento de la marca falla, falla la operación entera (editar el vínculo) con
  el mensaje de la plataforma, sin texto propio.

### Lo que ya existe (tarea 01)

- `BookDefaultEdition` (`public with sharing`):
  - `public static Boolean saving`: true mientras la clase guarda sus propios cambios de
    `Book_Edition__c`; el trigger se salta el mantenimiento mientras tanto.
  - `public static Integer apply(Set<Id> bookIds)` → `apply(bookIds, new Set<Id>())`.
  - `public static Integer apply(Set<Id> bookIds, Set<Id> markedIds)`: para cada libro con
    vínculos elige un ganador (1. el más antiguo de los suyos que están en `markedIds`; 2. si
    no, el más antiguo de los marcados; 3. si no, el más antiguo de todos), deja true solo en
    él y guarda, con `saving` = true y `AccessLevel.USER_MODE`, solo los vínculos que
    cambian. Devuelve cuántos guardó. Lo prueba `BookDefaultEditionTest` (D1).
- `BookEditionHandler.maintainDefaultEdition(newRecords, oldRecords)`: en insert y delete
  llama a `apply`; en update no hace nada todavía; con `saving` = true, nada.
- `BookEditionTrigger`, rama after: `recalculateBookOwnership(Trigger.new, Trigger.old)` y,
  si no es update, `maintainDefaultEdition(Trigger.new, Trigger.old)`.
- Los tests T1–T8 de `BookEditionTriggerTest` y D1 de `BookDefaultEditionTest` siguen
  pasando sin cambios.

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva. Sin
stub: los tests prueban solo por DML.

### 1. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done», todas en
**`BookEditionTriggerTest`** (existente): U1–U8.

Indicaciones para `test-writer`:

- Datos como en los tests de la tarea 01: libros con `Skip_Author_Guard__c = true` y
  `TestDataFactory.insertDefaultAuthor()` antes; ediciones con `Skip_Copy_Guard__c = true`,
  `Pages__c` y `Edition_Type__c`; vínculos de partida con `Is_Default__c` explícito y
  coherente con la regla 1 (el primero de cada libro `true`, los demás `false`, cada uno en
  su propio `insert`, en el orden en que se nombran abajo).
- El estado de partida que incumple la regla 1 (U8) se monta con
  `BookDefaultEdition.saving = true` durante sus `insert`, vuelto a `false` antes del acto.
- «Más antiguo» en estos tests sale del empate de fecha y del orden de Ids (orden de
  inserción): no hace falta `Test.setCreatedDate` (el criterio por fecha ya lo prueba T6).
- Cada update escribe solo `Id` y los campos que el criterio dice que cambian.
- El valor se comprueba releyendo `Is_Default__c` de cada vínculo afectado.

### Existing tests to adjust

Ninguno. Los tests de update que ya existen en `BookEditionTriggerTest`
(`changingLinkBookRecalculatesOldAndNewBook`, `changingBookToOneAlreadyInEditionIsRejected`,
`manualUniqueKeyIsOverwritten`) no consultan `Is_Default__c` ni cuentan DML; el primero
cambia el libro de un vínculo y ahora además mueve la marca, sin afectar a sus aserciones.
Análisis parcial: el resto de la suite se comprueba en el pre-push.

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                               |
| --------------- | ------------------- | --------------------------------------------------------------------- |
| U1              | Rojo en la aserción | Nadie mantiene la marca en update: L1 sigue en true junto a L2.       |
| U2              | Rojo en la aserción | L1 queda en false y nadie pasa la marca: ningún vínculo de A marcado. |
| U3              | Rojo en la aserción | L1 queda en false.                                                    |
| U4              | Rojo en la aserción | X llega a B en true junto a B1, y A2 sigue en false.                  |
| U5              | Rojo en la aserción | X llega en true, pero B1 sigue en true.                               |
| U6              | Rojo en la aserción | X llega a B en false y nadie lo marca.                                |
| U7              | Rojo en la aserción | L1, L2 y L3 se quedan en true.                                        |
| U8              | Rojo en la aserción | Editar L2 sin cambiar nada no marca a L1.                             |

No probado:

- Bulk de 200: una sola prueba de 200 por trigger, ya en la tarea 01 (T8).
- Editar un vínculo sin cambiar nada en un libro que ya cumple la regla 1: no cambia nada.
- Desmarcar y cambiar de libro a la vez: es la combinación de U2 (origen) y U6 (destino),
  sin decisión propia.
- Cambiar de libro un vínculo no marcado: el origen conserva su marcado, sin nada que
  decidir.
- Todo o nada si el mantenimiento falla: plataforma, como en la tarea 01.
- Que el update propio de `BookDefaultEdition` no vuelva a lanzar el mantenimiento: si lo
  hiciera, el segundo pase no cambiaría nada; lo vigila el límite de DML, no un test.

### 3. Implementación

- **`BookDefaultEdition`**: el método de dos parámetros pasa a
  `public static Integer apply(Set<Id> bookIds, Set<Id> markedIds, Set<Id> unmarkedIds, Set<Id> arrivedIds)`
  (nulos valen como vacíos). La elección del ganador de cada libro queda así:
  1. si alguno de sus vínculos está en `markedIds`, el más antiguo de esos;
  2. si no, si alguno de los que **no** están en `arrivedIds` está marcado, el más antiguo de
     esos marcados;
  3. si no, el más antiguo de los que **no** están en `unmarkedIds`; y si todos están en
     `unmarkedIds`, el más antiguo de todos.

  El resto (una consulta, guardar solo lo que cambia con `saving` = true y
  `AccessLevel.USER_MODE`, devolver cuántos) no cambia. `apply(Set<Id> bookIds)` llama a la
  versión de cuatro con conjuntos vacíos. No queda versión de dos parámetros; la llamada de
  `BookEditionHandler` en insert pasa a la de cuatro con `unmarkedIds` y `arrivedIds` vacíos.

- **`BookEditionHandler.maintainDefaultEdition`**: en update (los dos parámetros con
  valor; `Trigger.new` y `Trigger.old` emparejados por posición), para **cada** vínculo
  actualizado, cambie lo que cambie:
  - reúne su `Book__c` nuevo y, si cambió, también el antiguo;
  - `markedIds`: los que pasan de `Is_Default__c` false a true;
  - `unmarkedIds`: los que pasan de true a false;
  - `arrivedIds`: los que cambian de `Book__c` y no están en `markedIds`.

  Quita los nulos y llama a `BookDefaultEdition.apply(bookIds, markedIds, unmarkedIds,
arrivedIds)`. Con `saving` = true sigue sin hacer nada.

- **`BookEditionTrigger`**: en la rama after, `maintainDefaultEdition(Trigger.new,
Trigger.old)` se llama ya en insert, update y delete (se quita la condición «si no es
  update»). La rama before y `recalculateBookOwnership` no cambian.
- `BookService`, `BookOwnership`, `CopyHandler`, `EditionHandler` y sus triggers no cambian.

## Definition of done

**Automatic checks (agent verifies, in order):**

Libro-Edición (`BookEditionTriggerTest`):

- [ ] U1 — Marcar otro a mano: A tiene L1 (true) y L2 (false). L2 pasa a true → L2 true y
      L1 false.
- [ ] U2 — Desmarcar el marcado: A tiene L1 (true), L2 (false) y L3 (false). L1 pasa a
      false → L2 true; L1 y L3 false.
- [ ] U3 — Desmarcar el único: A solo tiene L1 (true). L1 pasa a false → L1 true.
- [ ] U4 — Cambiar de libro el marcado a un destino con marcado: A tiene X (true) y A2
      (false); B tiene B1 (true). X pasa a B sin tocar `Is_Default__c` → X false y B1 true;
      A2 true.
- [ ] U5 — Cambiar de libro y marcar en el mismo guardado: A tiene A1 (true) y X (false); B
      tiene B1 (true). X pasa a B con `Is_Default__c` = true → X true y B1 false; A1 sigue
      true.
- [ ] U6 — Llegar a un libro sin vínculos: A tiene A1 (true) y X (false); B no tiene
      vínculos. X pasa a B → X true; A1 sigue true.
- [ ] U7 — Dos marcados en la misma actualización: A tiene L1 (true), L2 (false) y L3
      (false). En un solo `update`, L2 y L3 pasan a true → L2 true; L1 y L3 false.
- [ ] U8 — Editar sin cambiar nada arregla el libro (montado con `saving` = true): A tiene L1
      y L2, los dos en false. Se hace `update` de L2 solo con su Id → L1 true y L2 false.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Borrar ediciones, a mano o solas al perder su última copia: tarea 03.
- El script de datos existentes: tarea 04.
- `docs/behaviour/`: tarea 05.
- Metadata, `LibraryManager`, `BookService`, `BookOwnership`, la regla «un libro solo una
  vez en cada edición».
- Papelera.
