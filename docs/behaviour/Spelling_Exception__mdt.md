# Spelling_Exception__mdt — comportamientos

Lo que pasa al guardar o borrar un registro de `Spelling_Exception__mdt` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Reglas de escritura de nombres y títulos

- **Tipo:** reglas de texto usadas por los triggers de otros objetos.
- **Se dispara:** al crear o editar un registro de cualquiera de los 14 objetos con nombre (lista al final de esta sección), desde la interfaz o por API/cargas de datos.
- **Hace:** limpia el texto, lo guarda en formato título y calcula su versión normalizada. Las reglas son estas:
  - **Espacios:** se quitan los de los extremos y todo tramo interior de espacios, tabuladores o saltos de línea queda en uno solo. Un nombre solo de espacios es vacío y se rechaza con el mensaje de obligatorio de cada objeto («El nombre es obligatorio.»; en libros, «El título es obligatorio.»). El subtítulo y el alias vacíos se guardan vacíos.
  - **Formato título:** cada palabra empieza en mayúscula y sigue en minúscula, salvo estas, que van en minúscula: el, la, los, las, lo, un, una, unos, unas, al, del, a, ante, bajo, con, contra, de, desde, en, entre, hacia, hasta, para, por, según, sin, sobre, tras, y, e, o, u, ni, que. Esas van en mayúscula si son la primera palabra, si la anterior termina en «.» o «:», o si empiezan por «¿» o «¡» («Dune: El Mesías»; «¿Quién Es el Asesino?»); el paréntesis no fuerza mayúscula («Dune (el Mesías)»). Las tildes no se añaden.
    - Los números romanos del I al XXXIX van en mayúsculas («Lo que VI», aceptado).
    - Con guion, cada parte sigue las reglas de palabra y ninguna cuenta como primera («Spider-Man», «Cara-a-Cara», «Luis-XIV»).
    - Los signos pegados al principio y al final de una palabra se apartan y se devuelven («(el Regreso)», «"Dune"»).
    - Dentro de una palabra, la letra tras un punto o un apóstrofo va en mayúscula («J.R.R. Tolkien», «O'Brien»).
    - Una palabra que empieza por número sigue en minúscula («3er Asalto»).
    - Las mayúsculas interiores se pierden salvo excepción («Mcdonald»).
  - **Excepciones de escritura:** los registros de `Spelling_Exception__mdt` (campo `Spelling__c`, «Escritura»; los iniciales son FBI, CIA, TIA, MIT y VV.AA.) mandan sobre todas las reglas anteriores, también sobre la mayúscula de la primera palabra. Se comparan sin distinguir mayúsculas pero sí tildes («tía» no es «TIA»), primero con los signos pegados y luego sin ellos («vv.aa.» → «VV.AA.»; «fbi,» → «FBI,»). Pueden tener varias palabras («EE. UU.»); si varias casan en el mismo sitio, gana la más larga. En el normalizado no cambian nada.
  - **Normalizado:** todo en minúsculas y sin tildes ni diéresis según esta tabla: á à â ä ã å → a; é è ê ë → e; í ì î ï → i; ó ò ô ö õ → o; ú ù û ü → u; ý ÿ → y; ç → c. La `ñ` y cualquier otra letra solo pasan a minúsculas. Los signos se conservan.
    - Si empieza por un artículo español (el, la, los, las, lo, un, una, unos, unas) como palabra entera, seguida de espacio y sin signos pegados, pasa al final tras coma y espacio: «La Isla del Tesoro» → «isla del tesoro, la».
    - El artículo se detecta antes de quitar tildes: «Él» no es artículo.
    - Los artículos de otros idiomas no se mueven («the hobbit»).
    - «La-La Land» → «la-la land»; «¿La isla?» → «¿la isla?»; un nombre que es solo un artículo no mueve nada («El» → «el»).
  - **Campos calculados por el sistema:** `Normalized_Name__c` («Nombre normalizado»; en `Book__c`, «Título normalizado») y `Normalized_Alias__c` («Alias normalizado») los calcula siempre el sistema: lo escrito a mano o cargado por API se sobrescribe. Se recalculan en cada insert y update, aunque el nombre no cambie, para que volver a guardar un registro le aplique las excepciones nuevas. Están fuera de los formatos de página y en `LibraryManager` se leen pero no se editan.
  - **Objetos y campos afectados:**
    - Formato título y normalizado: `Name` de `Book__c` (Título), `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `Edition__c`, `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List__c`, `Book_List_Phase__c`, `Book_List_Lane__c` y `Book_List_Thread__c`; y `Author__c.Alias__c` (→ `Normalized_Alias__c`).
    - Solo formato título: `Book__c.Subtitle__c`.
  - **Ejemplo:** «lA iSla DeL tEsOrO» se guarda como «La Isla del Tesoro» y su normalizado es «isla del tesoro, la».
- **Código:** `force-app/main/default/classes/TextNormalizer.cls`; `force-app/main/default/objects/Spelling_Exception__mdt/`; `force-app/main/default/customMetadata/`
- **Desde:** 012-feat-name-normalization

## Cambiar una excepción no recalcula lo guardado

- **Tipo:** limitación conocida
- **Se dispara:** al añadir, cambiar o borrar un registro de `Spelling_Exception__mdt`.
- **Hace:** los registros ya guardados no cambian; toman la excepción nueva la próxima vez que se guardan, aunque no se toque el nombre. En el normalizado las excepciones no cambian nada.
- **Código:** `force-app/main/default/classes/TextNormalizer.cls`
- **Desde:** 012-feat-name-normalization
