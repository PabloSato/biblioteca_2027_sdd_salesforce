# Task 01 — book-saga-universe-cleanup

Branch: feat/empty-catalog-cleanup
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Las sagas (`Saga__c`) y los universos (`Universe__c`) que se quedan vacíos se borran
solos: al borrar un libro o cambiarle o vaciarle la saga o el universo propio, y al borrar
una saga o cambiarle o vaciarle el universo. Incluye la cadena libro → saga → universo.

## Context (spec slice)

Copiado del spec (`013-spec.md`). El ejecutor no necesita abrir el spec.

### Cuándo está vacío cada catálogo

- Saga (`Saga__c`): ningún libro (`Book__c`) la tiene en `Book__c.Saga__c`.
- Universo (`Universe__c`): ninguna saga la tiene en `Saga__c.Universe__c` y ningún libro la
  tiene en `Book__c.Universe__c` («Universo propio»).

### Qué dispara la comprobación

- Se comprueba el padre **anterior** de un hijo cuando:
  - el hijo se borra (desde la interfaz, por API o por el propio borrado automático), o
  - el hijo cambia o vacía su lookup a ese padre.
- Lookups que intervienen en esta tarea: `Book__c.Saga__c`, `Book__c.Universe__c`,
  `Saga__c.Universe__c`.
- Si el padre anterior ha quedado vacío al final de la operación, se borra.
- Solo cuenta quedarse vacío: una saga o un universo que se crean o se editan sin contenido
  no se borran.
- Si en la misma operación un padre pierde un hijo y gana otro, no se borra: cuenta cómo
  queda al final. Por ejemplo, si en una misma actualización el libro A pasa de la saga S1 a
  la S2 y el libro B de la S2 a la S1, no se borra ninguna de las dos.
- Ejemplos de padre anterior:
  - Un libro pasa de la saga S (del universo U) a tener U como universo propio: si S queda
    vacía se borra; U no, porque ahora tiene ese libro.
  - Una saga pasa del universo U1 al U2, o se le vacía el universo: se comprueba U1.
- Un universo que nunca tuvo contenido directo también se borra si se queda vacío por
  perder su último hijo. Ejemplo: el universo U solo tiene la saga S; al borrarse S (sola o
  a mano), U se borra. Una saga vacía que no ha perdido nada en la operación no se borra,
  aunque su universo sí se compruebe.

### Encadenado

- Al borrar el último libro de una saga se borra la saga; si con eso su universo queda
  vacío, también se borra el universo.
- Al borrar a mano una saga vacía, o al cambiarle o vaciarle el universo, se comprueba su
  universo anterior.

### Sin aviso

- El borrado automático es silencioso (owner): el borrado o el cambio del hijo se guarda como
  siempre, sin ningún mensaje, y el padre vacío desaparece (queda en la papelera).

### Si el borrado automático falla

- Todo o nada (owner): si una saga o un universo que se ha quedado vacío no se puede borrar,
  la operación que lo provocó (borrar el hijo o cambiarle el lookup) también falla con el
  mensaje de la plataforma y no se guarda nada de ella. Es el mismo comportamiento que ya
  tiene hoy la copia cuando su edición no se puede borrar (`CopyHandler`).
- En una operación de varios registros (por ejemplo, una carga por API que borra 200 libros)
  falla la operación entera aunque solo uno de los padres no se pueda borrar: no se guarda
  ningún cambio de los hijos ni se borra ningún padre, y sale el mensaje de la plataforma.

### Restaurar desde la papelera

- El borrado automático es un borrado normal (a la papelera). No hay lógica nueva al
  restaurar (owner): sin evento `after undelete`.

### Lo que ya existe y no cambia

- `SagaTrigger` (before delete) bloquea borrar una saga con libros; `UniverseTrigger`
  (before delete) bloquea borrar un universo con sagas o libros. El borrado automático solo
  actúa sobre padres ya vacíos, que esos bloqueos dejan pasar. Sus mensajes no cambian.
- `BookHandler.enforceSagaRules` (before insert/update): un libro con saga necesita
  `Saga_Number__c` y no puede tener `Universe__c`; un libro sin saga no puede tener número.
  Los tests deben crear los datos respetándolo.
- Autores y ubicaciones nunca se borran solos (fuera de alcance).

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva: no hay
campos nuevos, y `LibraryManager` ya tiene `allowDelete` en `Saga__c` y `Universe__c`. Sin
stub: los tests prueban solo por DML.

### 1. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`BookTriggerTest`** (existente): L1–L9.
- **`SagaTriggerTest`** (existente): G1–G2.
- Los libros se crean con `Skip_Author_Guard__c = true` y `TestDataFactory.insertDefaultAuthor()`
  antes, como en los tests que ya hay. Un libro de saga lleva `Saga_Number__c` y no lleva
  `Universe__c`.
- La existencia se comprueba con `SELECT COUNT() … WHERE Id = :id` (un registro en la
  papelera no sale en la consulta).
- **L9 es un segundo test de 200 en `BookTriggerTest`**, por decisión del owner
  (2026-12-25, `013-decisions.md`): el de renombrar 200 libros
  (`bulkRename200BooksToDistinctTitlesSavesAll`) se queda tal cual.

### Existing tests to adjust

Ninguno conocido. Lo comprobó el agente principal leyendo `BookTriggerTest`,
`SagaTriggerTest`, `UniverseTriggerTest`, `BookServiceTest` y `BookEditionTriggerTest`.
Ninguno deja una saga o un universo vacío y después lo consulta ni lo vuelve a borrar. Es
un análisis parcial: el resto de la suite se comprueba en el pre-push.

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                                                                    |
| --------------- | ------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| L1              | Rojo en la aserción | Hoy borrar el libro no toca la saga ni el universo.                                                                        |
| L2              | Pasa                | Guarda negativa: hoy no se borra nada; atrapa una implementación que borre la saga anterior sin mirar si le quedan libros. |
| L3              | Rojo en la aserción | Hoy cambiar la saga no borra la anterior.                                                                                  |
| L4              | Pasa                | Guarda negativa: atrapa una implementación que decida con `Trigger.old` en vez de con el estado final.                     |
| L5              | Rojo en la aserción | Hoy borrar el libro no toca su universo propio.                                                                            |
| L6              | Rojo en la aserción | Hoy la saga S se queda (la aserción de U pasa ya).                                                                         |
| L7              | Rojo en la aserción | Hoy S1 se queda; U ya se queda (atrapa un universo que solo mire sagas).                                                   |
| L8              | Rojo en la aserción | Hoy S1 se queda; S0 y U ya se quedan (atrapa borrar las sagas vacías del universo).                                        |
| L9              | Rojo en la aserción | Hoy las 200 sagas y los 200 universos se quedan.                                                                           |
| G1              | Rojo en la aserción | Hoy cambiar el universo de la saga no borra el anterior.                                                                   |
| G2              | Pasa                | Guarda negativa: atrapa una implementación que compruebe el universo en cualquier edición de la saga.                      |

No probado:

- Borrar a mano una saga vacía → su universo se comprueba: es el mismo `after delete` de
  `SagaTrigger` que ya ejecuta L1, cuando el sistema borra la saga.
- Vaciar el lookup (saga del libro, universo propio, universo de la saga): es el mismo
  camino que cambiarlo (L3, G1); el padre anterior se compara igual.
- Crear una saga o un universo vacío: no ejecuta nada nuevo (no hay lógica en insert).
- Todo o nada cuando el borrado automático falla: un padre vacío no se puede hacer fallar
  desde un test sin código solo para tests. Es la plataforma, que deshace la operación
  cuando la excepción de DML no se captura, igual que hoy en `CopyHandler`, que tampoco tiene
  test de esto.
- Restaurar desde la papelera: sin lógica nueva.

### 3. Implementación

- **`UniverseHandler`** (clase nueva, `with sharing`, con su
  `UniverseHandler.cls-meta.xml` copiado de `CopyHandler.cls-meta.xml`, `apiVersion` 68.0):
  `public static void deleteIfEmpty(Set<Id> universeIds)`. Ignora `null`. Con una sola
  consulta `WITH USER_MODE`, filtrada por esos Ids, busca los universos sin ninguna
  `Saga__c` ni ningún `Book__c` que los tenga en `Universe__c`, y los borra con
  `delete as user`. Sin DML si no hay ninguno.
- **`SagaHandler`** (clase nueva, `with sharing`, con su `-meta.xml` igual):
  `public static void deleteEmptiedUniverses(List<Saga__c> oldRecords, Map<Id, Saga__c>
newMap)`. `newMap` es `null` en delete. Recoge el `Universe__c` anterior (no nulo) de
  cada saga borrada, o de cada saga cuyo `Universe__c` nuevo es distinto del anterior, y
  llama a `UniverseHandler.deleteIfEmpty`.
- **`BookHandler`**: método público nuevo `deleteEmptiedSagasAndUniverses(List<Book__c>
oldRecords, Map<Id, Book__c> newMap)` (`newMap` `null` en delete). Recoge, igual que
  arriba, el `Saga__c` anterior y el `Universe__c` anterior de cada libro borrado o cuyo
  lookup ha cambiado. En este orden:
  1. busca, con una consulta `WITH USER_MODE` filtrada por esos Ids, las sagas sin ningún
     libro, y las borra con `delete as user`. Ese borrado dispara `SagaTrigger`, que
     comprueba los universos de esas sagas;
  2. después llama a `UniverseHandler.deleteIfEmpty` con los universos propios anteriores.
     Va después, y consulta de nuevo, para no intentar borrar un universo que el paso 1 ya
     ha borrado.
- **`BookTrigger`**: añadir `after update, after delete`. La rama `Trigger.isAfter` pasa a
  ser: en insert, `BookAuthorHandler.linkDefaultAuthor(Trigger.new)` como hoy; en update y
  delete, `BookHandler.deleteEmptiedSagasAndUniverses(Trigger.old, Trigger.isDelete ? null :
Trigger.newMap)`. Las ramas before no cambian.
- **`SagaTrigger`**: añadir `after update, after delete`. Nueva rama primera
  `if (Trigger.isAfter)` → `SagaHandler.deleteEmptiedUniverses(Trigger.old,
Trigger.isDelete ? null : Trigger.newMap)`; las ramas before (bloqueo de borrado y
  `RecordNameUniqueness`) siguen igual, como `else if`.
- `UniverseTrigger` no cambia.
- Sin `try/catch`: si un borrado automático falla, la excepción sube y la plataforma
  deshace la operación entera (todo o nada, decisión del owner).
- El estado final sale solo: los `after` consultan la base de datos con los cambios de toda
  la operación ya aplicados.
- Sin SOQL ni DML dentro de bucles (lo vigila L9). Comentarios de método como en
  `CopyHandler` y `EditionHandler`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Libro (`BookTriggerTest`):

- [ ] L1 — Cadena por borrado: el universo U solo tiene la saga S; S solo tiene el libro A.
      Se borra A → S y U ya no existen.
- [ ] L2 — Saga con más libros: S tiene los libros A y B. Se borra A → S sigue existiendo.
- [ ] L3 — Cambio de saga: S1 solo tiene el libro A; S2 tiene el libro B. A pasa a S2 (con
      un número distinto del de B) → S1 ya no existe; S2 existe y A está en S2.
- [ ] L4 — Intercambio en el mismo update: A está en S1 y B en S2 (cada uno es el único de
      su saga, los dos con número 1). En una sola actualización A pasa a S2 y B a S1 → las
      dos sagas siguen existiendo.
- [ ] L5 — Universo propio: el universo U solo tiene el libro A (`Universe__c` = U, sin
      saga). Se borra A → U ya no existe.
- [ ] L6 — De saga a universo propio: U solo tiene la saga S; S solo tiene el libro A. A se
      actualiza a `Saga__c` vacío, `Saga_Number__c` vacío y `Universe__c` = U → S ya no
      existe; U existe.
- [ ] L7 — Universo con libro propio: U tiene la saga S1 (solo con el libro A) y el libro X
      con `Universe__c` = U. Se borra A → S1 ya no existe; U existe.
- [ ] L8 — Saga vacía del mismo universo: U tiene la saga S1 (solo con el libro A) y la
      saga S0, sin libros. Se borra A → S1 ya no existe; S0 y U existen.
- [ ] L9 — Lote de 200: 200 universos, cada uno con una sola saga, y cada saga con un solo
      libro. Se borran los 200 libros en un solo `delete` → los 200 borrados con éxito;
      ninguna de las 200 sagas ni de los 200 universos existe; sin pasar los límites.

Saga (`SagaTriggerTest`):

- [ ] G1 — Cambio de universo: U1 solo tiene la saga S (sin libros); U2 tiene otra saga. S
      pasa a U2 → U1 ya no existe; U2 existe; S existe y está en U2.
- [ ] G2 — Editar una saga sin cambiar el universo: U solo tiene la saga S, sin libros. Se
      cambia el nombre de S → S y U siguen existiendo.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] En la org, borrar el último libro de una saga de un universo sin más contenido borra
      la saga y el universo (los dos aparecen en la papelera).

## Out of scope for this task

- Ediciones y colecciones (`Edition__c`, `Collection__c`, `Copy__c`): tarea 02.
- `docs/behaviour/`: tarea 03.
- `UniverseTrigger`, los bloqueos de borrado y sus mensajes.
- Autores y ubicaciones.
- Limpiar las sagas y los universos que ya están vacíos en la org.
- Lógica al restaurar desde la papelera.
