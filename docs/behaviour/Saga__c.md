# Saga__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Saga__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una saga o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra saga ya tiene el mismo nombre, con «Ya existe una saga con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras sagas: una colección o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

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
