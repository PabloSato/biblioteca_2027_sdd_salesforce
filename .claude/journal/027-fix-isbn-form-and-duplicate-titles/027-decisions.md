# Journal 027 — fix/isbn-form-and-duplicate-titles — Decisions

Branch: fix/isbn-form-and-duplicate-titles

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-30 — Puntos que la spec no concretaba, aprobados con el plan

Decision: (1) lo escrito mientras la búsqueda por ISBN está en marcha se conserva, salvo en los campos
que traiga la respuesta; (2) al vaciar se cierra cualquier ventana abierta; (3) «Nueva edición» queda en
«Castellano» aunque la búsqueda traiga otro idioma; (4) de los 14 mutantes del ticket 35 se relanzan los
7 que sobrevivieron, reconstruidos en 9 pruebas.
Why: (1) y (3) son el comportamiento de hoy; (2) es dejar la pantalla como al abrirla; (4) la lista
original y `mutation-trial.py` no están en el proyecto, y los otros 7 ya los detectaban tests que no
cambian.
Alternatives rejected: ninguna.
Files touched: `tasks/01-new-book-reset.md`, `tasks/02-new-edition-reset.md`,
`tasks/04-text-normalizer-tests.md`

### 2026-12-30 — Se quitan seis tests repetidos

Decision: la rama quita cinco tests de `BookTriggerTest` y uno de `NewBookControllerTest`, en una tarea
nueva, la 05. Revisión, mutación y documentación pasan a ser la 06, la 07 y la 08. No está en la spec
porque no cambia el comportamiento de la app.
Why: otro test ya comprueba cada caso. Se vio leyendo el código, sin lanzar mutantes.
Alternatives rejected: quitar también dos de `BookAuthorTriggerTest`.
`defaultAuthorInTwoBooksWithSameTitleIsAllowed` se queda porque lo que lo cubre es la preparación de
otros tests; `bulkInsertOf200LinksToDistinctTitlesSavesAll`, porque es el único de 200 registros propio
de `BookAuthorTrigger`.
Files touched: `tasks/05-remove-repeated-tests.md`

### 2026-12-31 — Tarea 01: cómo se vacía «Nuevo libro»

Decision: un método `clearForm()` en `newBook` define el estado inicial del formulario y lo usan la
carga y la búsqueda. Al buscar, los números de fila de autor siguen contando. Se acepta que un texto
no numérico (por ejemplo `1e`) en «Páginas» o «Nº en la colección» pueda seguir a la vista tras buscar,
aunque el valor guardado quede vacío.
Why: un solo sitio para el estado inicial, sin volver a pedir las listas; una fila con clave nueva no
hereda lo elegido en el desplegable anterior. El límite de las casillas numéricas se deduce del código,
no se ha visto en un navegador, y Jest no puede reproducirlo; se presentó en el Gate B.
Alternatives rejected: reutilizar `reset()` de la pantalla, que recarga las listas y oculta el
formulario.
Files touched: `lwc/newBook`, `lwc/isbnLookup`, `lwc/editionFields`, `lwc/copyLocation`

### 2026-12-31 — Tarea 02: cómo se vacía «Nueva edición»

Decision: un método `clearForm()` en `newEdition` define el estado inicial del formulario y lo usan la
carga y la búsqueda por ISBN. En el fichero de tests, el helper `fillAll` pasa a buscar el ISBN antes
de rellenar, sin cambiar ningún resultado esperado, aunque la tarea decía que no había tests que
ajustar.
Why: vaciar sin volver a pedir las listas; con el orden anterior, la búsqueda del helper borraba lo que
acababa de rellenar.
Alternatives rejected: llamar a `reset()` de la pantalla, que recarga las listas y oculta el
formulario.
Files touched: `lwc/newEdition`

### 2026-12-31 — Tarea 03: quién es dueño de un título y en qué orden salen los autores

Decision: en `blockDuplicateTitlesPerAuthor`, los libros de la carga que conservan el título se registran
antes de comprobar los renombrados. El orden de los autores lo da la consulta
(`ORDER BY Author__r.Normalized_Name__c, Author__c`), no una ordenación en Apex.
Why: así el orden de la carga deja de importar, y se usa el orden del propio campo; ordenar en Apex
claves de texto «nombre|Id» pondría «Ana María» antes que «Ana». No se ha comprobado dónde queda la `ñ`.
Alternatives rejected: ordenar en Apex por `Normalized_Name__c` concatenado con el Id.
Files touched: `classes/BookHandler.cls`, `classes/BookTriggerTest.cls`

### 2026-12-31 — Tarea 03: C1 exige crear «El Faro» antes que «La Isla»

Decision: se precisa C1 en la tarea y el test crea primero el libro que se renombra.
Why: creando antes «La Isla», el test pasaba con el código sin arreglar; con «El Faro» primero falla.
Hipótesis no comprobada directamente: el trigger recibe los libros por orden de creación y no por el de
la carga.
Alternatives rejected: dejar C1 como estaba, como test que pasa en rojo.
Files touched: `tasks/03-duplicate-titles.md`

### 2026-12-31 — Tarea 04: los 9 mutantes reconstruidos mueren

Decision: se añaden siete tests a `TextNormalizerTest` (C1–C7). El control salió verde con 30 tests y
murieron los 9 mutantes; `TextNormalizer` no se ha tocado.
Why: no apareció ningún fallo en el código ni hubo que desviarse de la tarea.
Alternatives rejected: ninguna.
Files touched: `classes/TextNormalizerTest.cls`

### 2026-12-31 — Tarea 05: quitados los seis tests repetidos

Decision: se borran los seis métodos aprobados; los 83 tests de las dos clases pasan en el deploy. El
test de rango sin saga que queda usa un rango invertido (3–1) y el quitado usaba uno válido (1–3); se
mantiene lo aprobado.
Why: el test que queda comprueba el mismo mensaje en los mismos dos campos.
Alternatives rejected: ninguna.
Files touched: `classes/BookTriggerTest.cls`, `classes/NewBookControllerTest.cls`

### 2026-12-31 — Tarea 06: lo que la revisión deja sin arreglar

Decision: se arreglan los hallazgos 1, 3 y 4 de la tabla de `tasks/06-review.md`. Quedan sin arreglar:

- 2: reintentar una búsqueda que falla borra lo escrito. La spec lo pide.
- 5: «Nueva edición» no aplica el idioma de la búsqueda. Ya aprobado (2026-12-30, punto 3).
- 6 y 7: un texto no numérico puede seguir a la vista tras buscar. Ya aprobado (tarea 01).
- 8: lo escrito con la búsqueda en marcha se conserva. Ya aprobado (2026-12-30, punto 1).
- 9: 14 mutantes en el ticket y 7 en la tabla. Ya aprobado (2026-12-30, punto 4).
- 10: se borran seis tests. Ya aprobado (2026-12-30).
- 11: no se veía si los tests de #35 pasaban a la primera. Falso positivo: pasaron (tarea 04).
- 12: no se veía quién escribió los tests de Apex. Falso positivo: `test-writer` y el hook.
- 13: no se ha visto pasar la suite completa. Corre en el pre-push.
- 14: la documentación describe la regla anterior. Lo cubre la tarea 08.
- Segunda pasada: si la búsqueda cierra la ventana y la creación falla, el error no se ve. Solo se llega
  con el teclado y al reintentar se ve el error.
- Segunda pasada: en una carga parcial (`allOrNone=false`), un renombrado rechazado conservaría un título
  que otro libro toma. Falso positivo: Apex vuelve a ejecutar el trigger sin los rechazados. No se ha
  probado en la org.
- Segunda pasada: texto no numérico en «Páginas». Ya aprobado (tarea 01).
  Why: el propietario aprobó la tabla y los tres puntos de la segunda pasada.
  Alternatives rejected: ninguna.
  Files touched: ninguno

### 2026-12-31 — Tarea 06: cada ventana «Nueva» se reconoce por un número

Decision: la segunda pasada de `code-reviewer` vio una regresión del arreglo 1: si la pantalla se
desconectaba mientras se creaba un registro, al volver la ventana seguía abierta y bloqueada. `newBook`,
`editionFields` y `copyLocation` dan un número a cada ventana (`data-dialog-id`) y lo comparan con el de
la abierta. Este arreglo no ha pasado por `code-reviewer`.
Why: `isConnected` también es falso cuando la pantalla entera está desconectada.
Alternatives rejected: seguir mirando la conexión del elemento.
Files touched: `lwc/newBook`, `lwc/editionFields`, `lwc/copyLocation`

### 2027-01-01 — Tarea 07: un test nuevo y tres mutantes que se quedan sin test

Decision: de 12 mutantes en `BookHandler`, los tests detectaban 7. Se añade un test a `BookTriggerTest`
(C1: una carga que mezcla libros con autor propio y libros que solo tienen a VV.AA.), que detecta los
mutantes 2 y 4. Quedan sin test:

- 5 (línea 192) y 10 (línea 215): qué título cita el mensaje. Solo cambia si el autor ya tiene dos libros
  con el mismo título, y la app lo impide.
- 8 (línea 196): un autor vinculado dos veces al libro saldría repetido en el mensaje. Un libro no puede
  tener dos veces el mismo autor.

Why: el propietario aprobó la tabla y decidió el 8. No apareció ningún fallo en el código.
Alternatives rejected: un test para el mutante 8.
Files touched: `classes/BookTriggerTest.cls`, `tasks/07-mutation.md`

### 2027-01-01 — Tarea 08: comprobación del nombre normalizado del autor

Decision: se documenta la regla con los textos de la tarea. Con permiso del propietario se leyeron
`TextNormalizer`, `AuthorHandler`, `AuthorTrigger` y `RecordNameUniqueness`, que no estaban en la tarea.
No se despliega porque no cambia nada en `force-app/`.
Why: `BookHandler` no bastaba para comprobar cómo se calcula `Author__c.Normalized_Name__c`.
Alternatives rejected: dar la frase por buena sin comprobarla.
Files touched: `docs/behaviour/Book__c.md`
