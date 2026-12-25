# Universe__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Universe__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un universo o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro universo ya tiene el mismo `Normalized_Name__c`, con «Ya existe un universo con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otros universos: una colección o una saga pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## No se puede borrar si tiene sagas o libros

- **Tipo:** restricción de borrado (trigger before delete; para los libros, además, lookup Restrict)
- **Se dispara:** al borrar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** impide el borrado con un único mensaje según lo que tenga el universo. Si solo tiene sagas (alguna `Saga__c` con este universo en su campo `Universe__c`): «No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.». Si solo tiene libros (algún `Book__c` con este universo en su campo `Universe__c`, «Universo propio»): «No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.». Si tiene sagas y libros a la vez: «No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.». Solo cuentan como libros los que tienen este universo como universo propio; los que llegan a él a través de una saga ya los cubre el bloqueo por sagas. Un universo sin sagas ni libros se borra con normalidad.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`; `force-app/main/default/objects/Book__c/fields/Universe__c.field-meta.xml`
- **Desde:** 001-feat-catalog-base-objects (sagas); 004-feat-book-saga-universe (libros)

## Universo efectivo de los libros (resumen)

- **Tipo:** fórmula (en `Book__c`)
- **Se dispara:** cada vez que se muestra o se consulta un libro.
- **Hace:** un libro muestra este universo en su campo «Universo» (`Effective_Universe__c`, el universo efectivo) si es su universo propio o el universo de su saga; si cambia el nombre del universo, los libros lo muestran ya cambiado sin editarlos. Detalle en [Book__c — Universo efectivo](Book__c.md#universo-efectivo).
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Limitación conocida: restaurar un universo desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un universo desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
