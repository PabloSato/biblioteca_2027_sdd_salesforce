# Task 02 — edition-collection-cleanup

Branch: feat/empty-catalog-cleanup
Depends on: none
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Las colecciones (`Collection__c`) que se quedan sin ediciones se borran solas: al borrar
una edición (a mano o porque se borró sola al perder su última copia) o al cambiarle o
vaciarle la colección. Incluye la cadena copia → edición → colección.

## Context (spec slice)

Copiado del spec (`013-spec.md`). El ejecutor no necesita abrir el spec.

### Cuándo está vacía una colección

- Colección (`Collection__c`): ninguna edición (`Edition__c`) la tiene en
  `Edition__c.Collection__c`.

### Qué dispara la comprobación

- Se comprueba la colección **anterior** de una edición cuando:
  - la edición se borra (desde la interfaz, por API o por el propio borrado automático), o
  - la edición cambia o vacía su `Collection__c`.
- Si la colección anterior ha quedado vacía al final de la operación, se borra.
- Solo cuenta quedarse vacía: una colección que se crea o se edita sin contenido no se borra.
- Si en la misma operación una colección pierde una edición y gana otra, no se borra: cuenta
  cómo queda al final.
- Ejemplo: una edición pasa de la colección C1 a la C2, o se le vacía la colección: se
  comprueba C1.
- Una colección que se queda vacía por perder su última edición se borra, aunque la edición
  se haya borrado sola.

### Encadenado

- Al borrar la última copia de una edición, la edición se borra (comportamiento actual,
  `CopyHandler.deleteEditionsLeftWithoutCopies`, que no cambia); si era la última edición de
  su colección, se borra también la colección. Igual al borrar a mano una edición o al
  cambiarle o vaciarle la colección.

### Sin aviso

- El borrado automático es silencioso (owner): el borrado o el cambio se guarda como siempre,
  sin ningún mensaje, y la colección vacía desaparece (queda en la papelera). Igual que hoy
  se borra sola la edición.

### Si el borrado automático falla

- Todo o nada (owner): si una colección que se ha quedado vacía no se puede borrar, la
  operación que lo provocó (borrar la copia o la edición, o cambiarle el lookup) también
  falla con el mensaje de la plataforma y no se guarda nada de ella. Es el mismo
  comportamiento que ya tiene hoy la copia cuando su edición no se puede borrar.
- En una operación de varios registros falla la operación entera aunque solo una colección
  no se pueda borrar.

### Restaurar desde la papelera

- El borrado automático es un borrado normal (a la papelera). No hay lógica nueva al
  restaurar (owner): sin evento `after undelete`.

### Lo que ya existe y no cambia

- `CollectionTrigger` (before delete) bloquea borrar una colección con ediciones; el
  borrado automático solo actúa sobre colecciones ya vacías. Su mensaje no cambia.
- `EditionTrigger` (before delete) bloquea borrar una edición con copias.
- Para crear ediciones en un test hace falta `Skip_Copy_Guard__c = true`, `Pages__c` y
  `Edition_Type__c` (por ejemplo `'Pocket'`), como en los tests que ya hay. Con colección,
  `Collection_Number__c` es opcional; sin colección tiene que estar vacío (validación).

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva:
`LibraryManager` ya tiene `allowDelete` en `Collection__c`. Sin stub: los tests prueban solo
por DML.

### 1. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`CopyTriggerTest`** (existente): C1, C2 (ampliando un test que ya existe) y C4.
- **`EditionTriggerTest`** (existente): C3.
- La existencia se comprueba con `SELECT COUNT() … WHERE Id = :id`.

### Existing tests to adjust

- `CopyTriggerTest.bulkMoveDeletesEachSourceEdition`: se amplía para que sea el test de 200
  de la cadena (decisión del owner del 2026-12-25, `013-decisions.md`). Cada una de las 200
  ediciones de origen se crea con su propia colección (200 colecciones distintas), y la
  edición destino con otra colección propia. Se añaden las aserciones de C2. Las aserciones
  que ya tiene se quedan tal cual.

No se cambia nada más en métodos existentes. El agente principal leyó `CopyTriggerTest`,
`EditionTriggerTest`, `CollectionTriggerTest`, `BookServiceTest` y
`BookEditionTriggerTest`, y ninguno deja una colección vacía y después la consulta ni la
vuelve a borrar. Es un análisis parcial: el resto de la suite se comprueba en el pre-push.

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                                                                            |
| --------------- | ------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| C1              | Rojo en la aserción | Hoy la edición se borra, pero la colección se queda.                                                                               |
| C2              | Rojo en la aserción | Hoy las 200 ediciones se borran, pero las 200 colecciones se quedan (las aserciones de antes pasan).                               |
| C3              | Rojo en la aserción | Hoy cambiar la colección de la edición no borra la anterior.                                                                       |
| C4              | Pasa                | Guarda negativa: hoy no se borra nada; atrapa una implementación que borre la colección anterior sin mirar si le quedan ediciones. |

No probado:

- Borrar a mano una edición sin copias → su colección se comprueba: es el mismo
  `after delete` de `EditionTrigger` que ya ejecuta C1, cuando `CopyHandler` borra la
  edición.
- Vaciar la colección de una edición: mismo camino que cambiarla (C3).
- Intercambio de colecciones en el mismo update: la regla del estado final ya la prueba L4
  de la tarea 01, y aquí sale igual de consultar la base de datos en el `after`.
- Crear una colección vacía: no ejecuta nada nuevo.
- Todo o nada cuando el borrado automático falla: no se puede forzar desde un test sin
  código solo para tests. Es la plataforma, que deshace la operación cuando la excepción de
  DML no se captura, igual que hoy en `CopyHandler`.
- Restaurar desde la papelera: sin lógica nueva.

### 3. Implementación

- **`EditionHandler`**: método público nuevo `deleteEmptiedCollections(List<Edition__c>
oldRecords, Map<Id, Edition__c> newMap)` (`newMap` `null` en delete). Recoge el
  `Collection__c` anterior (no nulo) de cada edición borrada, o de cada edición cuyo
  `Collection__c` nuevo es distinto del anterior. Con una consulta `WITH USER_MODE`
  filtrada por esos Ids busca las colecciones sin ninguna edición y las borra con
  `delete as user`. Sin DML si no hay ninguna. Se actualiza el comentario de cabecera de la
  clase (hoy dice que solo se llama en before insert y before update).
- **`EditionTrigger`**: añadir `after update, after delete`. Nueva rama primera
  `if (Trigger.isAfter)` → `EditionHandler.deleteEmptiedCollections(Trigger.old,
Trigger.isDelete ? null : Trigger.newMap)`; las ramas before (bloqueo de borrado y reglas
  de guardado) siguen igual, como `else if`.
- `CopyHandler`, `CopyTrigger` y `CollectionTrigger` no cambian: la cadena sale sola,
  porque el `delete` de `CopyHandler` dispara el `after delete` de `EditionTrigger`.
- Sin `try/catch` (todo o nada). Sin SOQL ni DML dentro de bucles (lo vigila C2).

## Definition of done

**Automatic checks (agent verifies, in order):**

Copia (`CopyTriggerTest`):

- [ ] C1 — Cadena por borrado: la colección C solo tiene la edición E; E solo tiene una
      copia. Se borra la copia → E y C ya no existen.
- [ ] C2 — Lote de 200 (test ampliado `bulkMoveDeletesEachSourceEdition`): las 200 copias
      pasan, en un solo update, de sus 200 ediciones de origen (cada una con su colección) a
      la edición destino → además de lo que ya comprueba, ninguna de las 200 colecciones de
      origen existe y la colección de la edición destino existe; sin pasar los límites.
- [ ] C4 — Colección con más ediciones: C tiene las ediciones E1 (con una sola copia) y E2.
      Se borra la copia de E1 → E1 ya no existe; C y E2 existen.

Edición (`EditionTriggerTest`):

- [ ] C3 — Cambio de colección: C1 solo tiene la edición E1; C2 tiene la edición E2. E1 pasa
      a C2 → C1 ya no existe; C2 existe y E1 está en C2.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- Libros, sagas y universos: tarea 01.
- `docs/behaviour/`: tarea 03.
- `CopyHandler.deleteEditionsLeftWithoutCopies`, `CollectionTrigger` y sus mensajes.
- Limpiar las colecciones que ya están vacías en la org.
- Lógica al restaurar desde la papelera.
