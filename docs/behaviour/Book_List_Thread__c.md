# Book_List_Thread__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Thread__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookListThreadTrigger.trigger` (→ `LocationHandler`, `TextNormalizer`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Claves calculadas por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la lista, `|` y el `Normalized_Name__c`. Si falta una parte, queda vacía. Se recalcula siempre: cualquier valor escrito a mano o cargado por API se sobrescribe. El campo es único en la base de datos solo como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListThreadTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Nombre único dentro de su lista

- **Tipo:** unicidad
- **Se dispara:** al crear un hilo o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro hilo de la misma lista ya tiene el mismo `Normalized_Name__c`, con «Ya existe un hilo con ese nombre en esta lista.» en el campo Nombre. En listas distintas sí puede repetirse. Al comparar se usa `Normalized_Name__c`: no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Una fase, un carril y un hilo de la misma lista pueden llamarse igual. Si una misma carga trae dos hilos iguales en la misma lista, se guarda el primero y se rechaza el siguiente. Hermanos que antes solo diferían en tildes pasan a chocar.
- **Código:** `force-app/main/default/triggers/BookListThreadTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Al borrar el hilo se borran sus libros del hilo

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar un hilo, desde la interfaz o por API/cargas de datos.
- **Hace:** borra los registros de `Book_List_Thread_Item__c` cuyo campo `Thread__c` apunta a este hilo. Los libros de la lista (`Book_List_Item__c`) no cambian. Nada impide borrar un hilo.
- **Código:** `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Thread__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Se borra con su lista (resumen)

- **Tipo:** borrado en cascada (en `Book_List__c`)
- **Se dispara:** al borrar la lista del hilo.
- **Hace:** el hilo se borra con la lista, aunque tenga libros. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
- **Código:** `force-app/main/default/objects/Book_List_Thread__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un hilo desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un hilo desde la papelera.
- **Hace:** la regla de nombre se comprueba al crear y al editar, no al restaurar. Si al restaurar un hilo otro hilo de su lista ya tiene el mismo nombre, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/BookListThreadTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization
