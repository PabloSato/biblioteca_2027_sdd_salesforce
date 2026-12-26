# Task 07 — Documentación

Branch: feat/new-book-screen
Depends on: 06
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Actualizar en `docs/behaviour/` las dos entradas que decían que el alta de libros y el de
ediciones no tenían pantalla que los llamara.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

- Book__c — «Alta de libros (`BookService.createBook`)»: es el alta que usa la pantalla.
  Su documentación dice «en esta versión no hay pantalla que lo llame»: hay que
  actualizarla.
- Edition__c — «Alta de ediciones (`BookService.createEdition`)»: la usa «Corregir la
  edición». Su documentación dice que no hay pantalla que lo llame: hay que actualizarla.
- Criterio de aceptación: la documentación de comportamiento de `Book__c` y `Edition__c`
  refleja que el alta ya tiene pantalla.
- La pantalla no añade comportamiento al guardar o borrar registros: sus comprobaciones son
  de la pantalla y crea a través de `BookService` y de inserciones normales que ya pasan
  por los triggers existentes. Por eso no hay entradas nuevas: solo cambian las dos de
  arriba.

## Files to read

- `docs/behaviour/Book__c.md` — lo cambia (entrada «Alta de libros (`BookService.createBook`)»).
- `docs/behaviour/Edition__c.md` — lo cambia (entrada «Alta de ediciones (`BookService.createEdition`)»).
- `.claude/templates/behaviour-template.md` — formato de las entradas.
- `force-app/main/default/classes/NewBookController.cls` — para comprobar lo que citan las entradas (`saveBook`, `saveEdition`).
- `force-app/main/default/lwc/newBook/newBook.js` — para comprobar desde dónde se llama cada método.

## Work order

Comprobar cada entrada contra el código que cita. Si no coinciden, parar y avisar al
propietario. Sin cambios en `force-app/`.

### `docs/behaviour/Book__c.md` — «Alta de libros (`BookService.createBook`)»

- **Se dispara:** sustituir «cuando código Apex llama a `BookService.createBook` (en esta
  versión no hay pantalla que lo llame).» por «al pulsar «Guardar» en la pantalla «Nuevo
  libro» (botón «Nuevo libro» de la home), que lo llama a través de
  `NewBookController.saveBook`, o cuando otro código Apex llama a
  `BookService.createBook`.».
- **Código:** añadir `force-app/main/default/classes/NewBookController.cls`.
- **Desde:** añadir «; cambia en 021-feat-new-book-screen».
- **Hace:** sin cambios.

### `docs/behaviour/Edition__c.md` — «Alta de ediciones (`BookService.createEdition`)»

- **Se dispara:** sustituir «cuando código Apex llama a `BookService.createEdition`, o a
  `BookService.createBook` con edición (en esta versión no hay pantalla que lo llame).»
  por «al pulsar «Guardar» en la pantalla «Nuevo libro» con «Añadir una edición con su
  copia» marcada (a través de `NewBookController.saveBook` → `BookService.createBook`),
  al pulsar «Guardar» en «Corregir la edición» (a través de
  `NewBookController.saveEdition` → `BookService.createEdition`), o cuando otro código
  Apex llama a `BookService.createEdition` o a `BookService.createBook` con edición.».
- **Código:** añadir `force-app/main/default/classes/NewBookController.cls`.
- **Desde:** añadir «; cambia en 021-feat-new-book-screen».
- **Hace:** sin cambios.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las dos entradas tienen el texto de arriba y el resto de los dos ficheros no cambia
      (revisión del diff).
- [ ] `NewBookController.saveBook` llama a `BookService.createBook`, `saveEdition` a
      `BookService.createEdition`, y `newBook` los llama desde «Guardar» del alta y de
      «Corregir la edición» (comprobado leyendo el código).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/`.
- Otras entradas de `docs/behaviour/`.
- Cierre de rama (limpieza de `status.md` según `.claude/rules/journal.md`): lo hace el
  ejecutor al cerrar esta última tarea, aparte de esta documentación.
