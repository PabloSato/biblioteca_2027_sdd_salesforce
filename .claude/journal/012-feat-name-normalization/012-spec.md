# Spec — 012 feat/name-normalization

Status: In progress

## Goal (the destination)

Cada nombre o título que se escribe en la app se guarda bien escrito (title case español)
en su campo visible y, a la vez, en un campo normalizado oculto que sirve para buscar,
ordenar y detectar duplicados. Los nombres únicos se comparan por el normalizado, y un
autor no puede tener dos libros con el mismo título normalizado (salvo VV.AA.).

## In scope

- Utilidad Apex de texto: title case español, normalizado para guardar y normalizado para
  el texto buscado, con sus tests.
- Custom Metadata Type de excepciones de escritura (siglas y grafías especiales), con sus
  registros iniciales en git: FBI, CIA, TIA, MIT y VV.AA.
- Campos normalizados nuevos, ocultos (fuera de los formatos de página), en los objetos de
  «Campos afectados».
- Cálculo en Apex, en cada insert y update, del visible y del normalizado.
- Unicidad de nombres (en toda la app o dentro de su padre) comparada por el normalizado.
- Bloqueo de libros duplicados por autor (`Book_Author__c`).
- Ajuste de `BookService.createBook` ante la regla de duplicados.
- Bajar `Author__c.Alias__c` de 255 a 254 caracteres.
- Permisos de lectura de los campos nuevos en `LibraryManager`.
- Revisión de los datos de ejemplo y recarga (clean + load) de la org, y recálculo de
  VV.AA.
- Ajuste de los tests existentes afectados (solo `test-writer`) y de `docs/behaviour/`.

## Out of scope

- La pantalla de búsqueda: solo se hace el método de normalizar el texto buscado y sus
  tests.
- Sinopsis, biografía, descripciones, notas, códigos e ISBN: no se tocan.
- `Copy__c`: su nombre es un AutoNumber.
- El nombre de `Edition__c` sigue sin ser único.
- Pruebas manuales del owner: todo se comprueba con tests de Apex y deploy.
- Restaurar desde la papelera (owner, 2026-12-22): no recalcula los campos ni comprueba la
  unicidad ni el libro duplicado; el registro conserva lo que tenía y se corrige al volver
  a guardarlo. Excepción: un libro duplicado restaurado no da error al volver a guardarlo
  mientras no cambie su título normalizado, porque el libro duplicado solo se comprueba
  cuando cambia el título normalizado. Se documenta así, como limitación conocida, en
  `docs/behaviour/`.

## Requirements — observable behaviour

### Campos afectados

- Visible (title case) + normalizado: `Name` (Título) de `Book__c`; `Name` de `Author__c`,
  `Saga__c`, `Universe__c`, `Collection__c`, `Edition__c`, `House__c`, `Room__c`,
  `Bookcase__c`, `Shelf__c`, `Book_List__c`, `Book_List_Phase__c`, `Book_List_Lane__c` y
  `Book_List_Thread__c`; y `Author__c.Alias__c`.
- Solo title case, sin normalizado: `Book__c.Subtitle__c`.
- Estado actual (force-app): todos esos `Name` son Text estándar de 80 caracteres;
  `Alias__c` y `Subtitle__c` son Text de 255. Mover el artículo alarga el texto como mucho
  1 carácter («unas x» → «x, unas»).

### Cuándo se calcula

- El visible y el normalizado se recalculan en cada insert y update, aunque el nombre no
  cambie, para que volver a guardar un registro le aplique las excepciones nuevas.

### Espacios (visible y normalizado)

- Se quitan los espacios del principio y del final.
- Todo tramo interior de espacios, tabuladores o saltos de línea queda en un solo espacio:
  «La isla del tesoro» → «La Isla del Tesoro».
- Un nombre que solo tiene espacios es vacío y se rechaza con el mensaje de obligatorio que
  ya existe.
- Consecuencia aceptada (owner, 2026-12-22): «Isla del Tesoro» e «Isla del Tesoro» son el
  mismo nombre para la unicidad; «J.R.R. Tolkien» y «J. R. R. Tolkien» siguen siendo
  distintos.

### Normalizado (para guardar)

- Todo en minúsculas.
- Si empieza por un artículo español (el, la, los, las, lo, un, una, unos, unas), este pasa
  al final, tras coma y espacio: «La Isla del Tesoro» → «isla del tesoro, la»; «Lo
  razonable» → «razonable, lo». Los artículos de otros idiomas no: «The Hobbit» → «the
  hobbit».
- El artículo se detecta antes de quitar las tildes: «Él» no es el artículo «El».
- Solo es artículo la primera palabra entera seguida de espacio: «La-La Land» → «la-la
  land» (no se mueve nada). El guion se conserva en el normalizado.
- Los signos se conservan tal cual en el normalizado. El artículo solo se mueve si la
  primera palabra es exactamente el artículo, sin signos pegados: «¿La isla?» → «¿la
  isla?».
- Un nombre que es solo un artículo no mueve nada: «El» → «el» (owner, 2026-12-22).
- Se quitan tildes y diéresis, también las extranjeras (Brontë → bronte). La ñ se conserva.
  Tabla exacta (la misma que usa hoy la unicidad; owner, 2026-12-22): á à â ä ã å → a;
  é è ê ë → e; í ì î ï → i; ó ò ô ö õ → o; ú ù û ü → u; ý ÿ → y; ç → c. Cualquier otra
  letra (ñ, ø, æ, œ, ß, ł…) solo pasa a minúsculas.

### Normalizado del texto buscado

- Método de la utilidad con las mismas reglas, salvo que el artículo inicial se quita en
  vez de moverse: «la isla» → «isla», que encuentra «isla del tesoro, la».
- Si el texto buscado es solo un artículo, no se quita: «la» → «la» (owner, 2026-12-22).

### Title case (visible)

- Cada palabra empieza en mayúscula y sigue en minúscula, salvo estas, que van en
  minúscula: el, la, los, las, lo, un, una, unos, unas, al, del, a, ante, bajo, con,
  contra, de, desde, en, entre, hacia, hasta, para, por, según, sin, sobre, tras, y, e, o,
  u, ni, que.
- Esas palabras van en mayúscula si son la primera o si siguen a un punto, dos puntos, «¿»
  o «¡» (detalle en «Mayúscula forzada»): «dune: el mesías» → «Dune: El Mesías».
- Las tildes se dejan como se escriban; no se añaden.
- Números romanos del I al XXXIX, en mayúsculas: palabras no vacías que cumplen
  `^X{0,3}(IX|IV|V?I{0,3})$` sin distinguir mayúsculas. «Lo que vi» sale «Lo que VI»:
  aceptado por el owner.
- Excepciones (Custom Metadata Type, registros en git): cada registro dice cómo se escribe
  una palabra (fbi → FBI). Mandan sobre las demás reglas. La comparación no distingue
  mayúsculas pero sí tildes: «tía» no es «TIA». Registros iniciales: FBI, CIA, TIA, MIT y
  VV.AA.
- Las excepciones mandan también sobre la mayúscula de la primera palabra y de la forzada
  por «.», «:», «¿» o «¡»: con una excepción «iPhone», «iphone: manual» → «iPhone: Manual».
  En el normalizado no cambian nada (todo va en minúsculas) — owner, 2026-12-22.
- Guiones (owner, 2026-12-22): el guion separa partes y cada parte sigue las reglas de una
  palabra (mayúscula inicial, lista de minúsculas, romanos, excepciones). Una parte tras
  guion nunca cuenta como «primera»: «spider-man» → «Spider-Man»; «cara-a-cara» →
  «Cara-a-Cara»; «guerra fbi-cia» → «Guerra FBI-CIA»; «luis-xiv» → «Luis-XIV».
- Signos pegados (owner, 2026-12-22): palabra = lo que va entre espacios o guiones. Los
  signos del principio y del final (comillas `"` `'`, paréntesis, corchetes, « », ¿ ¡,
  coma, punto, dos puntos, punto y coma, ! ?, puntos suspensivos) se apartan, el resto se
  trata con las reglas de palabra y se devuelven: «(el regreso)» → «(el Regreso)»; «fbi,»
  → «FBI,»; «"dune"» → «"Dune"».
- Mayúscula forzada: una palabra de la lista de minúsculas va en mayúscula si es la
  primera, si la palabra anterior termina en «.» o «:», o si ella misma empieza por «¿» o
  «¡»: «¿quién es el asesino?» → «¿Quién Es el Asesino?». El paréntesis y el resto de
  signos no fuerzan mayúscula: «Dune (el mesías)» → «Dune (el Mesías)».
- Excepciones: se compara primero la palabra con sus signos pegados y, si no casa, sin
  ellos: «vv.aa.» casa entera con «VV.AA.»; «fbi,» casa como «fbi».
- Excepciones de varias palabras (owner, 2026-12-22): `Spelling__c` puede tener espacios
  («EE. UU.»). Casa con esas mismas palabras seguidas en el texto (ya con los espacios
  reducidos a uno), sin distinguir mayúsculas y sí tildes. Si varias casan en el mismo
  sitio, gana la más larga. El tramo que casa se escribe exactamente como la excepción y
  sus palabras no pasan por ninguna otra regla. Los signos pegados al principio y al final
  del tramo siguen el mismo criterio que en una palabra: «ee. uu.,» → «EE. UU.,». Los
  registros iniciales son solo los cinco dados (sin «EE. UU.»).
- Dentro de una palabra, la letra que sigue a un punto o a un apóstrofo va en mayúscula:
  «j.r.r. tolkien» → «J.R.R. Tolkien»; «e.t.» → «E.T.»; «o'brien» → «O'Brien»;
  «d'artagnan» → «D'Artagnan».
- Detalles (owner, 2026-12-22):
  - Una palabra que empieza por un número no tiene letra que poner en mayúscula y el resto
    va en minúscula: «2001: una odisea» → «2001: Una Odisea»; «3ER asalto» → «3er Asalto».
  - Las mayúsculas interiores se pierden salvo excepción: «McDonald» → «Mcdonald».
  - Subtítulo y alias vacíos o solo con espacios se guardan vacíos (no son obligatorios);
    con el alias vacío, `Normalized_Alias__c` queda vacío.
- Ejemplo completo: «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla
  del tesoro, la».

### Unicidad de nombres

- Los nombres que hoy son únicos pasan a compararse por el normalizado: «Fundación» y
  «fundacion» no pueden ser dos sagas. Hoy son únicos:
  - en toda la app: `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `House__c`,
    `Book_List__c`;
  - dentro de su padre (`Unique_Key__c`): `Room__c`, `Bookcase__c`, `Shelf__c`,
    `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`.
- Mensajes y campo sin cambios (owner, 2026-12-22): siguen los de hoy, en el campo Nombre
  («Ya existe un autor con ese nombre.», «Ya existe una fase con ese nombre en esta
  lista.», etc.). Solo cambia con qué se compara: el normalizado. Se mantiene también «el
  primero de la carga gana» y el mensaje de obligatorio.
- En los hijos (`Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List_Phase__c`,
  `Book_List_Lane__c`, `Book_List_Thread__c`), `Unique_Key__c` = Id del padre (18) + `|` +
  normalizado.
- `Normalized_Name__c`, `Normalized_Alias__c` y `Unique_Key__c` los calcula siempre el
  sistema: cualquier valor escrito a mano o cargado por API se sobrescribe.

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

### Registros que ya existen

- Todos los registros de la org, incluidos VV.AA. y los datos de ejemplo, acaban con los
  dos campos calculados. Hoy la org solo tiene los datos de ejemplo (cargados con
  `scripts/sample-data.js`) y VV.AA. (dato semilla, `data/seed/`). Cómo (owner,
  2026-12-22):
  1. Revisar los JSON de `data/sample/` con las reglas nuevas (nombres que pasan a chocar,
     autores con dos libros del mismo título normalizado) y ajustar lo necesario; los
     cambios se enseñan al owner.
  2. Tras el deploy de la feature: `clean` de los datos de ejemplo; consultas que confirmen
     que en los 14 objetos no queda nada salvo VV.AA. en `Author__c` (si queda algo que no
     viene del script, se para y se enseña al owner); update del registro de VV.AA.
     (buscado por `Code__c` = `VVAA`, `Name` = «VV.AA.») para que el trigger le calcule los
     campos, conservando su Id; `load` de los datos de ejemplo; consultas finales que
     confirmen que ningún registro tiene el normalizado vacío.
  3. Cada comando se anuncia y lo aprueba el owner.

## Constraints

- API names en inglés, etiquetas en castellano; los nombres los decide el owner.
- Nombres aprobados por el owner (2026-12-22):
  - `Normalized_Name__c` en los 14 objetos con nombre afectado; etiqueta «Nombre
    normalizado», salvo en `Book__c`: «Título normalizado».
  - `Author__c.Normalized_Alias__c`, etiqueta «Alias normalizado».
  - Custom Metadata Type `Spelling_Exception__mdt`, etiqueta «Excepción de escritura»,
    plural «Excepciones de escritura». Un solo campo, `Spelling__c` («Escritura»): la
    palabra tal como se escribe (`FBI`, `VV.AA.`); se compara con la palabra escrita en
    minúsculas. `DeveloperName` de cada registro = la palabra sin signos (`FBI`, `CIA`,
    `TIA`, `MIT`, `VVAA`).
- Longitudes aprobadas por el owner (2026-12-22): `Normalized_Name__c` Text de 81;
  `Author__c.Alias__c` baja de 255 a 254 y `Normalized_Alias__c` es Text de 255, así el
  normalizado siempre cabe y la plataforma impide un alias más largo sin mensaje propio.
  Antes de bajar `Alias__c` se comprueba en la org que ningún alias pasa de 254
  caracteres; si alguno pasa, se para y se pregunta al owner.
- Permisos (owner, 2026-12-22): `Normalized_Name__c` y `Normalized_Alias__c` fuera de los
  formatos de página; en el permission set `LibraryManager`, lectura sí y edición no (como
  hoy `Unique_Key__c`).
- Todo como metadata en `force-app/`, incluidos los registros del Custom Metadata Type.
- Tests de Apex solo por `test-writer`.

## Impact on existing behaviour

- `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `House__c`, `Book_List__c` —
  nombre obligatorio, sin espacios en los extremos y único ignorando mayúsculas, acentos
  (ñ distinta de n; ç equivale a c) y espacios de los extremos; los espacios interiores
  cuentan → la comparación pasa a ser por el normalizado: se mantiene la ç = c y la ñ ≠ n;
  los tramos de espacios interiores pasan a contar como uno; el artículo inicial se mueve
  («La Fundación» ≠ «Fundación», como hoy). Mensajes y campo del error sin cambios.
- `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List_Phase__c`, `Book_List_Lane__c`,
  `Book_List_Thread__c` — `Unique_Key__c` = Id del padre + `|` + nombre en minúsculas (hoy
  sin quitar acentos) → pasa a usar el normalizado, así que nombres de hermanos que hoy
  solo difieren en acentos pasan a chocar (se revisa en los datos de ejemplo). 18 + 1 + 81
  = 100 = longitud actual de `Unique_Key__c`.
- `Book__c` — título obligatorio y sin espacios en los extremos; hoy dos libros pueden
  llamarse igual → sigue siendo así salvo por la regla de duplicados por autor.
- `Book__c` / `BookService.createBook` — los Libro-Autor se guardan por separado; si no se
  guarda ninguno, se vincula VV.AA. → cambia: un fallo por libro duplicado deshace el alta
  entera (ver «Alta de libro completo»).
- `Book__c` — limitación conocida de restaurar desde la papelera → se amplía a los campos
  y reglas de esta feature.
- `Book__c` — VV.AA. al crear con «Saltar control de autor» → VV.AA. no cuenta para
  duplicados, así que no choca.
- `Book_Author__c` — «Un autor solo una vez en cada libro» (error en el campo Autor) → se
  respeta: el error de libro duplicado va como error del registro.
- `Book_Author__c` — «Sustituir VV.AA.» y «Borrar el último autor» → crean vínculos de
  VV.AA., que no cuentan para duplicados.
- Revisión parcial: la metadata no muestra todo lo que depende de estos campos.

## Acceptance (feature-level)

- Tests de Apex de la utilidad, de cada trigger (con un lote de 200 registros) y del
  servicio, en verde; deploy a `biblioteca` correcto.
- Los registros existentes de la org tienen los dos campos calculados (comprobado con
  consultas tras el clean + load).
- `docs/behaviour/` actualizado en los objetos afectados.

## Open questions

- Ninguna.
