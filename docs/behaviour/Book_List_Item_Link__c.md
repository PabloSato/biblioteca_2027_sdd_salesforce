# Book_List_Item_Link__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Item_Link__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Libro A y libro B obligatorios

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un diálogo, desde la interfaz o por API/cargas de datos.
- **Hace:** si falta el libro A (`Item_A__c`), impide guardar con «Indica el libro A.» en el campo Libro A; si falta el libro B (`Item_B__c`), con «Indica el libro B.» en el campo Libro B. Si faltan los dos, se muestran los dos errores a la vez. En la plataforma los dos campos son opcionales con «borrar el valor», porque un lookup obligatorio solo admite «no permitir borrado» y bloquearía borrar la lista completa: la obligatoriedad la impone la app.
- **Código:** `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (→ `BookListItemLinkHandler`)
- **Desde:** 007-feat-book-list

## Los dos libros son de esta lista y distintos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un diálogo, desde la interfaz o por API/cargas de datos.
- **Hace:** si el libro A es de otra lista, impide guardar con «El libro A tiene que ser de esta lista.» en Libro A; si lo es el libro B, con «El libro B tiene que ser de esta lista.» en Libro B; si A y B son el mismo libro de la lista, con «Un libro no puede dialogar consigo mismo.» en Libro B. En Libro B sale solo el primero de: vacío → otra lista → el mismo → par repetido.
- **Código:** `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (→ `BookListItemLinkHandler`)
- **Desde:** 007-feat-book-list

## Cada par solo una vez, en cualquier orden

- **Tipo:** unicidad
- **Se dispara:** al crear o editar un diálogo, desde la interfaz o por API/cargas de datos.
- **Hace:** «A dialoga con B» es lo mismo que «B dialoga con A». Impide guardar si el mismo par ya está registrado, en cualquier orden, con «Estos dos libros ya dialogan en esta lista.» en Libro B. Si una misma carga trae el mismo par dos veces, se guarda el primero y se rechaza el siguiente. Para comprobarlo, en cada guardado el sistema rellena `Unique_Key__c` (Clave única) con el menor `|` el mayor de los Ids de 18 caracteres de los dos libros de la lista (vacía si falta uno); cualquier valor escrito a mano o cargado por API se sobrescribe; la marca de único es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (→ `BookListItemLinkHandler`)
- **Desde:** 007-feat-book-list

## Títulos A y B

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta el diálogo.
- **Hace:** `Book_A_Title__c` (Título A) y `Book_B_Title__c` (Título B) muestran el título del libro de `Item_A__c` y de `Item_B__c`; siempre el actual; vacíos si el campo está vacío. No son editables ni se pueden cargar por API.
- **Código:** `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_A_Title__c.field-meta.xml`, `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_B_Title__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Sus libros de la lista no se pueden borrar (resumen)

- **Tipo:** restricción de borrado (en `Book_List_Item__c`)
- **Se dispara:** al intentar borrar directamente el libro A o el libro B.
- **Hace:** mientras el diálogo exista, ninguno de los dos se puede borrar directamente. Borrar el diálogo no cambia los libros de la lista. Detalle en [Book_List_Item__c — No se puede borrar si dialoga con otros](Book_List_Item__c.md#no-se-puede-borrar-si-dialoga-con-otros).
- **Código:** `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`)
- **Desde:** 007-feat-book-list

## Se borra con su lista (resumen)

- **Tipo:** borrado en cascada (en `Book_List__c`)
- **Se dispara:** al borrar la lista del diálogo.
- **Hace:** el diálogo se borra con la lista, aunque sus libros de la lista existan. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
- **Código:** `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un diálogo desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un diálogo desde la papelera.
- **Hace:** la regla del par se comprueba al crear y al editar, no al restaurar. Si al restaurar un diálogo otro diálogo de su lista ya tiene el mismo par, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio.
- **Código:** `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list
