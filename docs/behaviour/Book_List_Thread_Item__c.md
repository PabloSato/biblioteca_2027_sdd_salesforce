# Book_List_Thread_Item__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Thread_Item__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Claves calculadas por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro del hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres del hilo, `|` y el Id de 18 caracteres del libro de la lista, y `Order_Key__c` (Clave de orden) con el Id del hilo, `|` y el orden como número entero (por ejemplo `…|2`); vacía si no hay orden. Si falta una parte o el orden no es válido, la clave queda vacía. Se recalculan siempre: cualquier valor escrito a mano o cargado por API se sobrescribe. Los dos campos son únicos en la base de datos solo como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→ `BookListThreadItemHandler`, `BookListNumbering`)
- **Desde:** 007-feat-book-list

## El libro tiene que ser de la misma lista que el hilo

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear un libro del hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** si el libro de la lista (`Item__c`) es de otra lista que el hilo (`Thread__c`), impide guardar con «El libro tiene que ser de la misma lista que el hilo.» en el campo Libro de la lista; en ese caso no se comprueba si está repetido.
- **Código:** `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→ `BookListThreadItemHandler`)
- **Desde:** 007-feat-book-list

## Un libro solo una vez en cada hilo

- **Tipo:** unicidad
- **Se dispara:** al crear un libro del hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si el hilo ya tiene ese libro de la lista, con «Este libro ya está en este hilo.» en el campo Libro de la lista. El mismo libro de la lista puede estar en varios hilos. Si una misma carga lo trae dos veces en el mismo hilo, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→ `BookListThreadItemHandler`)
- **Desde:** 007-feat-book-list

## Orden opcional: entero mayor que 0 y único dentro del hilo

- **Tipo:** trigger (before insert/update) y unicidad
- **Se dispara:** al crear un libro del hilo o al cambiarle el orden, desde la interfaz o por API/cargas de datos.
- **Hace:** si el orden es 0, negativo o tiene decimales, impide guardar con «El orden debe ser un número entero mayor que 0.» en el campo Orden; no se redondea (un 3,5 por API se rechaza). Si otro libro del mismo hilo ya tiene ese orden, impide guardar con «Ya hay un libro con ese orden en este hilo.» en el campo Orden; un orden no válido no se comprueba como repetido. En hilos distintos el orden puede repetirse. Si una misma carga trae dos órdenes iguales en el mismo hilo, se guarda el primero y se rechaza el siguiente. No hay renumeración automática. El orden es opcional: los vacíos no cuentan, puede haber muchos libros sin orden en el mismo hilo.
- **Código:** `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→ `BookListNumbering`)
- **Desde:** 007-feat-book-list

## Título del libro

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta el libro del hilo; no hace falta guardarlo.
- **Hace:** `Book_Title__c` (Título) muestra el título (`Name`) del libro de su libro de la lista. Si cambia el título del libro o el libro del libro de la lista, se ve ya cambiado sin editar el registro. No es editable ni se puede cargar por API.
- **Código:** `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Book_Title__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Se borra con su hilo o con su libro de la lista (resumen)

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar su hilo, su libro de la lista o su lista.
- **Hace:** el libro del hilo se borra con cualquiera de ellos. Detalle en [Book_List_Thread__c — Al borrar el hilo se borran sus libros del hilo](Book_List_Thread__c.md#al-borrar-el-hilo-se-borran-sus-libros-del-hilo) y [Book_List_Item__c — Al borrarlo se borran sus libros del hilo](Book_List_Item__c.md#al-borrarlo-se-borran-sus-libros-del-hilo).
- **Código:** `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Thread__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Item__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un libro del hilo desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un libro del hilo desde la papelera.
- **Hace:** las reglas de libro y orden se comprueban al crear y al editar, no al restaurar. Si al restaurar un libro del hilo otro libro de su hilo ya tiene el mismo libro de la lista o el mismo orden dentro de su hilo, la marca de único de `Unique_Key__c` u `Order_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio.
- **Código:** `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list
