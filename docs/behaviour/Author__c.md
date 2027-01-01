# Author__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Author__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `AuthorHandler`, `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 003-feat-book-author; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un autor o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro autor ya tiene el mismo `Normalized_Name__c`, con «Ya existe un autor con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otros autores: un libro, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 003-feat-book-author; cambia en 012-feat-name-normalization

## Alias en formato título y alias normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Alias__c` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos) y calcula `Normalized_Alias__c` («Alias normalizado») con las mismas reglas que el nombre normalizado, en cada guardado y sobrescribiendo lo escrito a mano. Un alias vacío o solo con espacios se guarda vacío, y su normalizado también. El alias admite hasta 254 caracteres (la plataforma rechaza uno más largo) y no es único.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `AuthorHandler`, `TextNormalizer`)
- **Desde:** 012-feat-name-normalization

## Sus libros no pueden repetir título (resumen)

- **Tipo:** trigger (en `Book_Author__c` y `Book__c`)
- **Se dispara:** al vincular el autor a un libro, al cambiar el autor de un Libro-Autor y al cambiar el título, el subtítulo o la casilla «Cómic» de uno de sus libros.
- **Hace:** un autor, salvo VV.AA., no puede estar en dos libros, ni en dos cómics, con el mismo título y subtítulo; se comprueba al vincularlo a un libro, al cambiar el autor de un Libro-Autor y al cambiar el título, el subtítulo o la casilla «Cómic» de uno de sus libros (ver [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título) y [Book__c — Un autor no puede tener dos libros con el mismo título](Book__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 012-feat-name-normalization; cambia en 028-feat-refine-duplicate-titles

## No se puede borrar si participa en algún libro

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún Libro-Autor (`Book_Author__c`) tiene este autor en su campo `Author__c`, impide el borrado con «No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.». Un autor que no está en ningún libro se borra con normalidad.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_Author__c/fields/Author__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## Código y el autor VV.AA.

- **Tipo:** unicidad (campo External ID único) y uso por otras reglas
- **Se dispara:** al crear o editar un autor; y cada vez que una regla necesita a VV.AA.
- **Hace:** `Code__c` («Código») es opcional y único sin distinguir mayúsculas; no está en el formato de página. El autor VV.AA. tiene `Code__c` = `VVAA` (datos semilla) y las reglas lo encuentran por ese código, nunca por un Id fijo: VV.AA. al crear un libro con «Saltar control de autor» o con el alta de libros sin autores, y VV.AA. al borrar el último autor de un libro. Si ningún autor tiene `VVAA`, esas operaciones se impiden (ver [Book__c — VV.AA. como autor al crear con «Saltar control de autor»](Book__c.md#vvaa-como-autor-al-crear-con-saltar-control-de-autor) y [Book_Author__c — Borrar el último autor de un libro](Book_Author__c.md#borrar-el-último-autor-de-un-libro)). Mientras VV.AA. esté en algún libro, no se puede borrar (ver [No se puede borrar si participa en algún libro](#no-se-puede-borrar-si-participa-en-algún-libro)). Los vínculos de VV.AA. no cuentan para la regla de libros duplicados (ver [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`; `force-app/main/default/classes/BookAuthorHandler.cls`; `data/seed/Author__c.json`
- **Desde:** 011-feat-book-edition-service; cambia en 012-feat-name-normalization

## Limitación conocida: restaurar un autor desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un autor desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo. Tampoco recalcula `Alias__c` ni `Normalized_Alias__c`.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
