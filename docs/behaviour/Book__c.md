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
- **Hace:** borra todos los registros de `Book_Author__c` cuyo campo `Book__c` apunta a este libro. Los autores (`Author__c`) no cambian. Si el libro tiene algún Libro-Edición o está en alguna lista, no se puede borrar y sus Libro-Autor tampoco se borran (ver [No se puede borrar si tiene ediciones](#no-se-puede-borrar-si-tiene-ediciones) y [No se puede borrar si está en alguna lista](#no-se-puede-borrar-si-está-en-alguna-lista)).
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author; ampliado en 005-feat-book-edition y 007-feat-book-list

## Saga, número en la saga y universo: reglas al guardar

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar el libro si tiene saga (`Saga__c`) y no tiene número (`Saga_Number__c`), con «Si el libro pertenece a una saga, indica su número en la saga.» en el campo Nº en la saga; si no tiene saga y sí número, con «El número en la saga solo se puede indicar si el libro pertenece a una saga.» en Nº en la saga; si tiene saga y universo propio (`Universe__c`), aunque la saga no tenga universo, con «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.» en el campo Universo propio; y si tiene saga y el número es negativo, con «El número en la saga no puede ser negativo.» en Nº en la saga. El 0 y los decimales se admiten; con más de 2 decimales el sistema redondea el número a 2 decimales al guardar, también por API (la mitad hacia arriba: 2,555 → 2,56). Si el libro incumple reglas en campos distintos, se muestran todos esos errores a la vez; en un mismo campo sale solo uno, porque Salesforce solo conserva un error por campo: sin saga solo se avisa de que el número sobra, y un número negativo no se comprueba como repetido.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe

## Número único dentro de la saga

- **Tipo:** unicidad
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro libro de la misma saga ya tiene el mismo Nº en la saga, con «Ya existe un libro con ese número en esta saga.» en el campo Nº en la saga. En sagas distintas el mismo número sí se permite. Si una misma carga trae dos libros de la misma saga con el mismo número, se guarda el primero y se rechaza el siguiente. Para comprobarlo, en cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la saga (18 caracteres), `|` y el número con punto decimal y 2 decimales (por ejemplo, `…|2.50`), o lo deja vacío si el libro no tiene saga; cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Universo efectivo

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta el libro; no hace falta guardarlo.
- **Hace:** `Effective_Universe__c` (campo «Universo») muestra el nombre del universo del libro, enlazado a su registro (se abre en la misma pestaña): si el libro tiene saga, el universo de la saga (vacío si la saga no tiene universo); si no tiene saga, su universo propio (`Universe__c`, campo «Universo propio»); si no hay ninguno, vacío. Si cambia el universo de la saga o el nombre del universo, el libro lo muestra ya cambiado sin editarlo.
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Su saga y su universo no se pueden borrar (resumen)

- **Tipo:** restricción de borrado (en `Saga__c` y en `Universe__c`)
- **Se dispara:** al intentar borrar la saga a la que apunta el campo `Saga__c` del libro o el universo al que apunta su campo `Universe__c`.
- **Hace:** mientras al menos un libro tenga esa saga, la saga no se puede borrar; mientras al menos un libro tenga ese universo como universo propio, el universo no se puede borrar. Detalle en [Saga__c — No se puede borrar si tiene libros](Saga__c.md#no-se-puede-borrar-si-tiene-libros) y [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 004-feat-book-saga-universe

## No se puede borrar si tiene ediciones

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos un registro de `Book_Edition__c` tiene en `Book__c` este libro, impide borrarlo con «No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.», como error del registro (no de un campo). Sus Libro-Autor tampoco se borran. Un libro sin ediciones se borra con normalidad. La restricción de borrado del campo `Book_Edition__c.Book__c` es solo una red de seguridad. Si además está en alguna lista, solo se muestra este mensaje; al quitar las ediciones y reintentar, sale el de listas.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_Edition__c/fields/Book__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; ampliado en 007-feat-book-list

## No se puede borrar si está en alguna lista

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos un libro de la lista (`Book_List_Item__c`) tiene en `Book__c` este libro, en cualquier estado (también Descartado), impide borrarlo con «No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.», como error del registro (no de un campo), una sola vez aunque esté en varias listas. Sus Libro-Autor tampoco se borran. Si el libro también tiene ediciones, sale solo el mensaje de ediciones. La restricción de borrado del campo `Book_List_Item__c.Book__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`, `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Book__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un libro desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un libro desde la papelera.
- **Hace:** las reglas de saga, número y universo y la unicidad del número se comprueban al crear y al editar un libro, no al restaurarlo. Si al restaurar un libro otro libro de la misma saga ya tiene su número, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Si el único libro de una saga está en la papelera, la saga puede borrarse (no cuenta como «con libros»); qué ocurre al restaurar después ese libro no se ha comprobado y podría quedar un libro con número y sin saga.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (sin evento after undelete); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe
