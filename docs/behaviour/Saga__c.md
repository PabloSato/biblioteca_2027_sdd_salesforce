# Saga__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Saga__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una saga o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra saga ya tiene el mismo `Normalized_Name__c`, con «Ya existe una saga con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otras sagas: una colección o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Su universo no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Universe__c`)
- **Se dispara:** al intentar borrar el universo al que apunta el campo `Universe__c` de una saga.
- **Hace:** mientras al menos una saga tenga ese universo, el universo no se puede borrar. Detalle en [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects

## No se puede borrar si tiene libros

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún libro (`Book__c`) tiene esta saga en su campo `Saga__c`, impide el borrado con «No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.». Una saga sin libros se borra con normalidad. Los libros que están en la papelera no cuentan (ver [Book__c — Limitación conocida: restaurar un libro desde la papelera](Book__c.md#limitación-conocida-restaurar-un-libro-desde-la-papelera)).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book__c/fields/Saga__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Número de sus libros único dentro de la saga (resumen)

- **Tipo:** unicidad (en `Book__c`)
- **Se dispara:** al crear o editar un libro de esta saga.
- **Hace:** dos libros de la misma saga no pueden tener el mismo Nº en la saga; en sagas distintas sí. Detalle en [Book__c — Número único dentro de la saga](Book__c.md#número-único-dentro-de-la-saga).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe

## Su universo es el universo efectivo de sus libros (resumen)

- **Tipo:** fórmula (en `Book__c`)
- **Se dispara:** cada vez que se muestra o se consulta un libro de esta saga.
- **Hace:** los libros de la saga muestran en su campo «Universo» (`Effective_Universe__c`, el universo efectivo) el universo de la saga (vacío si no tiene); si se cambia el universo de la saga, sus libros lo muestran ya cambiado sin editarlos. Detalle en [Book__c — Universo efectivo](Book__c.md#universo-efectivo).
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Limitación conocida: restaurar una saga desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una saga desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
