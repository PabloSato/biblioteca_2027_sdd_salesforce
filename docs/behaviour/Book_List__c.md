# Book_List__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una lista, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookListTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 007-feat-book-list

## Nombre único en toda la app

- **Tipo:** unicidad
- **Se dispara:** al crear una lista o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra lista ya tiene el mismo nombre, con «Ya existe una lista con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas, acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni espacios de los extremos; los espacios interiores sí cuentan. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente. Solo se compara con otras listas: una lista puede llamarse igual que una colección, una saga o un universo. La lista no lleva campo de clave.
- **Código:** `force-app/main/default/triggers/BookListTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 007-feat-book-list

## Al borrar la lista se borra todo lo que contiene

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar una lista, desde la interfaz o por API/cargas de datos.
- **Hace:** borra sus fases (`Book_List_Phase__c`), carriles (`Book_List_Lane__c`), libros de la lista (`Book_List_Item__c`), hilos (`Book_List_Thread__c`), libros del hilo (`Book_List_Thread_Item__c`) y diálogos (`Book_List_Item_Link__c`). Nada de lo que está dentro de la lista impide el borrado: los bloqueos de borrado de fases, carriles y libros de la lista solo actúan al borrarlos directamente, porque Salesforce no ejecuta los triggers de borrado de los registros que se borran en cascada. Los libros (`Book__c`) no cambian.
- **Código:** `force-app/main/default/objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Lane__c/fields/Book_List__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Thread__c/fields/Book_List__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar una lista desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una lista desde la papelera.
- **Hace:** el nombre único se comprueba al crear y al editar una lista, no al restaurarla. Una lista restaurada cuyo nombre ya usa otra lista se restaura sin comprobarlo (la lista no lleva clave).
- **Código:** `force-app/main/default/triggers/BookListTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list
