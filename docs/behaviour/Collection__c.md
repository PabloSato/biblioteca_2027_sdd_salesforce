# Collection__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Collection__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una colección, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una colección o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra colección ya tiene el mismo `Normalized_Name__c`, con «Ya existe una colección con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otras colecciones: una saga o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## No se puede borrar si tiene ediciones

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar una colección, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos una edición (`Edition__c`) tiene en `Collection__c` esta colección, impide borrarla con «No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra colección antes de borrarla.», como error del registro (no de un campo). Una colección sin ediciones se borra con normalidad. La restricción de borrado del campo `Edition__c.Collection__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Edition__c/fields/Collection__c.field-meta.xml`
- **Desde:** 005-feat-book-edition

## Se borra sola al quedarse vacía

- **Tipo:** trigger (after update, after delete, en `Edition__c`)
- **Se dispara:** al borrar una edición de la colección (a mano, por API/cargas de datos, o porque se borró sola al perder su última copia) o al cambiarle o vaciarle la colección (`Edition__c.Collection__c`).
- **Hace:** si la colección anterior se queda sin ediciones al final de la operación, el sistema la borra, sin ningún aviso (queda en la papelera). Así, al borrar la última copia de la última edición de una colección, se borran la edición y la colección. Si en la misma operación la colección pierde una edición y gana otra, no se borra. Una colección que se crea o se edita sin ediciones no se borra: solo cuenta quedarse vacía. Si la colección no se puede borrar, la operación que lo provocó (borrar o mover la copia, o borrar la edición o cambiarle la colección) falla con el mensaje de la plataforma y no se guarda nada de ella, también en una carga de varios registros. Limitación conocida: restaurar desde la papelera no tiene lógica propia. Para recuperar una edición cuya colección se borró sola, hay que restaurar primero la colección y después la edición (y después su copia). Restaurar solo la colección la deja vacía, y no se vuelve a borrar sola. Qué ocurre al restaurar la edición mientras la colección sigue borrada no se ha comprobado.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup

## Limitación conocida: restaurar una colección desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una colección desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
