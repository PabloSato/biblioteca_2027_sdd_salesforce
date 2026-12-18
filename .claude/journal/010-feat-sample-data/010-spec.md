# Spec — 010 feat/sample-data

Status: In progress

## Goal (the destination)

El owner puede llenar la org `biblioteca` con un juego de datos de ejemplo, con libros reales
y conocidos, que cubre todos los objetos de la app, para navegarla sin meter datos a mano; y
puede quitarlo después sin tocar jamás un registro que no haya cargado ese juego de datos
(sus libros reales y el autor semilla «VV.AA.» conviven en la misma org).

Ampliación (owner, 2026-12-14, rama reabierta): desde la pestaña de cada objeto, el owner
puede ver todos los registros de ese objeto, no solo los vistos recientemente.

Ampliación 2 (owner, 2026-12-18): en las páginas estándar, una habitación, estantería, balda
o copia dice dónde está con su ruta completa desde la casa («Ubicación»), no solo el nombre
de su padre directo; así dos «Balda 1» de estanterías distintas se distinguen, también al
elegirlas en un lookup.

## In scope

- Ficheros de datos de ejemplo para `sf data import tree` (JSON + fichero de plan) en una
  carpeta del repo propia de los datos de ejemplo, `data/sample/`, separada de los datos
  semilla (`data/seed/`) — decisión previa del owner: semilla y ejemplo nunca comparten
  fichero ni carpeta.
- Una forma de cargarlos que guarda los Ids de lo cargado en un fichero que no va a git.
- Una forma de borrarlos que borra solo esos Ids.
- Comprobación de carga → borrado → recarga contra `biblioteca`, con recuentos por objeto.
- (Ampliación) Una list view «Todos los registros» en cada uno de los 12 objetos con
  pestaña, como metadata en `force-app/`.
- (Ampliación 2) Campo fórmula «Ubicación» (`Location_Path__c`) en `Room__c`,
  `Bookcase__c`, `Shelf__c` y `Copy__c`, con su permiso de lectura en `LibraryManager`;
  compact layout por defecto en esos cuatro objetos; search layouts de `Room__c`,
  `Bookcase__c` y `Shelf__c`; columna «Ubicación» en lugar del padre en la lista de copias
  de Edición y en las list views `All` de esos cuatro objetos; `docs/behaviour` de los
  objetos afectados.

## Out of scope

- Cualquier cambio en `force-app/` (objetos, campos, validaciones, triggers, permisos)
  distinto de las list views de la ampliación y de lo listado en la ampliación 2.
- (Ampliación 2) «Ubicación» en `House__c` (es la raíz) o en otros objetos; añadirla al
  cuerpo de las fichas; quitar los lookups al padre de las fichas; enlaces en la ruta;
  cambios en las FlexiPages; otras columnas o list views; Apex.
- List views en objetos sin pestaña (`Book_Author__c`, `Book_Edition__c` y los hijos de
  `Book_List__c`).
- Otras list views con filtros, y cambios en «Recently Viewed».
- El autor «VV.AA.» y el fichero de datos semilla: ni se usan, ni se modifican, ni se borran.
- `Skill_Probe__c`: no recibe datos de ejemplo.
- Pruebas manuales en la org (en el navegador).

## Requirements — observable behaviour

### Juego de datos

Con los objetos y campos que ya existen en `force-app/`, respetando sus campos obligatorios,
validaciones y reglas de unicidad (ver Impact). Libros reales y conocidos, con títulos y
autores reales.

- Ubicación: una casa (`House__c`), una habitación (`Room__c`) en ella, una estantería
  (`Bookcase__c`) en la habitación y dos baldas (`Shelf__c`) en la estantería.
- Autores (`Author__c`) propios del juego de datos, unidos a sus libros por `Book_Author__c`.
  No usa «VV.AA.».
- Una saga (`Saga__c`) con universo (`Universe__c`) y dos libros (`Book__c`) en ella, cada
  uno con su `Saga_Number__c`.
- Un libro sin saga con universo propio (`Book__c.Universe__c`).
- Una antología: una edición (`Edition__c`) con dos libros (`Book_Edition__c`).
- Una colección (`Collection__c`) con al menos una edición.
- Cada edición con al menos una copia (`Copy__c`) en una balda.
- Un libro sin ediciones ni copias.
- Una lista (`Book_List__c`) con dos fases (`Book_List_Phase__c`), un carril
  (`Book_List_Lane__c`), un hilo (`Book_List_Thread__c`), varios libros de la lista
  (`Book_List_Item__c`, que apuntan a libros del juego de datos), al menos un libro del hilo
  (`Book_List_Thread_Item__c`) y un diálogo (`Book_List_Item_Link__c`) entre dos libros de
  la lista: cada objeto de las listas tiene al menos un registro.
- ISBN (`Edition__c.ISBN__c`): vacío o con formato válido (regla `ISBN_Format`).

#### Registros exactos (owner)

Solo los campos indicados; el resto de campos opcionales queda vacío (sin ISBN, sinopsis,
subtítulo, etiquetas, URL de portada ni nº en la colección). `Languages__c` no se carga
(toma el valor por defecto «Español»). Ningún campo de clave (`Unique_Key__c`,
`Order_Key__c`, `Position_Key__c`) se carga: los calcula el sistema.

- `House__c`: «Casa de ejemplo».
- `Room__c`: «Salón», en «Casa de ejemplo».
- `Bookcase__c`: «Estantería del salón», en «Salón».
- `Shelf__c`: «Balda 1» y «Balda 2», en «Estantería del salón».
- `Author__c`: «J.R.R. Tolkien», «Jorge Luis Borges».
- `Universe__c`: «Tierra Media».
- `Saga__c`: «El Señor de los Anillos», `Universe__c` = «Tierra Media».
- `Book__c` (5):
  - «La Comunidad del Anillo»: saga «El Señor de los Anillos», `Saga_Number__c` = 1,
    `Reading_Status__c` = `InProgress`.
  - «Las Dos Torres»: saga «El Señor de los Anillos», `Saga_Number__c` = 2,
    `Reading_Status__c` = `Pending`. Sin ediciones, sin copias y en ninguna lista.
  - «El Hobbit»: sin saga, `Universe__c` (universo propio) = «Tierra Media»,
    `Reading_Status__c` = `Read`.
  - «Ficciones»: sin saga ni universo, `Reading_Status__c` = `Pending`.
  - «El Aleph»: sin saga ni universo, `Reading_Status__c` = `Pending`.
- `Book_Author__c` (5), todos con `Role__c` = `Author`: Tolkien en «La Comunidad del
  Anillo», «Las Dos Torres» y «El Hobbit»; Borges en «Ficciones» y «El Aleph».
- `Collection__c`: «Booket».
- `Edition__c` (3):
  - «El Hobbit»: `Edition_Type__c` = `Pocket`, `Pages__c` = 320, `Collection__c` = «Booket».
  - «La Comunidad del Anillo»: `Edition_Type__c` = `Hardcover`, `Pages__c` = 576.
  - «Ficciones / El Aleph» (la antología): `Edition_Type__c` = `Cartone`, `Pages__c` = 400.
  - Las páginas son aproximadas (el campo es obligatorio).
- `Book_Edition__c` (4): «El Hobbit» en la edición «El Hobbit»; «La Comunidad del Anillo»
  en la edición «La Comunidad del Anillo»; «Ficciones» y «El Aleph» en «Ficciones / El
  Aleph».
- `Copy__c` (3): una por edición; «El Hobbit» y «La Comunidad del Anillo» en «Balda 1»;
  «Ficciones / El Aleph» en «Balda 2».
- `Book_List__c`: «Clásicos de la fantasía».
- `Book_List_Phase__c` (2): «Primeros pasos» (`Order__c` = 1) y «Profundizar»
  (`Order__c` = 2).
- `Book_List_Lane__c`: «Tolkien».
- `Book_List_Thread__c`: «Tierra Media».
- `Book_List_Item__c` (3):
  - «El Hobbit»: `Position__c` = 1, fase «Primeros pasos», carril «Tolkien»,
    `Inclusion_Status__c` = `Included`.
  - «La Comunidad del Anillo»: `Position__c` = 2, fase «Profundizar», carril «Tolkien»,
    `Inclusion_Status__c` = `Included`.
  - «Ficciones»: `Position__c` = 3, fase «Profundizar», sin carril,
    `Inclusion_Status__c` = `Candidate`.
- `Book_List_Thread_Item__c` (2), en el hilo «Tierra Media»: «El Hobbit» (`Order__c` = 1)
  y «La Comunidad del Anillo» (`Order__c` = 2).
- `Book_List_Item_Link__c` (1): libro A «El Hobbit», libro B «Ficciones», sin nota.

Total: 41 registros.

### Carga

- Si el fichero de Ids ya existe (datos de ejemplo ya cargados), no carga nada y lo dice.
- Si no existe, carga el juego de datos y guarda los Ids de todo lo creado en un fichero que
  no va a git.
- Sin comprobación previa de choques con otros datos de la org: son datos de prueba
  temporales (se cargan, se prueba y se borran). Si un nombre único o un ISBN ya existe, la
  carga falla con el mensaje de la plataforma (owner).
- Si la carga falla a medias (parte de los registros ya creados), el script dice que ha
  fallado, muestra el error y guarda igualmente en el fichero de Ids todo lo que sí llegó a
  crear: la limpieza normal lo quita y después se puede volver a cargar desde cero (owner).

### Limpieza

- Borra solo los registros cuyos Ids guardó la carga, en un orden que respeta las
  restricciones de borrado (primero lo que depende; al final las casas), y después borra el
  fichero de Ids.
- Nunca borra «VV.AA.» ni ningún registro que no esté en el fichero de Ids.
- Borrado normal (los registros van a la papelera), no definitivo (owner).
- Un Id del fichero que ya no existe en la org (por ejemplo, borrado a mano durante las
  pruebas) se salta sin error y la limpieza sigue (owner).
- Si un borrado falla (algo lo bloquea), la limpieza se para, muestra el error y deja el
  fichero de Ids solo con lo que queda por borrar, para reintentarla después (owner).
- Si no existe el fichero de Ids, no borra nada y lo dice.

### Forma de uso

- Un solo script con dos opciones: `load` (carga) y `clean` (limpieza) (owner).
- Trabaja siempre contra la org `biblioteca`; no recibe la org como parámetro (owner).
- No pide confirmación interactiva: la aprobación del owner es la del comando, antes de
  lanzarlo (owner).
- El fichero de Ids vive en `data/sample/`, junto a los JSON, y está en `.gitignore`
  (owner).

### List views «Todos los registros» (ampliación)

- Objetos: los 12 con pestaña: `Author__c`, `Book__c`, `Book_List__c`, `Bookcase__c`,
  `Collection__c`, `Copy__c`, `Edition__c`, `House__c`, `Room__c`, `Saga__c`, `Shelf__c`,
  `Universe__c`.
- En cada uno, una list view con API name `All` y etiqueta «Todos los registros» (owner).
- Sin filtros: muestra todos los registros del objeto (owner).
- Visible para todos los usuarios de la org; la org tiene un solo usuario, el owner (owner).
- En el selector de vistas de la pestaña aparece junto a «Recently Viewed».
- Columnas, en este orden (owner):
  - `House__c`, `Universe__c`, `Collection__c`: nombre.
  - `Room__c`: nombre, `House__c`.
  - `Bookcase__c`: nombre, `Room__c`.
  - `Shelf__c`: nombre, `Bookcase__c`.
  - `Author__c`: nombre, `Alias__c`.
  - `Saga__c`: nombre, `Universe__c`.
  - `Book__c`: nombre, `Saga__c`, `Saga_Number__c`, `Effective_Universe__c`,
    `Reading_Status__c`.
  - `Edition__c`: nombre, `Edition_Type__c`, `Collection__c`, `Pages__c`, `ISBN__c`.
  - `Copy__c`: número (autonumérico), `Edition__c`, `Shelf__c`.
  - `Book_List__c`: nombre, `Version__c`.
  - Nota (ampliación 2): en `Room__c`, `Bookcase__c`, `Shelf__c` y `Copy__c`, la columna
    del padre pasa a ser «Ubicación» — ver «Ruta de ubicación».
- Orden de las filas: el que pone la plataforma por defecto; la list view no fija orden
  (la metadata `ListView` no tiene campo de orden) — decisión del owner, 2026-12-18 (Phase 2).

### Ruta de ubicación «Ubicación» (ampliación 2)

- Campo fórmula de texto, API name `Location_Path__c`, etiqueta «Ubicación», el mismo en
  los cuatro objetos (owner). Une los nombres con « › » (espacio, ›, espacio):
  - `Room__c`: nombre de la casa.
  - `Bookcase__c`: casa › habitación.
  - `Shelf__c`: casa › habitación › estantería.
  - `Copy__c`: casa › habitación › estantería › balda.
- Los cuatro lookups de la cadena son obligatorios: la ruta nunca tiene tramos vacíos.
- Solo lectura en el permission set `LibraryManager`, como el resto de fórmulas (owner).
- Compact layout en cada uno de los cuatro objetos, API name `Location_Path`, etiqueta
  «Ubicación», con los campos nombre (en `Copy__c`, el número) y «Ubicación», en ese
  orden; asignado como compact layout por defecto del objeto: es lo que se ve en la cabecera
  de la ficha (owner).
- Donde el padre directo solo se muestra, «Ubicación» lo sustituye (owner, 2026-12-18):
  - Lista relacionada de copias en la página de Edición: número, «Ubicación» (antes:
    número, `Shelf__c`).
  - List views `All` (cambia las columnas de la ampliación anterior):
    - `Copy__c`: número, `Edition__c`, «Ubicación» (antes `Shelf__c`).
    - `Shelf__c`: nombre, «Ubicación» (antes `Bookcase__c`).
    - `Bookcase__c`: nombre, «Ubicación» (antes `Room__c`).
    - `Room__c`: nombre, «Ubicación» (antes `House__c`).
  - «Ubicación» es texto sin enlace: en esas columnas se pierde el enlace al padre; aceptado
    (owner).
- En la ficha (page layout) de Copia, Balda, Estantería y Habitación el lookup al padre se
  mantiene (es el campo que se edita) y «Ubicación» no se añade al cuerpo: la ruta se ve en
  la cabecera por el compact layout (owner).
- Resultados de búsqueda de los lookups: en `Room__c`, `Bookcase__c` y `Shelf__c`,
  «Ubicación» es el campo adicional (único) de los search layouts «Search Results» y
  «Lookup Dialogs», para que al elegir una habitación, estantería o balda en un lookup se
  vea su ruta junto al nombre (owner). NO COMPROBADO con la documentación: no se pudo leer
  (help.salesforce.com vacío, developer.salesforce.com 403). Se ponen los dos para cubrir
  cuál use Lightning; aceptado por el owner sin verificación en el navegador.

## Constraints

- `jq` no está en el contenedor: para leer JSON, Node o Python (owner).
- Cada escritura de datos en la org (carga, borrado) necesita la aprobación del owner del
  comando exacto (owner).
- Sin navegador: todo se comprueba con consultas desde la terminal.
- `sf data import tree` solo enlaza registros del mismo import: el juego de datos no puede
  apuntar a registros que ya existen en la org (owner).

## Impact on existing behaviour

Comportamientos documentados en `docs/behaviour/` que la carga y la limpieza disparan o
deben respetar:

- `House__c`, `Author__c`, `Universe__c`, `Saga__c`, `Collection__c`, `Book_List__c` —
  nombre obligatorio y único en toda la org (sin contar mayúsculas, acentos ni espacios de
  los extremos) → si un nombre ya existe en la org, la carga falla (aceptado, ver Carga).
- `Room__c`, `Bookcase__c`, `Shelf__c` — nombre único dentro de su padre; `Unique_Key__c`
  la calcula el sistema → no se cargan claves; sin conflicto con datos reales (cuelgan de la
  casa de ejemplo).
- `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c` — nombre único dentro de
  la lista; fases con `Order__c` obligatorio, entero > 0, único en la lista.
- `Book_List_Item__c` — `Position__c` obligatorio, entero > 0, único en la lista; un libro
  una sola vez por lista; fase y carril de la misma lista; `Inclusion_Status__c` restringido
  (`Included`, `Candidate`, `Extra`, `Discarded`).
- `Book_List_Thread_Item__c` — el libro de la lista debe ser de la misma lista que el hilo;
  `Order__c` opcional, entero > 0, único en el hilo.
- `Book_List_Item_Link__c` — libro A y B obligatorios, de la misma lista, distintos, par
  único en cualquier orden.
- `Book__c` — saga ⇒ `Saga_Number__c` obligatorio (≥ 0, único en la saga) y sin universo
  propio; sin saga ⇒ sin número. `Reading_Status__c` obligatorio (`Read`, `InProgress`,
  `Pending`; por defecto `Pending`). Título no único.
- `Book_Author__c` — `Role__c` obligatorio (`Author`, `Illustrator`, `AuthorAndIllustrator`;
  por defecto `Author`); un autor una vez por libro.
- `Edition__c` — `Pages__c` obligatorio, entero > 0; `Edition_Type__c` obligatorio
  (`Hardcover`, `Cartone`, `Pocket`, `DeluxeEdition`, `Ebook`); `ISBN__c` con formato
  válido y único en toda la org → el juego de datos no lleva ISBN; `Collection_Number__c` solo con colección, entero > 0. `Languages__c` por defecto
  `Spanish`.
- `Book_Edition__c` — un libro una vez por edición.
- `Copy__c` — `Edition__c` y `Shelf__c` obligatorios.
- Restricciones de borrado que fijan el orden de la limpieza: un autor con Libro-Autor, un
  libro con Libro-Edición o en una lista, una saga o un universo con libros (y un universo
  con sagas), una colección con ediciones, una edición o una balda con copias, y cada nivel
  de ubicación con hijos no se pueden borrar; dentro de una lista, un libro de la lista con
  diálogos y una fase o un carril con libros no se pueden borrar directamente. Cascadas:
  borrar un libro borra sus Libro-Autor; borrar una edición, sus Libro-Edición; borrar una
  lista, todo su contenido; borrar un hilo o un libro de la lista, sus libros del hilo.

- (Ampliación 2) `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`: al renombrar uno, la
  «Ubicación» de todo lo que cuelga de él muestra el nombre nuevo sin editar esos registros
  (fórmula); al cambiar el padre de una habitación, estantería, balda o copia, su
  «Ubicación» cambia con él. No cambia ninguna validación, unicidad ni restricción de borrado.

## Acceptance (feature-level)

- Contra `biblioteca`: cargar, borrar y volver a cargar sin errores, con una consulta que
  cuenta todos los registros de cada uno de los 20 objetos de la app (todos los de
  `force-app/` salvo `Skill_Probe__c`) después de cada paso (owner):
  - tras cargar (y tras recargar): `House__c` 1, `Room__c` 1, `Bookcase__c` 1, `Shelf__c` 2,
    `Author__c` 3 (2 + «VV.AA.»), `Universe__c` 1, `Saga__c` 1, `Book__c` 5,
    `Book_Author__c` 5, `Collection__c` 1, `Edition__c` 3, `Book_Edition__c` 4, `Copy__c` 3,
    `Book_List__c` 1, `Book_List_Phase__c` 2, `Book_List_Lane__c` 1, `Book_List_Thread__c` 1,
    `Book_List_Item__c` 3, `Book_List_Thread_Item__c` 2, `Book_List_Item_Link__c` 1; y el
    fichero de Ids contiene 41 Ids;
  - tras limpiar: todo a 0 salvo `Author__c` = 1 («VV.AA.») — la org no tiene hoy otros
    datos (owner) — y el fichero de Ids ya no existe.
- Con los datos ya cargados, un segundo `load` no escribe nada en la org y dice que ya están
  cargados (los recuentos no cambian).
- El fichero de Ids no aparece en `git status` (está ignorado).
- (Ampliación) Las 12 list views `All` despliegan en `biblioteca` sin errores y los gates
  pasan.
- (Ampliación) Verificación del owner en el navegador (`On review`): en la pestaña de cada
  uno de los 12 objetos, la vista «Todos los registros» aparece en el selector y muestra
  todos los registros de ejemplo de ese objeto, con las columnas de la spec (el orden de
  las filas no se comprueba). Solo
  la confirmación del owner cierra la tarea (owner).
- (Ampliación 2) Sin `On review` ni pruebas en el navegador (owner): gates en verde, deploy
  a `biblioteca` sin errores, retrieve de compact layouts, search layouts, layout de
  Edición y list views igual a la spec, y consultas de solo lectura sobre los datos de
  ejemplo cargados que devuelven exactamente:
  - `Copy__c` (3): dos con «Casa de ejemplo › Salón › Estantería del salón › Balda 1» (las
    de las ediciones «El Hobbit» y «La Comunidad del Anillo») y una con «Casa de ejemplo ›
    Salón › Estantería del salón › Balda 2» (la de «Ficciones / El Aleph»);
  - `Shelf__c` «Balda 1» y «Balda 2»: «Casa de ejemplo › Salón › Estantería del salón»;
  - `Bookcase__c` «Estantería del salón»: «Casa de ejemplo › Salón»;
  - `Room__c` «Salón»: «Casa de ejemplo».
    Lo que solo se ve en pantalla (cabecera, desplegable del lookup, columnas) queda sin
    verificar a la vista; aceptado por el owner.

## Open questions

Ninguna.
