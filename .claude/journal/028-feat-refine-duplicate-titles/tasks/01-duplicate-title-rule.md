# Task 01 — Regla de título duplicado por título, subtítulo y «Cómic»

Branch: feat/refine-duplicate-titles
Depends on: none
Next: 02

## Objective

Un autor solo choca consigo mismo si dos de sus libros coinciden en título, subtítulo y casilla
«Cómic», tanto al vincular autores como al editar un libro.

## Context

- **Combinación** de un libro: título, subtítulo y `Is_Comic__c`. Marcada es cómic; sin marcar, libro.
  Las etiquetas (`Tags__c`) no cuentan.
- El subtítulo se compara con el mismo criterio que el título (`TextNormalizer.normalize`): no cuentan
  mayúsculas, tildes, diéresis ni espacios de más. Vacío o solo con espacios es «sin subtítulo», que
  es un valor más: coincide con otro sin subtítulo y es distinto de cualquier subtítulo.
- El subtítulo se guarda y se muestra como hasta ahora. No hay campos nuevos.
- Al editar un libro, la regla se comprueba si cambia cualquiera de las tres partes. Un cambio que no
  altera el texto normalizado no es un cambio, y editar otros campos no la comprueba. El error va
  siempre en `Name`, aunque lo cambiado sea el subtítulo o la casilla.
- Al vincular se comprueba en los mismos momentos que hoy, con el error en el registro.
- Textos con un autor. «libro» o «cómic» según lo que se guarda; el subtítulo, solo si lo hay:
  - Libro sin subtítulo: «{Autor} ya tiene otro libro con este título: «{Título}».»
  - Libro con subtítulo: «{Autor} ya tiene otro libro con este título y subtítulo: «{Título}:
    {Subtítulo}».»
  - Cómic sin subtítulo: «{Autor} ya tiene otro cómic con este título: «{Título}».»
  - Cómic con subtítulo: «{Autor} ya tiene otro cómic con este título y subtítulo: «{Título}:
    {Subtítulo}».»
- Textos con varios autores (solo al editar un libro): «Ya hay otros libros con este título: {Autor}
  («{Título}»); {Autor} («{Título}»).». Con cómics, «otros cómics». Con subtítulo, «con este título y
  subtítulo», y cada paréntesis lleva «{Título}: {Subtítulo}».
- `{Título}` y `{Subtítulo}` son los del otro libro, tal como están guardados o, si va en la misma
  carga, como quedan con ella. Si son varios, el primero en orden alfabético.
- En una misma carga, los criterios de hoy se aplican a la combinación entera:
  - Si dos libros cambian y acaban iguales, se guarda el primero y se rechaza el segundo.
  - Si se vincula un autor a dos libros iguales, se guarda el primer vínculo y se rechaza el segundo.
- Sigue igual: VV.AA. no cuenta; un título vacío no se comprueba; el orden de los autores en el
  mensaje; restaurar desde la papelera no comprueba la regla; los libros ya guardados no se revisan.
- El alta de libros (`BookService`, «Nuevo libro») reenvía el mensaje del vínculo rechazado: hereda
  la regla y los textos sin cambiar nada.

## Files to read

- `force-app/main/default/classes/BookHandler.cls` — lo cambia.
- `force-app/main/default/classes/BookAuthorHandler.cls` — lo cambia.
- `force-app/main/default/classes/TextNormalizer.cls` — lo llama.
- `force-app/main/default/classes/BookTriggerTest.cls` — recibe C4 a C8.
- `force-app/main/default/classes/BookAuthorTriggerTest.cls` — recibe C1 a C3.
- `.claude/rules/apex-lessons.md` — comportamiento de la plataforma.

## Work order

1. Tests, asignados a `test-writer`.
2. `BookAuthorHandler.blockDuplicateBookTitles` y `BookHandler.blockDuplicateTitlesPerAuthor`: la regla
   y los textos nuevos. No cambian sus firmas, ni la clave ni el uso de `duplicateTitleRejections`.

La combinación y los textos son los mismos en los dos handlers y no deben poder divergir.

### Tests — `test-writer`

- C1 a C3 en `BookAuthorTriggerTest`, y C4 a C8 en `BookTriggerTest`, junto a los tests de libros
  duplicados por autor que ya hay y con sus ayudantes. Un test por criterio.
- API: `Book__c` (`Name`, `Subtitle__c`, `Is_Comic__c`, `Synopsis__c`), `Book_Author__c` (`Book__c`,
  `Author__c`).

### Existing tests to adjust

En `BookTriggerTest` (hacia la línea 1260), el test en el que «El Faro» pasa a «La Isla» mientras «La
Isla» va en la misma carga solo con `Subtitle__c` = «Segunda Parte». Con la regla nueva ya no chocan,
porque el subtítulo los distingue. **C7 lo sustituye**: se reescribe ese test, no se añade otro.

Los demás tests de duplicados no deben cambiar. Si alguno falla con la regla nueva, parar y avisar.

### Expected red

- C1, C2, C3, C7 y C8 fallan en su aserción.
- C4, C5 y C6 fallan al preparar los datos: la regla de hoy no deja que Ana tenga los dos libros de
  partida.

## Definition of done

**Automatic checks (agent verifies, in order):**

Al vincular autores:

- [ ] C1 — Ana Pérez tiene el libro «La Isla». Se la vincula al cómic «La Isla», los dos sin
      subtítulo: se guarda.
- [ ] C2 — Ana tiene el libro «Inventario Uno» con subtítulo «Primera Parte». En una misma carga se la
      vincula a otros dos libros «Inventario Uno», uno con subtítulo «Segunda Parte» y otro sin
      subtítulo: se guardan los dos.
- [ ] C3 — Ana tiene el cómic «Inventario Uno» con subtítulo «La Búsqueda». Se la vincula a otro cómic
      «Inventario Uno» con subtítulo «la busqueda»: se rechaza con un único error, del registro: «Ana
      Pérez ya tiene otro cómic con este título y subtítulo: «Inventario Uno: La Búsqueda».».

Al editar libros:

- [ ] C4 — Ana tiene el cómic «La Isla» y el libro «La Isla», sin subtítulo. En una misma carga el
      cómic pasa a libro y el libro a cómic: se guardan los dos, con la casilla intercambiada.
- [ ] C5 — Ana tiene el cómic «La Isla» y el libro «La Isla», sin subtítulo. Se desmarca «Cómic» en el
      primero: se rechaza con un único error, en `Name`: «Ana Pérez ya tiene otro libro con este
      título: «La Isla».», y sigue siendo cómic.
- [ ] C6 — Ana tiene dos libros «Inventario Uno», con subtítulos «Primera Parte» y «Segunda Parte». Se
      cambia el subtítulo del segundo a «Primera Parte»: se rechaza con un único error, en `Name`:
      «Ana Pérez ya tiene otro libro con este título y subtítulo: «Inventario Uno: Primera Parte».».
- [ ] C7 — Ana tiene el libro «La Isla» y el libro «El Faro», los dos con subtítulo «Búsqueda del
      Norte». En una actualización parcial (`allOrNone = false`) van, en este orden, «El Faro» con
      `Name` «La Isla», y «La Isla» con `Subtitle__c` «Busqueda del Norte» (sin tilde). El primero se
      rechaza con un único error, en `Name`: «Ana Pérez ya tiene otro libro con este título y
      subtítulo: «La Isla: Busqueda del Norte».», y sigue llamándose «El Faro». El segundo se guarda
      con su subtítulo sin tilde.
- [ ] C8 — Ana Pérez y Luis Gil tienen cada uno un cómic «Inventario Uno» con subtítulo «Primera Parte»
      y comparten el cómic «El Faro», con ese mismo subtítulo. Al renombrar «El Faro» a «Inventario
      Uno», se rechaza con un único error, en `Name`: «Ya hay otros cómics con este título y
      subtítulo: Ana Pérez («Inventario Uno: Primera Parte»); Luis Gil («Inventario Uno: Primera
      Parte»).».
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `BookService`, `NewBookController` y el LWC `newBook`.
- Comprobar la regla al restaurar desde la papelera o revisar los libros ya guardados.
- Relacionar la casilla «Cómic» con las etiquetas.
- `docs/behaviour/` (tarea 04).
