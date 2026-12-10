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
- **Hace:** mientras al menos una saga tenga ese universo, el universo no se puede borrar. Detalle en [Universe__c — No se puede borrar si tiene sagas](Universe__c.md#no-se-puede-borrar-si-tiene-sagas).
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects
