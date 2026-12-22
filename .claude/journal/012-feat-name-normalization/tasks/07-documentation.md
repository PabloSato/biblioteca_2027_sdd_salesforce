# Task 07 — documentation

Branch: feat/name-normalization
Depends on: 02, 03, 04, 05
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Actualizar `docs/behaviour/` con lo que esta rama cambia al guardar: nombres en formato
título, campos normalizados, unicidad por el normalizado, libros duplicados por autor, el
deshacer de `BookService.createBook` y la limitación de restaurar desde la papelera.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las tareas 02–05. El ejecutor no necesita abrir el
spec ni esas tareas.

### Campos y cuándo se calculan

- Formato título + normalizado: `Name` (Título) de `Book__c`; `Name` de `Author__c`,
  `Saga__c`, `Universe__c`, `Collection__c`, `Edition__c`, `House__c`, `Room__c`,
  `Bookcase__c`, `Shelf__c`, `Book_List__c`, `Book_List_Phase__c`, `Book_List_Lane__c` y
  `Book_List_Thread__c`; y `Author__c.Alias__c` (→ `Normalized_Alias__c`).
- Solo formato título: `Book__c.Subtitle__c`.
- `Normalized_Name__c` («Nombre normalizado»; en `Book__c`, «Título normalizado») y
  `Normalized_Alias__c` («Alias normalizado») los calcula siempre el sistema: lo escrito a
  mano o cargado por API se sobrescribe. Están fuera de los formatos de página; en
  `LibraryManager`, lectura sí y edición no.
- Se recalculan en cada insert y update, aunque el nombre no cambie, para que volver a
  guardar un registro le aplique las excepciones nuevas.
- `Author__c.Alias__c` pasa a admitir 254 caracteres (antes 255); la plataforma rechaza
  uno más largo sin mensaje propio. El alias no es único.

### Reglas de texto (spec, «Espacios», «Normalizado», «Title case»)

- Espacios: se quitan los de los extremos; todo tramo interior de espacios, tabuladores o
  saltos de línea queda en uno. Un nombre solo de espacios es vacío y se rechaza con el
  mensaje de obligatorio de cada objeto. Subtítulo y alias vacíos se guardan vacíos.
- Normalizado: todo en minúsculas; sin tildes ni diéresis según esta tabla: á à â ä ã å →
  a; é è ê ë → e; í ì î ï → i; ó ò ô ö õ → o; ú ù û ü → u; ý ÿ → y; ç → c (la ñ y
  cualquier otra letra solo pasan a minúsculas). Si empieza por un artículo español (el,
  la, los, las, lo, un, una, unos, unas) como palabra entera seguida de espacio y sin signos
  pegados, pasa al final tras coma y espacio: «La Isla del Tesoro» → «isla del tesoro,
  la». El artículo se detecta antes de quitar tildes («Él» no es artículo). Artículos de
  otros idiomas no se mueven («the hobbit»). «La-La Land» → «la-la land»; «¿La isla?» →
  «¿la isla?»; un nombre que es solo un artículo no mueve nada («El» → «el»). Los signos
  se conservan.
- Formato título: cada palabra empieza en mayúscula y sigue en minúscula, salvo estas, que
  van en minúscula: el, la, los, las, lo, un, una, unos, unas, al, del, a, ante, bajo, con,
  contra, de, desde, en, entre, hacia, hasta, para, por, según, sin, sobre, tras, y, e, o,
  u, ni, que. Esas van en mayúscula si son la primera palabra, si la anterior termina en
  «.» o «:», o si empiezan por «¿» o «¡» («Dune: El Mesías»; «¿Quién Es el Asesino?»); el
  paréntesis no fuerza mayúscula («Dune (el Mesías)»). Las tildes no se añaden. Romanos
  del I al XXXIX en mayúsculas («Lo que VI», aceptado). Guion: cada parte sigue las reglas
  de palabra y nunca cuenta como primera («Spider-Man», «Cara-a-Cara», «Luis-XIV»). Signos
  pegados al principio y al final se apartan y se devuelven («(el Regreso)», «"Dune"»).
  Dentro de una palabra, la letra tras un punto o un apóstrofo va en mayúscula
  («J.R.R. Tolkien», «O'Brien»). Una palabra que empieza por número sigue en minúscula
  («3er Asalto»). Las mayúsculas interiores se pierden salvo excepción («Mcdonald»).
- Excepciones de escritura (`Spelling_Exception__mdt`, campo `Spelling__c`; registros
  iniciales FBI, CIA, TIA, MIT, VV.AA.): mandan sobre todas las reglas, también sobre la
  mayúscula de la primera palabra. Se comparan sin distinguir mayúsculas pero sí tildes
  («tía» no es «TIA»), primero con los signos pegados y luego sin ellos («vv.aa.» →
  «VV.AA.»; «fbi,» → «FBI,»). Pueden tener varias palabras («EE. UU.»); si varias casan en
  el mismo sitio, gana la más larga. En el normalizado no cambian nada.
- Ejemplo: «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla del
  tesoro, la».

### Unicidad (tareas 02 y 03)

- `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `House__c`, `Book_List__c`:
  únicos en toda la app, comparando `Normalized_Name__c`. Mensajes sin cambios, en el campo
  Nombre: «Ya existe un autor con ese nombre.», «Ya existe una saga con ese nombre.», «Ya
  existe un universo con ese nombre.», «Ya existe una colección con ese nombre.», «Ya
  existe una casa con ese nombre.», «Ya existe una lista con ese nombre.». El primero de la
  carga gana.
- `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List_Phase__c`, `Book_List_Lane__c`,
  `Book_List_Thread__c`: únicos dentro de su padre; `Unique_Key__c` = Id del padre (18) +
  `|` + `Normalized_Name__c`. Mensajes sin cambios. Hermanos que antes solo diferían en
  tildes pasan a chocar.
- Con el normalizado: no cuentan mayúsculas, tildes ni diéresis (ñ ≠ n; ç = c), ni los
  espacios de los extremos; varios espacios seguidos cuentan como uno; el artículo inicial
  sí cuenta («La Fundación» ≠ «Fundación»); «J.R.R. Tolkien» ≠ «J. R. R. Tolkien».
- `Book__c` y `Edition__c` siguen sin nombre único (salvo la regla de libros duplicados).

### Libros duplicados por autor (tarea 05)

- Un autor (salvo VV.AA., `Code__c` = `VVAA`) no puede estar vinculado a dos libros con el
  mismo `Normalized_Name__c`.
- En `Book_Author__c` (al crear y al cambiar el autor): error del registro, no del campo
  Autor: «{Autor} ya tiene otro libro con este título: «{Título}».». No se comprueba un
  vínculo ya rechazado por otra regla (p. ej. «Este autor ya está en este libro.»).
- En `Book__c` (al cambiar el título, solo si cambia el normalizado y no está vacío): error
  en el campo Título. Un autor: el mismo texto. Varios: «Ya hay otros libros con este
  título: Ana Pérez («La Isla»); Luis Gil («La Isla»).», autores por orden alfabético,
  separados por «; ».
- `{Autor}` = nombre del autor; `{Título}` = título visible del otro libro (si son varios,
  el primero en orden alfabético). En una misma carga gana el primero.
- Los vínculos de VV.AA. («Saltar control de autor», «Sustituir VV.AA.», «Borrar el último
  autor», alta sin autores) no cuentan.
- `BookService.createBook`: si algún Libro-Autor falla por esta regla, el alta se deshace
  entera (sin libro, Libro-Autor, VV.AA. ni edición); el resultado trae `bookId` vacío,
  en `errors` el mensaje de cada autor que choca (una vez por autor, en el orden de la
  lista) y en `authorFailures` esos autores con su rol y el mismo mensaje. Nunca lanza.
  Los fallos por otras causas siguen como antes.

### Restaurar desde la papelera (spec, «Out of scope»)

- No recalcula los campos ni comprueba la unicidad ni el libro duplicado; el registro
  conserva lo que tenía y se corrige al volver a guardarlo. Excepción: un libro duplicado
  restaurado no da error al volver a guardarlo mientras no cambie su título normalizado,
  porque el libro duplicado solo se comprueba cuando cambia el título normalizado.

## Work order

Formato: `.claude/templates/behaviour-template.md`. En castellano; API names, mensajes y
rutas tal cual. Una sección que se reescribe conserva su **Desde** original y le añade
`; cambia en 012-feat-name-normalization`. Una sección nueva lleva
**Desde:** 012-feat-name-normalization.

### 0. Comprobar antes de escribir

Para cada entrada, abrir el código y la metadata que cita en **Código** y comprobar que el
texto coincide con lo implementado (mensajes exactos, eventos del trigger, clases,
etiquetas, longitudes, rutas). Rutas que hay que confirmar porque esta tarea no las vio:
`force-app/main/default/classes/TextNormalizer.cls`,
`force-app/main/default/classes/AuthorHandler.cls`,
`force-app/main/default/objects/Spelling_Exception__mdt/` y los registros de
`force-app/main/default/customMetadata/`. **Si algo difiere, parar y avisar al owner**; no
se ajusta ni el doc ni el código por cuenta propia.

Al renombrar un encabezado cambia su ancla: buscar con Grep en `docs/` los enlaces al ancla
antigua y actualizarlos.

### 1. Fichero nuevo `docs/behaviour/Spelling_Exception__mdt.md`

Cabecera de la plantilla con `Spelling_Exception__mdt`. Dos secciones:

**`## Reglas de escritura de nombres y títulos`**

- **Tipo:** reglas de texto usadas por los triggers de otros objetos.
- **Se dispara:** al crear o editar un registro de cualquiera de los 14 objetos con nombre
  (lista del contexto), desde la interfaz o por API/cargas de datos.
- **Hace:** el texto completo de «Reglas de texto» del contexto (espacios, formato título,
  excepciones y normalizado), con sus ejemplos, en prosa o en sublistas. Termina con la
  lista de objetos y campos afectados, y con el ejemplo «lA iSla DeL tEsOrO».
- **Código:** `force-app/main/default/classes/TextNormalizer.cls`;
  `force-app/main/default/objects/Spelling_Exception__mdt/`;
  `force-app/main/default/customMetadata/`
- **Desde:** 012-feat-name-normalization

**`## Cambiar una excepción no recalcula lo guardado`**

- **Tipo:** limitación conocida.
- **Se dispara:** al añadir, cambiar o borrar un registro de `Spelling_Exception__mdt`.
- **Hace:** los registros ya guardados no cambian; toman la excepción nueva la próxima vez
  que se guardan, aunque no se toque el nombre. En el normalizado las excepciones no cambian
  nada.
- **Código:** `force-app/main/default/classes/TextNormalizer.cls`
- **Desde:** 012-feat-name-normalization

En las secciones siguientes, «[reglas de escritura]» es el enlace
`Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos`.

### 2. Objetos con nombre único en toda la app

Ficheros: `Author__c.md`, `Saga__c.md`, `Universe__c.md`, `Collection__c.md`,
`House__c.md`, `Book_List__c.md`. En cada uno, con `{objeto}` = autor, saga, universo,
colección, casa, lista y `{mensaje}` = el suyo de «Unicidad»:

**a)** `## Nombre obligatorio y sin espacios en los extremos` se renombra a
`## Nombre en formato título y nombre normalizado`, y su **Hace** pasa a:

> Guarda `Name` según las [reglas de escritura]: sin espacios en los extremos, cada tramo
> interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título.
> Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes
> ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro,
> la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o
> cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager`
> solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en
> el campo Nombre.

**Se dispara:** «al crear o editar un {objeto}, desde la interfaz o por API/cargas de
datos.». **Código:** el trigger actual (→ `RecordNameUniqueness`, `TextNormalizer`).

**b)** `## Nombre único` (en `Book_List__c.md`, `## Nombre único en toda la app`; el
encabezado no cambia), **Hace** pasa a:

> Impide guardar si otro {objeto} ya tiene el mismo `Normalized_Name__c`, con «{mensaje}»
> en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí
> es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios
> espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y
> «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R.
> Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otros {objeto}s (en
> plural correcto). Si una misma carga trae dos nombres iguales, se guarda el primero y se
> rechaza el siguiente.

Se mantiene la frase actual sobre otros objetos si la hay (p. ej. «un libro, una saga, etc.
pueden llamarse igual»). **Código:** añadir `TextNormalizer` si no está.

**c)** Papelera. En `Book_List__c.md`, añadir al **Hace** de
`## Limitación conocida: restaurar una lista desde la papelera` la frase P1. En los otros
cinco, sección nueva al final `## Limitación conocida: restaurar un {objeto} desde la
papelera` (con artículo correcto: «una saga», «una colección», «una casa»):

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un {objeto} desde la papelera.
- **Hace:** P1.
- **Código:** el trigger del objeto (sin evento after undelete)
- **Desde:** 012-feat-name-normalization

**P1:** «Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el
registro vuelve con lo que tenía y se corrige al volver a guardarlo.»

**d)** Solo `Author__c.md`:

- Sección nueva, tras la de nombre único: `## Alias en formato título y alias normalizado`
  — **Tipo:** trigger (before insert/update). **Se dispara:** al crear o editar un autor,
  desde la interfaz o por API/cargas de datos. **Hace:** guarda `Alias__c` según las
  [reglas de escritura] y calcula `Normalized_Alias__c` («Alias normalizado») con las
  mismas reglas que el nombre normalizado, en cada guardado y sobrescribiendo lo escrito a
  mano. Un alias vacío o solo con espacios se guarda vacío, y su normalizado también. El
  alias admite hasta 254 caracteres (la plataforma rechaza uno más largo) y no es único.
  **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `AuthorHandler`,
  `TextNormalizer`).
- Sección nueva `## Sus libros no pueden repetir título (resumen)` — **Tipo:** trigger
  (en `Book_Author__c` y `Book__c`). **Hace:** un autor, salvo VV.AA., no puede estar en
  dos libros con el mismo título normalizado; se comprueba al vincularlo a un libro, al
  cambiar el autor de un Libro-Autor y al cambiar el título de uno de sus libros (ver
  [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)
  y [Book__c — Un autor no puede tener dos libros con el mismo título](Book__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
  **Código:** `BookAuthorTrigger.trigger` (→ `BookAuthorHandler`); `BookTrigger.trigger`
  (→ `BookHandler`), con ruta completa.
- `## Código y el autor VV.AA.`: añadir a la lista de usos de VV.AA. que no cuenta para la
  regla de libros duplicados, con enlace a la sección de `Book_Author__c`.

### 3. Objetos con nombre único dentro de su padre

Ficheros: `Room__c.md`, `Bookcase__c.md`, `Shelf__c.md`, `Book_List_Phase__c.md`,
`Book_List_Lane__c.md`, `Book_List_Thread__c.md`.

**a)** `## Nombre obligatorio y sin espacios en los extremos` → igual que 2a, con
**Código** el trigger actual (→ `LocationHandler`, `TextNormalizer`).

**b)** `## Clave única calculada por el sistema` (en fase, carril e hilo, `## Claves
calculadas por el sistema`): cambiar solo lo que describe `Unique_Key__c`, que pasa a ser
«el Id del padre, `|` y el `Normalized_Name__c`». Lo demás de la sección (otras claves,
`BookListNumbering`) no se toca.

**c)** `## Nombre único dentro de su …`: el mensaje y el encabezado no cambian. La
descripción de la comparación pasa a ser la de 2b (por `Normalized_Name__c`), limitada a
los hermanos del mismo padre, y se añade: «Hermanos que antes solo diferían en tildes
pasan a chocar.».

**d)** Papelera. En fase, carril e hilo, añadir P2 al **Hace** de la sección de limitación
que ya existe. En `Room__c.md`, `Bookcase__c.md` y `Shelf__c.md`, sección nueva al final
como en 2c («una habitación», «una estantería», «una balda»), con **Hace** P2.

**P2:** «Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni
comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a
guardarlo.»

### 4. `Book__c.md`

**a)** `## Título obligatorio y sin espacios en los extremos` → `## Título y subtítulo en
formato título; título normalizado`. **Hace:** como 2a, con `Normalized_Name__c` («Título
normalizado») y el mensaje «El título es obligatorio.» en el campo Título; y además: «El
subtítulo (`Subtitle__c`) se guarda en formato título, sin normalizado; vacío o solo con
espacios se guarda vacío.». Dos libros pueden seguir llamándose igual, salvo por la regla
de libros duplicados. **Código:** `BookTrigger.trigger` (→ `BookHandler`,
`TextNormalizer`).

**b)** Sección nueva, tras la anterior: `## Un autor no puede tener dos libros con el mismo
título`

- **Tipo:** trigger (before update)
- **Se dispara:** al cambiar el título de un libro que ya tiene autores, desde la interfaz
  o por API/cargas de datos, solo si cambia su `Normalized_Name__c` (un cambio solo de
  mayúsculas o tildes no se comprueba). Un título vacío no se comprueba (ya lleva «El
  título es obligatorio.»).
- **Hace:** si alguno de sus autores, salvo VV.AA., ya tiene otro libro con el mismo título
  normalizado, impide guardar con un error en el campo Título. Con un autor: «{Autor} ya
  tiene otro libro con este título: «{Título}».». Con varios, un solo mensaje que los
  enumera por orden alfabético, separados por «; »: «Ya hay otros libros con este título:
  Ana Pérez («La Isla»); Luis Gil («La Isla»).». `{Título}` es el título del otro libro
  (si son varios, el primero en orden alfabético). Si una misma carga renombra dos libros
  del mismo autor al mismo título, se guarda el primero y se rechaza el siguiente. Al crear
  un libro no se comprueba aquí, sino al vincularle autores (ver
  [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 012-feat-name-normalization

**c)** `## Alta de libros (`BookService.createBook`)`: añadir al **Hace** el párrafo de
`createBook` del contexto («si algún Libro-Autor falla por esta regla…»), con enlace a la
sección de `Book_Author__c`. **Código:** añadir `BookAuthorHandler.cls` si no está.

**d)** `## VV.AA. como autor al crear con «Saltar control de autor»`: añadir «VV.AA. no
cuenta para la regla de libros duplicados, así que no choca.».

**e)** `## Limitación conocida: restaurar un libro desde la papelera`: añadir al **Hace**:
«Restaurar tampoco recalcula `Name`, `Normalized_Name__c` ni `Subtitle__c`, ni comprueba
la regla de libros duplicados: el libro vuelve con lo que tenía y se corrige al volver a
guardarlo. Un libro duplicado restaurado no da error al volver a guardarlo mientras no
cambie su título normalizado, porque la regla solo se comprueba cuando cambia.».

### 5. `Edition__c.md`

**a)** `## Nombre obligatorio y sin espacios en los extremos` → como 2a, con «El nombre es
obligatorio.», y añadir: «El nombre de edición no es único: dos ediciones pueden tener el
mismo normalizado.». **Código:** `EditionTrigger.trigger` (→ `EditionHandler`,
`TextNormalizer`).

**b)** `## Limitación conocida: restaurar una edición desde la papelera`: añadir «Restaurar
tampoco recalcula `Name` ni `Normalized_Name__c`; se corrigen al volver a guardar la
edición.».

### 6. `Book_Author__c.md`

**a)** Sección nueva, tras `## Un autor solo una vez en cada libro`: `## Un autor no puede
tener dos libros con el mismo título`

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear un Libro-Autor o al cambiarle el autor, desde la interfaz o por
  API/cargas de datos, también entre registros de la misma carga.
- **Hace:** si el autor, salvo VV.AA., ya está en otro libro con el mismo título
  normalizado (`Book__c.Normalized_Name__c`), impide guardar con un error del registro (no
  en el campo Autor): «{Autor} ya tiene otro libro con este título: «{Título}».»,
  `{Título}` = título del otro libro (si son varios, el primero en orden alfabético). Si
  una misma carga vincula el autor a dos libros con el mismo título, se guarda el primero y
  se rechaza el siguiente. No se comprueba un Libro-Autor ya rechazado por «Este autor ya
  está en este libro.». Los vínculos de VV.AA., incluidos los que crean «Sustituir VV.AA.»,
  «Borrar el último autor» y «Saltar control de autor», no cuentan. En el alta de libros,
  un fallo por esta regla deshace el alta entera (ver
  [Book__c — Alta de libros](Book__c.md#alta-de-libros-bookservicecreatebook)). Al
  cambiar el título de un libro, la misma regla se comprueba en el libro (ver
  [Book__c — Un autor no puede tener dos libros con el mismo título](Book__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→
  `BookAuthorHandler`)
- **Desde:** 012-feat-name-normalization

Confirmar con el ancla que ya use `docs/` para `Alta de libros` (buscar con Grep) antes de
escribir el enlace.

### 7. Lo que no se documenta

- El método del texto buscado (`normalizeSearch`): no actúa al guardar.
- `Copy__c`: su nombre es un AutoNumber y no cambia.
- Sinopsis, biografía, descripciones, notas, códigos e ISBN: no cambian.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Cada entrada escrita coincide con el código y la metadata que cita (punto 0); no
      hubo diferencias, o el owner decidió sobre las que hubo.
- [ ] `docs/behaviour/Spelling_Exception__mdt.md` creado con sus dos secciones.
- [ ] Los 14 ficheros de objeto con nombre y `Book_Author__c.md` actualizados según los
      puntos 2–6; los 14 tienen su entrada de papelera.
- [ ] Ningún enlace de `docs/` apunta a un ancla que ya no existe (Grep de las anclas
      antiguas renombradas).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green: lo corre el pre-commit; no se lanza a mano.
- [ ] Deployed to `biblioteca`: no aplica, solo cambian ficheros de `docs/`.

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: el owner revisa el texto en Gate B.

## Out of scope for this task

- Código, metadata, tests y datos: no se tocan. Si un doc no coincide con el código, se
  para y se avisa.
- `docs/behaviour/` de objetos sin nombre afectado (`Copy__c`, `Book_Edition__c`,
  `Book_List_Item__c`, `Book_List_Item_Link__c`, `Book_List_Thread_Item__c`).
- Secciones de los ficheros afectados que esta tarea no nombra.
- `CLAUDE.md`, `docs/command-sheet.md` y las reglas de `.claude/`.
