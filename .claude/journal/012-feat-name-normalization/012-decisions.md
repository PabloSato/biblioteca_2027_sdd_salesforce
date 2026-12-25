# Journal 012 — feat/name-normalization — Decisions

Branch: feat/name-normalization

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-22 — Nombre de la utilidad de texto

Decision: la clase se llama `TextNormalizer`, con `titleCase`, `normalize` y
`normalizeSearch`; su test, `TextNormalizerTest`.
Why: el spec no le daba nombre y la tarea 01 tiene que fijarlo para `test-writer`.
Alternatives rejected: `NameFormatter`, `SpanishText`.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Campo `Spelling_Exception__mdt.Spelling__c`

Decision: Text de 80, obligatorio.
Why: ninguna excepción puede ser más larga que un nombre (80).
Alternatives rejected: Text de 255; Text de 80 opcional.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Primera palabra con signos delante

Decision: la primera palabra del texto cuenta como «primera» aunque lleve signos delante:
«(el regreso)» como texto entero → «(El Regreso)». El ejemplo del spec «(el regreso)» →
«(el Regreso)» era un trozo dentro de un título, no el título entero («Dune (el regreso)»
→ «Dune (el Regreso)»).
Why: el spec se contradecía entre la regla de «primera» y ese ejemplo.
Alternatives rejected: que un signo de apertura impida la mayúscula de la primera palabra.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Quién escribe el Custom Metadata Type

Decision: el XML de `Spelling_Exception__mdt`, su campo y sus 5 registros los escribe el
ejecutor a mano, con el formato estándar de Salesforce, y los valida el deploy.
Why: ni `sf-admin` ni la skill `custom-object-metadata` cubren los `__mdt`.
Alternatives rejected: asignárselo a `sf-admin`.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-23 — Tarea 01 retomada de una sesión interrumpida

Decision: la sesión anterior dejó sin commit la metadata, la implementación de
`TextNormalizer` y su test, sin red registrado. Con el visto bueno del owner, se guardó la
implementación en el scratchpad, se repuso el stub, `test-writer` revisó el test (sin
cambios) y pasó el red (2 pasan, T14 y N6; 21 en rojo en la aserción), y se restauró la
implementación.
Why: la tarea exige el orden metadata → stub → tests → red → implementación.
Alternatives rejected: aceptar la implementación sin red; borrarlo todo y empezar de cero.
Files touched: `force-app/main/default/classes/TextNormalizer.cls`

### 2026-12-23 — Signos pegados en excepciones de varias palabras (T10)

Decision: en un tramo de varias palabras se quitan signos del texto, uno a uno por delante
y por detrás, hasta que casa con la excepción tal como está escrita, incluidos sus propios
puntos: «ee. uu., hoy» con `EE. UU.` → «EE. UU., Hoy» (la coma queda fuera).
Why: la regla «primero con signos y, si no casa, sin ellos», aplicada al pie de la letra,
no casa `ee. uu.,` (con signos le sobra la coma, sin signos le falta el punto) y T10
espera que case.
Alternatives rejected: quitar los signos también de la excepción y comparar los núcleos.
Files touched: `force-app/main/default/classes/TextNormalizer.cls`,
`.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-23 — `run-deploy.sh` despliega solo los ficheros de la tarea

Decision: el owner cambió `scripts/gates/run-deploy.sh` para desplegar solo los ficheros de
`force-app` creados o cambiados, y pasar las clases de test cambiadas más el `<Clase>Test`
de cada clase cambiada. Documentado en `docs/quality-gates.md` (sección nueva del 23 de
diciembre).
Why: el primer deploy real de la tarea 01 dio 23/23 en verde y `Status: Failed`: con todo
`force-app` en el paquete y `RunSpecifiedTests`, Salesforce exige un 75 % de cobertura de
cada clase con los tests ejecutados, y las 32 clases de otras tareas estaban al 0 %.
Alternatives rejected: `RunLocalTests` en cada deploy (vuelve a la espera larga).
Files touched: `scripts/gates/run-deploy.sh`, `docs/quality-gates.md`

### 2026-12-23 — Tarea 02: ningún alias en la org

Decision: la consulta de solo lectura de `Author__c.Alias__c` devolvió 0 registros, así que
ningún alias pasa de 254 y se bajó el campo de 255 a 254 sin más comprobaciones.
Why: así lo exige el punto 1 de la tarea antes de tocar la longitud.
Alternatives rejected: ninguna.
Files touched: `force-app/main/default/objects/Author__c/fields/Alias__c.field-meta.xml`

### 2026-12-23 — Tarea 02: datos de U3, U4, U5 y W2 con espacio interior doble

Decision: el primer red dejó en verde U3, U4, U5 y los 6 W2, porque «la fundacion» ya
chocaba con «La Fundación» por la tabla `FOLDING` del código antiguo. El owner eligió
cambiar esos datos a «la fundacion» (dos espacios interiores), que sí falla con el código
antiguo y pasa con el normalizado. El criterio escrito en la tarea («la fundacion») ya no
coincide con los datos reales de esos tests.
Why: un test que pasa en el red no demuestra la implementación nueva.
Alternatives rejected: dejar los tests como guarda de regresión, aceptando que el criterio
nuevo solo lo cubrieran U1, U2 y `innerSpaceRunsCountAsOne`.
Files touched: `force-app/main/default/classes/RecordNameUniquenessTest.cls`,
`AuthorTriggerTest.cls`, `SagaTriggerTest.cls`, `UniverseTriggerTest.cls`,
`CollectionTriggerTest.cls`, `HouseTriggerTest.cls`, `BookListTriggerTest.cls`

### 2026-12-23 — Tarea 02: tests existentes ajustados por `test-writer`

Decision: `test-writer` tocó estos tests existentes.

- `RecordNameUniquenessTest`: `unchangedNameIsNotRecheckedEvenIfDuplicateExists` (el
  `oldMap` lleva `Normalized_Name__c`); `changedNameIsCheckedAgainstDatabase` (espera
  «Duplicado» en vez de `DUPLICADO`); `innerSpacesCount` pasa a `innerSpaceRunsCountAsOne`;
  `inBatchDuplicateKeepsFirstOccurrence` se sustituye por U4; `renameOwnNameWithOtherCasingIsAllowed`
  se sustituye por U7. Sin cambios: `foldingTableIsApplied`, `likeMetacharactersAreLiteral`,
  `swapNamesInOneUpdateIsAllowed`, `blankNamesGetRequiredErrorAndEmptyListIsNoOp`.
- `AuthorTriggerTest`, `SagaTriggerTest`, `UniverseTriggerTest`, `CollectionTriggerTest` y
  `HouseTriggerTest`: solo los datos de `caseAccentAndOuterSpaceVariantsAreDuplicates`.
- `BookListTriggerTest`: solo los datos de `duplicateNameIsRejected`.
- Sin tests nuevos para W3 ni para los 200 registros: ya existían (`insertWithoutNameFails`,
  `blankNameIsRejected`, los `bulkDelete…` de 5 objetos y `bulkRejectsLaterDuplicateOnly`).
  Why: el criterio 4 de la tarea pide ajustar valores esperados al comportamiento nuevo sin
  debilitar aserciones.
  Alternatives rejected: añadir tests de 200 registros de insert en los 5 objetos que ya
  cargan 200 por delete.
  Files touched: las clases de test indicadas, en `force-app/main/default/classes/`

### 2026-12-23 — Tarea 02: tests existentes sin revisar

Decision: `test-writer` no tiene Glob ni Grep, y el hook impide buscarlos desde el agente
principal, así que solo se revisaron `BookTriggerTest`, `BookServiceTest`,
`LocationHandlerTest` y `TextNormalizerTest` (sin ajustes). Otras clases de test que inserten
estos 6 objetos con nombres que cambien al pasar a title case o a normalizado quedan sin
revisar: las detectará el pre-push (`run-tests.sh`). El deploy de la tarea ejecutó solo los
8 tests de las clases cambiadas (50/50 en verde).
Why: el owner aceptó el riesgo antes del deploy.
Alternatives rejected: pedir a `test-writer` una revisión manual de todas las clases.
Files touched: ninguno

### 2026-12-23 — Tarea 02: aclaración sobre el espacio doble en los `.md`

Decision: Prettier colapsa los espacios dobles en el texto normal de Markdown, así que en la
entrada «datos de U3, U4, U5 y W2 con espacio interior doble» el nombre `la  fundacion`
aparece con un solo espacio. Los tests reales usan dos espacios entre «la» y «fundacion»;
en los `.md` se escribe en código en línea.
Why: evitar que el siguiente ejecutor copie un dato que no distingue el código antiguo del
nuevo.
Alternatives rejected: reescribir la entrada anterior (el log es de solo añadir).
Files touched: `.claude/status.md`

### 2026-12-25 — Tarea 03: campo `Normalized_Name__c` con `caseSensitive` en false

Decision: `sf-admin` escribió los seis `Normalized_Name__c` con
`<caseSensitive>false</caseSensitive>`, que el de `Author__c` (tarea 02) no lleva. Se dejó
así: es el valor por defecto y no cambia el comportamiento.
Why: copió la estructura de `Unique_Key__c`; quitarlo no aportaba nada.
Alternatives rejected: quitarlo de los seis para igualarlos con `Author__c`.
Files touched: los seis `Normalized_Name__c.field-meta.xml` de `Room__c`, `Bookcase__c`,
`Shelf__c`, `Book_List_Phase__c`, `Book_List_Lane__c` y `Book_List_Thread__c`

### 2026-12-25 — Tarea 03: tests existentes ajustados por `test-writer`

Decision: `test-writer` solo tocó `LocationHandlerTest`. Ajustó
`keyHasParentIdAndLowercasedTrimmedName` y `userValueIsOverwrittenOnInsert` (la clave pasa
de `|salón` a `|salon`) y `renameChangingOnlyCaseOfItselfIsAllowed` (el `Name` guardado es
«Salón»). Renombró `accentsCount` a `accentsDoNotCount` e `innerSpacesCount` a
`innerSpacesDoNotCount`, que ahora esperan el rechazo; se solapan con L4 y se dejaron
porque la tarea manda ajustar, no eliminar.
Why: la regla nueva contradice esas aserciones y esos datos (hermanos que solo difieren en
acentos o en espacios interiores ahora chocan).
Alternatives rejected: eliminar los dos tests solapados con L4.
Files touched: `force-app/main/default/classes/LocationHandlerTest.cls`

### 2026-12-25 — Tarea 03: tests existentes de otras clases sin revisar

Decision: `test-writer` no pudo usar Grep y leyó una a una las clases de la lista de la
tarea y `TestDataFactory`; no encontró nada que ajustar fuera de `LocationHandlerTest`. Es
una lectura, no una búsqueda, así que puede haberse escapado alguna línea. El deploy
ejecutó solo `LocationHandlerTest` (17/17 en verde); lo demás lo comprobará el pre-push.
Why: mismo límite de herramientas que en la tarea 02.
Alternatives rejected: ninguna.
Files touched: ninguno

### 2026-12-25 — Tarea 04: tests existentes ajustados por `test-writer`

Decision: `test-writer` solo cambió el dato de entrada de dos tests existentes, de `'   '` a
`' \t '`, como manda la tarea: `BookTriggerTest.insertWithoutTitleFails` (B4) y
`EditionTriggerTest.blankNameIsRejected` (E3). Los demás son métodos nuevos: B1, B2 y B3 en
`BookTriggerTest`; E1, E2 y E4 en `EditionTriggerTest`. B3 prueba los dos subtítulos en un
solo método porque es un solo criterio.
Why: la tarea pide ajustar el caso de vacío existente en vez de añadir otro.
Alternatives rejected: añadir métodos nuevos de vacío.
Files touched: `force-app/main/default/classes/BookTriggerTest.cls`,
`force-app/main/default/classes/EditionTriggerTest.cls`

### 2026-12-25 — Tarea 04: tests existentes de otras clases revisados a mano

Decision: `test-writer` leyó `BookServiceTest`, `BookEditionTriggerTest`, `CopyTriggerTest`,
`BookAuthorTriggerTest`, `BookListItemTriggerTest`, `BookListItemLinkTriggerTest`,
`BookListThreadItemTriggerTest` y `TestDataFactory`, y no encontró nada que ajustar. Es una
lectura, no una ejecución: el deploy corrió solo `BookTriggerTest` y `EditionTriggerTest`
(40/40 en verde), y lo demás lo comprobará el pre-push.
Why: mismo límite de herramientas que en las tareas 02 y 03.
Alternatives rejected: ninguna.
Files touched: ninguno

### 2026-12-25 — Tarea 04: subtítulo en blanco (B3) en el red

Decision: en el red, B3 falló en la primera aserción (title case de «el regreso del rey»),
así que el subtítulo « \t » no llegó a evaluarse y no se sabe si la plataforma ya lo guardaba
vacío. En verde pasa con el código nuevo; no se anota comportamiento de plataforma.
Why: la tarea pedía apuntarlo solo si B3 pasaba en red.
Alternatives rejected: separar B3 en dos tests para comprobarlo en red.
Files touched: ninguno

### 2026-12-25 — Tarea 05: tests de 200 de borrado eliminados

Decision: D5 y T5 son el único test de 200 de `BookAuthorTriggerTest` y `BookTriggerTest`, así
que el owner decidió eliminar los dos de 200 que ya existían, y `test-writer` los quitó:
`BookAuthorTriggerTest.bulkDeleteLastAuthorsLinksDefaultAuthorPerBook` y
`BookTriggerTest.bulkDeleteBlocksOnlyBooksWithEditions`. Ningún helper quedó sin uso. La tarea
decía ampliar el de 200 existente, pero los existentes probaban el borrado, no la regla nueva,
y `test-writer` no puede tocar métodos existentes sin la sección `Existing tests to adjust`:
se añadió a la tarea 05. Las rutas de borrado ya no tienen test de 200 registros.
Why: `testing.md` pide un solo test de 200 por trigger.
Alternatives rejected: dejar dos de 200 por trigger; fusionar D5 y T5 en los existentes.
Files touched: `force-app/main/default/classes/BookAuthorTriggerTest.cls`,
`force-app/main/default/classes/BookTriggerTest.cls`,
`.claude/journal/012-feat-name-normalization/tasks/05-duplicate-books-per-author.md`

### 2026-12-25 — Tarea 05: tests existentes de otras clases revisados a mano

Decision: `test-writer` leyó `BookAuthorTriggerTest`, `BookTriggerTest`, `BookServiceTest`,
`BookEditionTriggerTest`, `EditionTriggerTest`, `CopyTriggerTest`, `BookListItemTriggerTest`,
`BookListItemLinkTriggerTest`, `BookListThreadItemTriggerTest` y `TestDataFactory`, y no
encontró ningún test que vinculara a un mismo autor dos libros con el mismo título
normalizado, ni que renombrara un libro a un título ya usado por otro del mismo autor. Los
tests existentes no se ajustaron. Es una lectura, no una ejecución: el deploy corrió solo
`BookAuthorTriggerTest`, `BookServiceTest` y `BookTriggerTest` (75/75 en verde), y lo demás lo
comprobará el pre-push.
Why: mismo límite de herramientas que en las tareas 02, 03 y 04.
Alternatives rejected: ninguna.
Files touched: ninguno

### 2026-12-25 — Tarea 05: cómo sabe `BookService` qué vínculos fallaron por duplicado

Decision: `BookAuthorHandler.duplicateTitleRejections` (mapa estático público, clave
`Book__c` + `|` + `Author__c`, valor el mensaje) lo escribe `blockDuplicateBookTitles` y lo lee
solo `BookService`, que lo vacía antes de insertar los vínculos. Para pasar la lista de fallos
de duplicado, `insertAuthorLinks` recibe un cuarto parámetro. Si hay algún fallo de duplicado,
`createBook` hace `Database.rollback`, deja `bookId` vacío y devuelve en `errors` y
`authorFailures` solo los autores que chocan, uno por autor.
Why: los `addError` dan todos el mismo `StatusCode`, y comparar el texto del mensaje era
frágil.
Alternatives rejected: comparar el texto del mensaje; un `StatusCode` propio.
Files touched: `force-app/main/default/classes/BookAuthorHandler.cls`,
`force-app/main/default/classes/BookService.cls`

### 2026-12-25 — Tarea 05: complejidad de los dos métodos nuevos

Decision: `BookAuthorHandler.blockDuplicateBookTitles` y `BookHandler.blockDuplicateTitlesPerAuthor`
salen en Code Analyzer con avisos Moderate de complejidad y de líneas (complejidad cognitiva 47
y 54, límite 15; 67 y 64 líneas, límite 40). No bloquean la gate (umbral 2) y no se partieron.
Why: la tarea no pedía refactor y la regla es un solo flujo (recoger, consultar, comparar).
Alternatives rejected: partirlos en métodos auxiliares dentro de esta tarea.
Files touched: ninguno

### 2026-12-25 — Ajuste del analizador hecho por el owner

Decision: el owner modificó `code-analyzer.yml` y creó `pmd-biblioteca.xml` para quitar ruido
de la salida de Code Analyzer. El ajuste va en el commit de la tarea 05, con la actualización
de `docs/quality-gates.md` (sección nueva del 25 de diciembre). El gate no cambia de umbral.
Why: el owner eligió un solo commit (opción A) en vez de uno aparte para el ajuste.
Alternatives rejected: un commit aparte antes del de la tarea.
Files touched: `code-analyzer.yml`, `pmd-biblioteca.xml`, `docs/quality-gates.md`

### 2026-12-25 — Tarea 06: datos de ejemplo sin cambios y recálculo en la org

Decision: tras revisar a mano los JSON de `data/sample/` con las reglas nuevas no hubo ningún
choque (ni nombres repetidos en el mismo objeto o entre hermanos, ni autores con dos libros del
mismo título normalizado, ni `Name` de más de 80 caracteres ni alias), así que no se cambió
ningún fichero de `data/sample/`. En la org se hizo `clean` (34 borrados y 7 que ya no
existían), se comprobó que solo quedaba VV.AA. en `Author__c` y que los otros 13 objetos
estaban vacíos, se actualizó VV.AA. (Id conservado: `a07fj00001SqnN4AAJ`, ahora con
`Normalized_Name__c` `vv.aa.` y alias vacíos) y se hizo `load` (41 registros). Las consultas
finales dieron 0 registros con `Normalized_Name__c` vacío en los 14 objetos y 0 autores con
alias y sin `Normalized_Alias__c`.
Why: la spec pedía que todos los registros de la org acabaran con los dos campos calculados.
Alternatives rejected: ninguna.
Files touched: ninguno

### 2026-12-25 — Tarea 07: documentación de comportamientos

Decision: las reglas de texto (espacios, formato título, excepciones y normalizado) se
documentan una sola vez en `docs/behaviour/Spelling_Exception__mdt.md` y los 14 ficheros de
objeto con nombre enlazan a esa sección. Se comprobó el código y la metadata citados antes de
escribir y no hubo diferencias con el texto de la tarea. `Author__c.md` añade a la papelera
«Tampoco recalcula `Alias__c` ni `Normalized_Alias__c`», que no estaba en la tarea (es cierto
porque el trigger no corre al restaurar; el owner lo aprobó). En fase, carril e hilo, la
limitación de papelera dice que restaurar no comprueba la unicidad (P2) y, en la misma sección,
que la marca de único de `Unique_Key__c` sí puede impedir la restauración: la primera frase
se refiere a la comprobación del trigger. El owner aprobó dejarlo así. El lint pasó sin
violaciones Critical ni High (430 Moderate, Low e Info ya existentes, todas en Apex que la
tarea no toca). No hizo falta deploy: la tarea no toca `force-app/`.
Why: documentar una vez y enlazar evita que 14 ficheros diverjan; las dos aclaraciones eran
ciertas con el código actual.
Alternatives rejected: repetir las reglas de texto en cada objeto; matizar P2 con una frase
más larga.
Files touched: `docs/behaviour/Spelling_Exception__mdt.md` (nuevo), `docs/behaviour/Author__c.md`,
`Saga__c.md`, `Universe__c.md`, `Collection__c.md`, `House__c.md`, `Book_List__c.md`,
`Room__c.md`, `Bookcase__c.md`, `Shelf__c.md`, `Book_List_Phase__c.md`, `Book_List_Lane__c.md`,
`Book_List_Thread__c.md`, `Book__c.md`, `Edition__c.md`, `Book_Author__c.md`
