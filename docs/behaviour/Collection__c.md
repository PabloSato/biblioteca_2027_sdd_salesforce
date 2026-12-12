# Collection__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Collection__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una colección, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una colección o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra colección ya tiene el mismo nombre, con «Ya existe una colección con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras colecciones: una saga o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## No se puede borrar si tiene ediciones

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar una colección, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos una edición (`Edition__c`) tiene en `Collection__c` esta colección, impide borrarla con «No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra colección antes de borrarla.», como error del registro (no de un campo). Una colección sin ediciones se borra con normalidad. La restricción de borrado del campo `Edition__c.Collection__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Edition__c/fields/Collection__c.field-meta.xml`
- **Desde:** 005-feat-book-edition
