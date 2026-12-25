# Book_List_Lane__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Lane__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un carril, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`, `TextNormalizer`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Claves calculadas por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un carril, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la lista, `|` y el `Normalized_Name__c`. Si falta una parte, queda vacía. Se recalcula siempre: cualquier valor escrito a mano o cargado por API se sobrescribe. El campo es único en la base de datos solo como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Nombre único dentro de su lista

- **Tipo:** unicidad
- **Se dispara:** al crear un carril o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro carril de la misma lista ya tiene el mismo `Normalized_Name__c`, con «Ya existe un carril con ese nombre en esta lista.» en el campo Nombre. En listas distintas sí puede repetirse. Al comparar se usa `Normalized_Name__c`: no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Una fase, un carril y un hilo de la misma lista pueden llamarse igual. Si una misma carga trae dos carriles iguales en la misma lista, se guarda el primero y se rechaza el siguiente. Hermanos que antes solo diferían en tildes pasan a chocar.
- **Código:** `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## No se puede borrar si tiene libros

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al borrar directamente un carril, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún libro de la lista (`Book_List_Item__c`) tiene este carril en su campo `Lane__c`, impide el borrado con «No se puede borrar este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de borrarlo.», como error del registro (no de un campo). Un carril sin libros se borra con normalidad. No actúa cuando el carril se borra en cascada con su lista. El campo `Lane__c` tiene «borrar el valor» en lugar de «no permitir borrado» para que el borrado de la lista completa nunca quede bloqueado.
- **Código:** `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Lane__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Se borra con su lista (resumen)

- **Tipo:** borrado en cascada (en `Book_List__c`)
- **Se dispara:** al borrar la lista del carril.
- **Hace:** el carril se borra con la lista, aunque tenga libros. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
- **Código:** `force-app/main/default/objects/Book_List_Lane__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un carril desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un carril desde la papelera.
- **Hace:** la regla de nombre se comprueba al crear y al editar, no al restaurar. Si al restaurar un carril otro carril de su lista ya tiene el mismo nombre, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/BookListLaneTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization
