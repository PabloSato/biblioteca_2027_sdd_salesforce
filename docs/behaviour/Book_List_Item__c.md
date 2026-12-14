# Book_List_Item__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Item__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Claves calculadas por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro de la lista, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la lista, `|` y el Id de 18 caracteres del libro, y `Position_Key__c` (Clave de posición) con el Id de la lista, `|` y la posición como número entero (por ejemplo `…|30`). Si falta una parte o la posición no es válida, la clave queda vacía. Se recalculan siempre: cualquier valor escrito a mano o cargado por API se sobrescribe. Los dos campos son únicos en la base de datos solo como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`, `BookListNumbering`)
- **Desde:** 007-feat-book-list

## Un libro solo una vez en cada lista

- **Tipo:** unicidad
- **Se dispara:** al crear un libro de la lista o al cambiarle el libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro libro de la misma lista ya tiene ese libro (`Book__c`), con «Este libro ya está en esta lista.» en el campo Libro. El mismo libro sí puede estar en listas distintas. Si una misma carga trae el mismo libro dos veces en la misma lista, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`)
- **Desde:** 007-feat-book-list

## Posición: número entero mayor que 0 y única dentro de su lista

- **Tipo:** trigger (before insert/update) y unicidad
- **Se dispara:** al crear un libro de la lista o al cambiarle la posición, desde la interfaz o por API/cargas de datos.
- **Hace:** si la posición es 0, negativa o tiene decimales, impide guardar con «La posición debe ser un número entero mayor que 0.» en el campo Posición; no se redondea (un 3,5 por API se rechaza). Si otro libro de la misma lista ya tiene esa posición, impide guardar con «Ya hay un libro en esa posición en esta lista.» en el campo Posición; una posición no válida no se comprueba como repetida. En listas distintas la posición puede repetirse. Si una misma carga trae dos posiciones iguales en la misma lista, se guarda la primera y se rechaza la siguiente. No hay renumeración automática. Es el orden global del libro en la lista; la fase agrupa, pero no ordena.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListNumbering`)
- **Desde:** 007-feat-book-list

## La fase y el carril tienen que ser de la misma lista

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro de la lista, desde la interfaz o por API/cargas de datos.
- **Hace:** si la fase (`Phase__c`) es de otra lista, impide guardar con «La fase tiene que ser de esta lista.» en el campo Fase; si el carril (`Lane__c`) es de otra lista, con «El carril tiene que ser de esta lista.» en el campo Carril. Si fallan los dos, se muestran los dos errores a la vez. Fase y carril son opcionales.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`)
- **Desde:** 007-feat-book-list

## Estado de inclusión obligatorio, «Incluido» por defecto

- **Tipo:** campo obligatorio con valor por defecto (lista de selección restringida)
- **Se dispara:** al crear o editar un libro de la lista, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea sin `Inclusion_Status__c`, se guarda con «Incluido» (`Included`). Solo se admiten `Included`, `Candidate`, `Extra` y `Discarded`, también por API. Los descartados no se borran: se les cambia el estado.
- **Código:** `force-app/main/default/objects/Book_List_Item__c/fields/Inclusion_Status__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## No se puede borrar si dialoga con otros

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al borrar directamente un libro de la lista, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún diálogo (`Book_List_Item_Link__c`) tiene este libro de la lista en `Item_A__c` o en `Item_B__c`, impide el borrado con «No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus diálogos.», como error del registro (una sola vez aunque esté en varios diálogos). Sin diálogos se borra con normalidad. No actúa cuando se borra en cascada con su lista.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`, `LocationHandler`); `force-app/main/default/objects/Book_List_Item_Link__c/fields/Item_A__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Item_Link__c/fields/Item_B__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Al borrarlo se borran sus libros del hilo

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar un libro de la lista.
- **Hace:** borra los registros de `Book_List_Thread_Item__c` cuyo campo `Item__c` apunta a él. Los hilos no cambian.
- **Código:** `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Item__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Su fase y su carril no se pueden borrar (resumen)

- **Tipo:** restricción de borrado (en `Book_List_Phase__c` y en `Book_List_Lane__c`)
- **Se dispara:** al intentar borrar directamente la fase o el carril del libro de la lista.
- **Hace:** mientras al menos un libro de la lista tenga esa fase o ese carril, no se puede borrar directamente. Detalle en [Book_List_Phase__c — No se puede borrar si tiene libros](Book_List_Phase__c.md#no-se-puede-borrar-si-tiene-libros) y [Book_List_Lane__c — No se puede borrar si tiene libros](Book_List_Lane__c.md#no-se-puede-borrar-si-tiene-libros).
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger`, `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list

## Su libro no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Book__c`)
- **Se dispara:** al intentar borrar el libro al que apunta `Book__c`.
- **Hace:** mientras el libro esté en alguna lista, en cualquier estado, no se puede borrar. Detalle en [Book__c — No se puede borrar si está en alguna lista](Book__c.md#no-se-puede-borrar-si-está-en-alguna-lista).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 007-feat-book-list

## Se borra con su lista (resumen)

- **Tipo:** borrado en cascada (en `Book_List__c`)
- **Se dispara:** al borrar la lista del libro de la lista.
- **Hace:** el libro de la lista se borra con la lista, aunque tenga diálogos. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
- **Código:** `force-app/main/default/objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un libro de la lista desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un libro de la lista desde la papelera.
- **Hace:** las reglas de libro y posición se comprueban al crear y al editar, no al restaurar. Si al restaurar un libro de la lista otro libro de su lista ya tiene el mismo libro o la misma posición, la marca de único de `Unique_Key__c` o `Position_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio.
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list
