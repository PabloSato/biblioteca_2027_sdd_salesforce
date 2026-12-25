# Book_List_Phase__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_List_Phase__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una fase, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `LocationHandler`, `TextNormalizer`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Claves calculadas por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una fase, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la lista, `|` y el `Normalized_Name__c`, y `Order_Key__c` (Clave de orden) con el Id de la lista, `|` y el orden como número entero (por ejemplo `…|3`). Si falta una parte o el orden no es válido, la clave queda vacía. Se recalculan siempre: cualquier valor escrito a mano o cargado por API se sobrescribe. Los dos campos son únicos en la base de datos solo como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `LocationHandler`, `BookListNumbering`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Nombre único dentro de su lista

- **Tipo:** unicidad
- **Se dispara:** al crear una fase o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra fase de la misma lista ya tiene el mismo `Normalized_Name__c`, con «Ya existe una fase con ese nombre en esta lista.» en el campo Nombre. En listas distintas sí puede repetirse. Al comparar se usa `Normalized_Name__c`: no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Una fase, un carril y un hilo de la misma lista pueden llamarse igual. Si una misma carga trae dos fases iguales en la misma lista, se guarda la primera y se rechaza la siguiente. Hermanos que antes solo diferían en tildes pasan a chocar.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization

## Orden: número entero mayor que 0 y único dentro de su lista

- **Tipo:** trigger (before insert/update) y unicidad
- **Se dispara:** al crear una fase o al cambiarle el orden, desde la interfaz o por API/cargas de datos.
- **Hace:** si el orden es 0, negativo o tiene decimales, impide guardar con «El orden debe ser un número entero mayor que 0.» en el campo Orden; no se redondea (un 3,5 por API se rechaza). Si otra fase de la misma lista ya tiene ese orden, impide guardar con «Ya existe una fase con ese orden en esta lista.» en el campo Orden; un orden no válido no se comprueba como repetido. En listas distintas el orden puede repetirse. Si una misma carga trae dos órdenes iguales en la misma lista, se guarda el primero y se rechaza el siguiente. No hay renumeración automática.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `BookListNumbering`)
- **Desde:** 007-feat-book-list

## No se puede borrar si tiene libros

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al borrar directamente una fase, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún libro de la lista (`Book_List_Item__c`) tiene esta fase en su campo `Phase__c`, impide el borrado con «No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra fase antes de borrarla.», como error del registro (no de un campo). Una fase sin libros se borra con normalidad. No actúa cuando la fase se borra en cascada con su lista. El campo `Phase__c` tiene «borrar el valor» en lugar de «no permitir borrado» para que el borrado de la lista completa nunca quede bloqueado.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Phase__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Se borra con su lista (resumen)

- **Tipo:** borrado en cascada (en `Book_List__c`)
- **Se dispara:** al borrar la lista de la fase.
- **Hace:** la fase se borra con la lista, aunque tenga libros. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
- **Código:** `force-app/main/default/objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar una fase desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una fase desde la papelera.
- **Hace:** las reglas de nombre y orden se comprueban al crear y al editar, no al restaurar. Si al restaurar una fase otra fase de su lista ya tiene el mismo nombre o el mismo orden, la marca de único de `Unique_Key__c` u `Order_Key__c` impide restaurarla con el error genérico de la plataforma, no con el mensaje propio. Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (sin evento after undelete)
- **Desde:** 007-feat-book-list; cambia en 012-feat-name-normalization
