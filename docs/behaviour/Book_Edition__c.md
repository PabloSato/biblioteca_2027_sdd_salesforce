# Book_Edition__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_Edition__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Un libro solo una vez en cada edición

- **Tipo:** unicidad
- **Se dispara:** al crear un Libro-Edición o al cambiarle el libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro Libro-Edición de la misma edición ya tiene ese libro, con «Este libro ya está en esta edición.» en el campo Libro. El mismo libro en ediciones distintas sí se permite. Si una misma carga trae dos veces el mismo par edición–libro, se guarda el primero y se rechaza el siguiente. Para comprobarlo, en cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la edición, `|` y el Id del libro (18 caracteres cada uno); cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`); `force-app/main/default/objects/Book_Edition__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 005-feat-book-edition

## Una edición siempre tiene al menos un libro

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al borrar un Libro-Edición, desde la interfaz o por API/cargas de datos.
- **Hace:** si con el borrado su edición se quedaría sin ningún Libro-Edición, lo impide con «Una edición siempre tiene al menos un libro: no se puede quitar el último.», como error del registro (no de un campo). Si en una misma operación se borran varios Libro-Edición de la misma edición y entre todos la dejarían sin libros, se rechazan todos los de esa edición, cada uno con ese mensaje; los de otras ediciones de la misma operación se borran con normalidad. Borrar uno de una edición que conserva otros se permite. Cambiar el libro de un Libro-Edición sigue permitido. No afecta al borrado en cascada con su edición, a mano o cuando se borra sola al quedarse sin copias (ver [Se borra al borrar su edición (resumen)](#se-borra-al-borrar-su-edición-resumen)). Excepción aceptada: una edición creada con `Skip_Copy_Guard__c` («Saltar control de copia») se guarda antes que sus Libro-Edición, así que al crearla no se exige que tenga libros; quien carga así crea después sus Libro-Edición, y si no lo hace la edición queda sin libros hasta que se le añadan.
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`)
- **Desde:** 018-feat-home-latest-additions

## Recalcula «Lo tengo» de su libro (resumen)

- **Tipo:** trigger (after insert, after update, after delete)
- **Se dispara:** al crear o borrar un Libro-Edición, o al cambiarle el libro (`Book__c`), desde la interfaz o por API/cargas de datos.
- **Hace:** el sistema recalcula «Lo tengo» (`Is_Owned__c`) del libro (del antiguo y del nuevo si cambia el libro). Si el recálculo falla, la operación del Libro-Edición falla con el mensaje de la plataforma. Los Libro-Edición que se borran en cascada con su edición no lanzan este trigger; cuando la edición se borra sola al quedarse sin copias, el recálculo lo hace la copia (ver [Copy__c — Recalcula «Lo tengo» de sus libros (resumen)](Copy__c.md#recalcula-lo-tengo-de-sus-libros-resumen)). Detalle en [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookOwnership`)
- **Desde:** 014-feat-book-owned-flag

## Edición por defecto de su libro

- **Tipo:** trigger (after insert, after update, after delete; también after delete en `Edition__c`)
- **Se dispara:** al crear, editar (aunque solo cambie otro campo) o borrar un Libro-Edición, desde la interfaz o por API/cargas de datos, y al borrarse su edición (a mano o sola al quedarse sin copias).
- **Hace:** `Is_Default__c` («Por defecto») marca el vínculo cuya edición representa al libro cuando hay que enseñar una sola portada. Todo libro con ediciones tiene exactamente un vínculo marcado, y un libro sin ediciones ninguno; la marca va en el vínculo, así que una antología puede ser la marcada de un libro y no de otro. El primer vínculo de un libro queda marcado solo; si se crean a la vez varios de un libro que no tenía ninguno, queda marcado el más antiguo. Añadir vínculos sin marcar (como hace el alta con `BookService`) no cambia la marca. Marcar otro a mano, o crearlo ya marcado, desmarca solo el anterior. Desmarcar el marcado pasa la marca al más antiguo de los demás; si es el único, se vuelve a marcar. Borrar el marcado, también en cascada con su edición, pasa la marca al más antiguo de los que quedan. Si en una misma operación se marcan a mano varios del mismo libro, gana el más antiguo de ellos y los demás quedan desmarcados, sin error. Al cambiar el libro de un vínculo: el libro de destino conserva su marcado y el que llega queda desmarcado, salvo que en el mismo guardado se marque a mano; si el destino no tenía vínculos, el que llega queda marcado; el libro de origen pasa la marca al más antiguo que le queda. «El más antiguo» es el vínculo con la fecha de creación (`CreatedDate`) más antigua del propio vínculo, no de su edición; a igual fecha, el de Id menor. Cada vez, el libro afectado (y el de origen si cambia de libro) queda cumpliendo la regla aunque antes no la cumpliera. Solo se guardan los vínculos cuyo valor cambia. Si el mantenimiento falla, la operación entera falla con el mensaje de la plataforma. Lo editan los usuarios con `LibraryManager`; no está en ningún layout, lista relacionada, página Lightning ni list view. Limitación conocida: restaurar desde la papelera vínculos o ediciones no corrige la marca, y un libro puede quedar con dos marcados o con ninguno; se corrige al crear, editar o borrar cualquier vínculo de ese libro, o relanzando `scripts/apex/book-default-edition-initial-marking.apex`, con el que se marcaron una vez los datos que ya existían y que se puede relanzar sin efectos secundarios.
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookDefaultEdition`); `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`); `force-app/main/default/objects/Book_Edition__c/fields/Is_Default__c.field-meta.xml`
- **Desde:** 015-feat-book-default-edition

## La edición no se puede cambiar

- **Tipo:** restricción de edición (master-detail no reasignable)
- **Se dispara:** al editar un Libro-Edición, desde la interfaz o por API/cargas de datos.
- **Hace:** el campo `Edition__c` no se puede cambiar después de crear el registro; para corregirlo hay que borrar el Libro-Edición y crearlo en la edición correcta. El libro sí se puede cambiar (vuelve a comprobar que no esté ya en la edición).
- **Código:** `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`
- **Desde:** 005-feat-book-edition

## Se borra al borrar su edición (resumen)

- **Tipo:** borrado en cascada (en `Edition__c`)
- **Se dispara:** al borrar la edición a la que apunta el campo `Edition__c`.
- **Hace:** todos los Libro-Edición de esa edición se borran con ella; los libros no se borran. Detalle en [Edition__c — Al borrar la edición se borran sus Libro-Edición](Edition__c.md#al-borrar-la-edición-se-borran-sus-libro-edición). La edición también se borra sola, con sus Libro-Edición, al quedarse sin copias (ver [Copy__c — Al borrar o mover la última copia se borra su edición](Copy__c.md#al-borrar-o-mover-la-última-copia-se-borra-su-edición)). Cuando la edición se borra sola, «Lo tengo» de sus libros se recalcula (ver [Copy__c — Recalcula «Lo tengo» de sus libros (resumen)](Copy__c.md#recalcula-lo-tengo-de-sus-libros-resumen)). Cada libro que pierde así su vínculo marcado pasa la marca al más antiguo de los que le quedan (ver [Edición por defecto de su libro](#edición-por-defecto-de-su-libro)).
- **Código:** `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; ampliado en 011-feat-book-edition-service; cambia en 014-feat-book-owned-flag; cambia en 015-feat-book-default-edition

## Su libro no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Book__c`)
- **Se dispara:** al intentar borrar el libro al que apunta el campo `Book__c`.
- **Hace:** mientras al menos un Libro-Edición tenga ese libro, el libro no se puede borrar. Detalle en [Book__c — No se puede borrar si tiene ediciones](Book__c.md#no-se-puede-borrar-si-tiene-ediciones).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 005-feat-book-edition

## Limitación conocida: restaurar un Libro-Edición desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un Libro-Edición desde la papelera.
- **Hace:** la regla «un libro solo una vez en cada edición» se comprueba al crear y al editar, no al restaurar. Si al restaurar un Libro-Edición su edición ya tiene ese libro, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Restaurar tampoco corrige «Por defecto» (ver [Edición por defecto de su libro](#edición-por-defecto-de-su-libro)).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (sin evento after undelete); `force-app/main/default/objects/Book_Edition__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; cambia en 015-feat-book-default-edition
