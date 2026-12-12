# Universe__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Universe__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un universo o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro universo ya tiene el mismo nombre, con «Ya existe un universo con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otros universos: una colección o una saga pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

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
