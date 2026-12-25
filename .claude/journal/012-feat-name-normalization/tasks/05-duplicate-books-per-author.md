# Task 05 — duplicate-books-per-author

Branch: feat/name-normalization
Depends on: 02, 04
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Un autor (salvo VV.AA.) no puede estar vinculado a dos libros con el mismo
`Book__c.Normalized_Name__c`: se bloquea en `Book_Author__c` (alta y cambio de autor) y en
`Book__c` (cambio de título), con los mensajes del spec, y `BookService.createBook` deshace
el alta entera cuando algún Libro-Autor falla por esta regla.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las decisiones del owner del 2026-12-22. El
ejecutor no necesita abrir el spec.

De las tareas anteriores (ya entregadas cuando empieza esta):

- Tarea 04: `Book__c.Normalized_Name__c` («Título normalizado», Text 81) se calcula en
  cada insert y update de libro en `BookHandler.trimAndRequireTitle`, y `Book__c.Name`
  queda en title case. Un título vacío o solo con espacios ya se rechaza con «El título es
  obligatorio.» en `Name`, y su normalizado es `null`.
- Tarea 02: `Author__c.Name` queda en title case (visible). VV.AA. es el `Author__c` con
  `Code__c` = `VVAA` (`BookAuthorHandler.findDefaultAuthorId()` ya lo encuentra).

### Libros duplicados

- Un autor no puede estar vinculado (`Book_Author__c`) a dos libros con el mismo título
  normalizado.
- Excepción: VV.AA. (`Author__c` con `Code__c` = `VVAA`) no cuenta.
- Se comprueba al crear un vínculo, al cambiar su autor y al cambiar el título de un libro
  que ya tiene autores, también entre registros del mismo lote.
- El error sale en castellano y dice qué autor y qué título chocan. Owner, 2026-12-22:
  - Al crear un `Book_Author__c` o cambiarle el autor: error del registro (no del campo
    Autor, que ya usa «Este autor ya está en este libro.»): «{Autor} ya tiene otro libro
    con este título: «{Título}».», con `{Autor}` = `Name` visible del autor y `{Título}` =
    título visible del libro que ya tenía.
  - Al cambiar el título de un libro con autores: error en el campo Título. Con un solo
    autor que choca, el mismo texto. Con varios, un solo mensaje que los enumera por orden
    alfabético de autor, separados por «; »: «Ya hay otros libros con este título: Ana
    Pérez («La Isla»); Luis Gil («La isla»).». Un título vacío no se comprueba como
    duplicado (ya lleva «El título es obligatorio.»).
  - En una misma carga gana el primero y se rechazan los siguientes; el mensaje nombra el
    título del libro del primero.

### Alta de libro completo (`BookService.createBook`)

- Owner, 2026-12-22 (opción B): si al menos un Libro-Autor del alta falla por la regla de
  libro duplicado, el alta se deshace entera: no queda el libro, ni ninguno de sus
  Libro-Autor, ni VV.AA., ni la edición. El resultado trae `bookId` vacío, en `errors` el
  mensaje de duplicado de cada autor que choca y en `authorFailures` esos autores con el
  mismo mensaje. Nunca lanza una excepción.
- Los fallos de Libro-Autor por otras causas (rol no válido, autor repetido en la lista,
  etc.) siguen como hoy: los demás se quedan y, si no se guarda ninguno, se vincula VV.AA.
- `createEdition` no cambia.

### Impacto en lo que ya existe (spec)

- `Book__c` — hoy dos libros pueden llamarse igual → sigue siendo así salvo por esta regla.
- `Book__c` — VV.AA. al crear con «Saltar control de autor» → VV.AA. no cuenta para
  duplicados, así que no choca.
- `Book_Author__c` — «Un autor solo una vez en cada libro» (error en el campo Autor) → se
  respeta: el error de libro duplicado va como error del registro.
- `Book_Author__c` — «Sustituir VV.AA.» y «Borrar el último autor» → crean vínculos de
  VV.AA., que no cuentan para duplicados.

### Restaurar desde la papelera

- Fuera de alcance (owner, 2026-12-22): restaurar no comprueba el libro duplicado. Un
  libro duplicado restaurado tampoco da error al volver a guardarlo mientras no cambie su
  título normalizado (la regla B solo se comprueba cuando cambia). Se documenta así en la
  tarea 07.

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva (no
hay campos ni permisos nuevos) y sin stub: los tests prueban por DML y por
`BookService.createBook`, que ya existe.

### 1. Reglas exactas (las dos comprobaciones)

«Choque» = el mismo autor (no VV.AA.) vinculado a **otro** libro (Id distinto) cuyo
`Normalized_Name__c` es igual al del libro comprobado. El mismo libro nunca choca consigo
mismo: el autor repetido en un mismo libro es la regla «Este autor ya está en este libro.»,
que no cambia.

**A. `Book_Author__c`** (before insert y before update):

- Se comprueba en insert, y en update solo si cambia `Author__c`.
- Se ignoran los vínculos cuyo autor es VV.AA. y los registros que ya traen un error de
  otra regla en el mismo guardado (no se comprueban ni cuentan como «primero» del lote).
- Se compara contra los vínculos ya guardados en la org y contra los anteriores del mismo
  lote (en el orden de `Trigger.new`): el primero gana.
- Error del registro (`addError` sin campo): «{Autor} ya tiene otro libro con este título:
  «{Título}».», `{Autor}` = `Author__c.Name`, `{Título}` = `Book__c.Name` del otro libro
  (el guardado o el del primero del lote). Si el autor choca con varios libros a la vez
  (solo posible con datos anteriores a la regla), se nombra el de `Name` menor en orden
  alfabético.

**B. `Book__c`** (before update, después de `trimAndRequireTitle` para usar el
normalizado nuevo):

- Se comprueba solo si el normalizado nuevo no está vacío y es distinto del anterior
  (`TextNormalizer.normalize` del `Name` viejo). Un cambio que solo toca mayúsculas o
  acentos no se comprueba.
- Se ignoran VV.AA. y los libros que ya traen un error de otra regla en el mismo guardado.
- Por cada autor del libro (sus `Book_Author__c` guardados) se busca choque contra los
  demás libros de la org (con su normalizado guardado) y contra los libros anteriores del
  mismo lote (con su normalizado nuevo): el primero gana.
- Error en `Name` (`addError(Book__c.Name, …)`):
  - un autor que choca: «{Autor} ya tiene otro libro con este título: «{Título}».»;
  - varios: «Ya hay otros libros con este título: {Autor1} («{Título1}»); {Autor2}
    («{Título2}»).», autores por orden alfabético de `Name`, separados por «; », con el
    punto final después del último paréntesis;
  - `{Título}` como en A (título visible del otro libro; si son varios, el menor en orden
    alfabético).

Los mensajes van como constantes de su clase, como el resto de mensajes del proyecto.

### 2. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`BookAuthorTriggerTest`** (existente): D1–D5.
- **`BookTriggerTest`** (existente): T1–T5.
- **`BookServiceTest`** (existente): S1.
- VV.AA. y los autores se crean con los helpers que ya usen esos tests o `TestDataFactory`.
- Lote de 200 (D5, T5): uno por trigger, nunca dos. Si el test de 200 que ya tiene el
  trigger no pasa por la regla nueva (en `BookTrigger`, un insert no la ejecuta: la
  regla B solo corre en update), se amplía ese mismo test para que la ejecute, sin
  quitarle lo que ya comprueba. Si no existe, se crea.
- **Localizar y ajustar los tests existentes afectados.** El hook `guard-bash.py` impide
  al agente principal buscar en los tests por shell, así que esta búsqueda la hace
  `test-writer`. Candidatos: `BookAuthorTriggerTest`, `BookTriggerTest`, `BookServiceTest`,
  `BookEditionTriggerTest`, `EditionTriggerTest`, `CopyTriggerTest`,
  `BookListItemTriggerTest`, `BookListItemLinkTriggerTest`,
  `BookListThreadItemTriggerTest` y `TestDataFactory`. `test-writer` busca los que vinculan
  un mismo autor (que no sea VV.AA.) a dos libros con el mismo título normalizado (p. ej.
  varios libros «Libro» del mismo autor, o un helper que crea N libros con el mismo título
  y el mismo autor), o renombran un libro a un título que otro libro del mismo autor ya
  tiene. Solo cambia los títulos de los datos para que no choquen, sin debilitar
  aserciones ni borrar casos. Devuelve la lista de clases y métodos tocados, y el
  ejecutor la apunta en `012-decisions.md`.

### Existing tests to adjust

Owner, 2026-12-25: D5 y T5 son el único test de 200 de su trigger, así que se eliminan los
dos de 200 anteriores, que probaban el borrado:

- `BookAuthorTriggerTest.bulkDeleteLastAuthorsLinksDefaultAuthorPerBook`: eliminar el
  método entero. Si un helper privado queda sin uso por ello, eliminarlo también.
- `BookTriggerTest.bulkDeleteBlocksOnlyBooksWithEditions`: eliminar el método entero. Si un
  helper privado queda sin uso por ello, eliminarlo también.

No se cambia nada más en métodos existentes.

### 3. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)            | Esperado en red     | Por qué                                                                                       |
| -------------------------- | ------------------- | --------------------------------------------------------------------------------------------- |
| D1                         | Rojo en la aserción | Hoy el vínculo se guarda: no hay regla.                                                       |
| D2                         | Rojo en la aserción | Igual: el cambio de autor se guarda.                                                          |
| D3                         | Pasa                | Guarda negativa: VV.AA. hoy no se bloquea; atrapa una implementación que no excluya VV.AA.    |
| D4                         | Rojo en la aserción | Hoy se guardan los dos vínculos del lote.                                                     |
| D5                         | Pasa                | Guarda de límites: hoy no hay regla y los 200 se guardan; atrapa SOQL o DML dentro de bucles. |
| T1                         | Rojo en la aserción | Hoy el cambio de título se guarda.                                                            |
| T2                         | Rojo en la aserción | Igual que T1; además fija el formato de varios autores.                                       |
| T3                         | Rojo en la aserción | Hoy se guardan los dos libros del lote.                                                       |
| T4                         | Pasa                | Guarda negativa: hoy no hay regla; atrapa una regla B que no excluya VV.AA.                   |
| T5                         | Pasa                | Igual que D5.                                                                                 |
| S1                         | Rojo en la aserción | Hoy el libro y el otro Libro-Autor se quedan y `bookId` viene relleno.                        |
| Tests existentes ajustados | Pasa                | Solo cambian datos para no chocar; hoy no hay regla.                                          |

No probado:

- Título vacío al renombrar: no puede chocar (ningún otro libro tiene normalizado vacío) y
  ya lo rechaza «El título es obligatorio.», cubierto en la tarea 04.
- Libro-Autor que choca a la vez con «Este autor ya está en este libro.»: dos reglas, cada
  una con su test; la de duplicados ignora el registro ya rechazado (sin test de
  precedencia, el error de la otra regla no cambia).
- Fallos de Libro-Autor por otras causas en `createBook`: siguen como hoy y ya los cubren
  los tests existentes de `BookServiceTest`.
- `createBook` nunca lanza: ya cubierto.

### 4. Implementación

- `BookAuthorHandler`: método público nuevo `blockDuplicateBookTitles(List<Book_Author__c>
records, Map<Id, Book_Author__c> oldMap)` con la regla A. En `BookAuthorTrigger` se
  llama en before insert y before update, justo después de
  `enforceOneLinkPerAuthorAndBook` (para ver sus errores) y antes de
  `consumeReplaceFlag`.
- `BookHandler`: método público nuevo `blockDuplicateTitlesPerAuthor(List<Book__c>
records, Map<Id, Book__c> oldMap)` con la regla B. En `BookTrigger` se llama solo en
  before update, después de `trimAndRequireTitle` y de `enforceSagaRules`.
- Consultas acotadas (`WHERE` por autores y normalizados del lote) y `WITH USER_MODE`; sin
  SOQL ni DML dentro de bucles (lo vigila el test de 200).
- Cómo sabe el servicio qué vínculos fallaron por duplicado, sin comparar el texto del
  mensaje (todos los `addError` dan el mismo `StatusCode`, así que tampoco sirve):
  - `BookAuthorHandler` tiene una variable estática pública nueva
    `Map<String, String> duplicateTitleRejections`, con clave `Book__c` + `|` +
    `Author__c` (Ids de 18) y valor el mensaje de duplicado. `blockDuplicateBookTitles`
    añade una entrada por cada vínculo que rechaza. Nada más la escribe ni la lee, salvo el
    servicio.
  - Se queda en el mapa aunque Salesforce reintente el insert parcial con los registros
    restantes (el trigger vuelve a ejecutarse, pero solo con los que no fallaron).
- `BookService.buildBook`: vacía `BookAuthorHandler.duplicateTitleRejections` justo antes
  de `insertAuthorLinks`. Después, un vínculo fallido es de duplicado si su clave
  `Book__c|Author__c` está en el mapa. Si hay alguno → `Database.rollback(savepoint)`,
  `bookId` `null`, sin `edition` y sin vincular VV.AA.; `errors` = el mensaje del mapa,
  una vez por autor que choca, en el orden de `authors`; `authorFailures` = esos autores,
  uno por autor (el primer vínculo suyo de la lista), con su rol y ese mismo mensaje. Si
  un autor sale repetido en la lista, cuenta una sola vez. Sin fallos de duplicado, todo
  sigue como hoy. Se actualiza el comentario de `createBook`.
- `createEdition` no cambia.

## Definition of done

**Automatic checks (agent verifies, in order):**

Libro-Autor (`BookAuthorTriggerTest`):

- [ ] D1 — Alta: el autor «Ana Pérez» ya tiene el libro «La Isla»; se vincula a otro libro
      «la isla» → rechazado con el error del registro «Ana Pérez ya tiene otro libro con este
      título: «La Isla».»; el campo Autor no lleva error.
- [ ] D2 — Cambio de autor: un vínculo de «la isla» con otro autor se cambia a «Ana
      Pérez» → rechazado con el mismo mensaje.
- [ ] D3 — VV.AA.: VV.AA. vinculado a dos libros «La Isla» → los dos vínculos se guardan.
- [ ] D4 — Lote: en un mismo insert, «Ana Pérez» se vincula a «La Isla» y a «la isla»
      (dos libros sin otros autores que choquen) → el primero se guarda; el segundo se rechaza
      con «Ana Pérez ya tiene otro libro con este título: «La Isla».».
- [ ] D5 — Lote de 200: un insert de 200 `Book_Author__c` de autores que no son VV.AA., a
      libros con títulos normalizados distintos → los 200 se guardan sin pasar los límites.

Libro (`BookTriggerTest`):

- [ ] T1 — Cambio de título, un autor: «Ana Pérez» tiene «La Isla» y «El Faro»; «El
      Faro» se renombra a «la isla» → rechazado con «Ana Pérez ya tiene otro libro con este
      título: «La Isla».» en `Name`.
- [ ] T2 — Varios autores: un libro de «Luis Gil» y «Ana Pérez» se renombra a «la isla»;
      «Ana Pérez» tiene un libro «La Isla» y «Luis Gil» tiene otro libro distinto, también
      «La Isla» (con la tarea 04, el «La isla» del ejemplo del spec se guarda «La Isla») → un
      solo error en `Name`: «Ya hay otros libros con este título: Ana Pérez («La Isla»); Luis
      Gil («La Isla»).». El libro se crea con los autores en el orden «Luis Gil», «Ana Pérez»,
      para que el test compruebe el orden alfabético y no el de alta.
- [ ] T3 — Lote: dos libros de «Ana Pérez» se renombran en el mismo update a «La Isla» y
      «la isla» → el primero se guarda; el segundo se rechaza con «Ana Pérez ya tiene otro
      libro con este título: «La Isla».» en `Name`.
- [ ] T4 — VV.AA.: dos libros cuyo único autor es VV.AA., «La Isla» y «El Faro»; «El
      Faro» se renombra a «la isla» → se guarda, con `Name` «La Isla».
- [ ] T5 — Lote de 200: un update de 200 libros con un autor que no es VV.AA., cada uno
      renombrado a un título normalizado distinto de los demás → los 200 se guardan sin pasar
      los límites.

Servicio (`BookServiceTest`):

- [ ] S1 — `createBook` con título «la isla», autores [«Ana Pérez» (ya tiene «La Isla»),
      «Luis Gil»] y una edición → `bookId` `null`; no existe en la org ningún libro nuevo, ni
      `Book_Author__c` de «Luis Gil», ni de VV.AA., ni la edición; `errors` = [«Ana Pérez ya
      tiene otro libro con este título: «La Isla».»]; `authorFailures` = un elemento con el
      autor de «Ana Pérez», su rol y ese mismo mensaje; no lanza.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- Unicidad de nombres de los objetos de las tareas 02 y 03, `RecordNameUniqueness` y
  `LocationHandler`.
- El cálculo del título y del normalizado (tarea 04) y `TextNormalizer` (tarea 01): no se
  cambian; si un test de esta tarea revela un fallo suyo, se para y se avisa al owner.
- `createEdition`, `Edition__c` y la regla «Este autor ya está en este libro.».
- Metadata, layouts, list views, FlexiPages y `LibraryManager`.
- Restaurar desde la papelera.
- Datos de ejemplo, recálculo en la org (tarea 06) y `docs/behaviour/` (tarea 07).
