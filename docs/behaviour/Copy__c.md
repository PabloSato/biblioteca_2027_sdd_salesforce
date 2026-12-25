# Copy__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Copy__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Su edición no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Edition__c`)
- **Se dispara:** al intentar borrar la edición a la que apunta el campo `Edition__c` de una copia.
- **Hace:** mientras al menos una copia tenga esa edición, la edición no se puede borrar. Detalle en [Edition__c — No se puede borrar si tiene copias](Edition__c.md#no-se-puede-borrar-si-tiene-copias).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 006-feat-copy

## Su balda no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Shelf__c`)
- **Se dispara:** al intentar borrar la balda a la que apunta el campo `Shelf__c` de una copia.
- **Hace:** mientras al menos una copia tenga esa balda, la balda no se puede borrar. Detalle en [Shelf__c — No se puede borrar si tiene copias](Shelf__c.md#no-se-puede-borrar-si-tiene-copias).
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 006-feat-copy

## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la copia; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra dónde está la copia: casa › habitación › estantería › balda (por ejemplo «Casa de ejemplo › Salón › Estantería del salón › Balda 1»). Si cambia el nombre de alguno de ellos, o la copia pasa a otra balda, la copia lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Recalcula «Lo tengo» de sus libros (resumen)

- **Tipo:** trigger (after insert, after update, after delete)
- **Se dispara:** al crear o borrar una copia, o al cambiarle la edición (`Edition__c`). Cambiar solo la balda no recalcula nada.
- **Hace:** el sistema recalcula «Lo tengo» (`Is_Owned__c`) de los libros vinculados a la edición de la copia (a la antigua y a la nueva si cambia de edición), también si la edición se borra sola en la misma operación. Si el recálculo falla, la operación de la copia falla con el mensaje de la plataforma. Detalle en [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo).
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`, `BookOwnership`)
- **Desde:** 014-feat-book-owned-flag

## Al borrar o mover la última copia se borra su edición

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una copia o al cambiarle la edición (`Edition__c`), desde la interfaz o por API/cargas de datos.
- **Hace:** si la edición de la que sale la copia se queda sin copias, el sistema borra esa edición, y con ella sus Libro-Edición; los libros no se borran, y su «Lo tengo» se recalcula (ver [Recalcula «Lo tengo» de sus libros (resumen)](#recalcula-lo-tengo-de-sus-libros-resumen)). Cada libro cuyo vínculo marcado «Por defecto» era el de esa edición pasa la marca al más antiguo de los que le quedan (ver [Edition__c — Al borrarla, sus libros conservan una edición por defecto (resumen)](Edition__c.md#al-borrarla-sus-libros-conservan-una-edición-por-defecto-resumen)). Si con eso la colección de la edición se queda sin ediciones, también se borra la colección (ver [Collection__c — Se borra sola al quedarse vacía](Collection__c.md#se-borra-sola-al-quedarse-vacía)). Si se borran o se mueven a la vez varias copias de la misma edición, la edición se borra una sola vez. Cambiar solo la balda no borra nada. Si la edición o su colección no se pueden borrar, el borrado o el cambio de la copia falla con el mensaje de la plataforma. Limitación conocida: para restaurar desde la papelera una copia cuya edición se borró sola, hay que restaurar primero la edición (con sus Libro-Edición) y después la copia; mientras tanto la edición está sin copias.
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`)
- **Desde:** 011-feat-book-edition-service; cambia en 013-feat-empty-catalog-cleanup; cambia en 014-feat-book-owned-flag; cambia en 015-feat-book-default-edition
