# Book__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Título obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` (Título) antes de guardar. Si el título queda vacío, impide guardar con «El título es obligatorio.» en el campo Título. No comprueba que el título sea único: dos libros pueden llamarse igual.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 003-feat-book-author

## Estado de lectura obligatorio, «Pendiente» por defecto

- **Tipo:** campo obligatorio con valor por defecto
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea un libro sin `Reading_Status__c`, se guarda con «Pendiente» (`Pending`), también por API. Si se intenta guardar con el campo vacío, la plataforma lo impide.
- **Código:** `force-app/main/default/objects/Book__c/fields/Reading_Status__c.field-meta.xml`; `force-app/main/default/globalValueSets/ReadingStatus.globalValueSet-meta.xml`
- **Desde:** 003-feat-book-author

## Al borrar el libro se borran sus Libro-Autor

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** borra todos los registros de `Book_Author__c` cuyo campo `Book__c` apunta a este libro. Los autores (`Author__c`) no cambian.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author
