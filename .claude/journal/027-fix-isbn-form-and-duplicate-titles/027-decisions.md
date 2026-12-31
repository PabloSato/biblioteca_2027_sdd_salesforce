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
