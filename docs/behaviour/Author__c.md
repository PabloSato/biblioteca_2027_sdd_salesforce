# Author__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Author__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 003-feat-book-author

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un autor o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro autor ya tiene el mismo nombre, con «Ya existe un autor con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otros autores: un libro, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 003-feat-book-author

## No se puede borrar si participa en algún libro

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún Libro-Autor (`Book_Author__c`) tiene este autor en su campo `Author__c`, impide el borrado con «No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.». Un autor que no está en ningún libro se borra con normalidad.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_Author__c/fields/Author__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## Código y el autor VV.AA.

- **Tipo:** unicidad (campo External ID único) y uso por otras reglas
- **Se dispara:** al crear o editar un autor; y cada vez que una regla necesita a VV.AA.
- **Hace:** `Code__c` («Código») es opcional y único sin distinguir mayúsculas; no está en el formato de página. El autor VV.AA. tiene `Code__c` = `VVAA` (datos semilla) y las reglas lo encuentran por ese código, nunca por un Id fijo: VV.AA. al crear un libro con «Saltar control de autor» o con el alta de libros sin autores, y VV.AA. al borrar el último autor de un libro. Si ningún autor tiene `VVAA`, esas operaciones se impiden (ver [Book__c — VV.AA. como autor al crear con «Saltar control de autor»](Book__c.md#vvaa-como-autor-al-crear-con-saltar-control-de-autor) y [Book_Author__c — Borrar el último autor de un libro](Book_Author__c.md#borrar-el-último-autor-de-un-libro)). Mientras VV.AA. esté en algún libro, no se puede borrar (ver [No se puede borrar si participa en algún libro](#no-se-puede-borrar-si-participa-en-algún-libro)).
- **Código:** `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`; `force-app/main/default/classes/BookAuthorHandler.cls`; `data/seed/Author__c.json`
- **Desde:** 011-feat-book-edition-service
