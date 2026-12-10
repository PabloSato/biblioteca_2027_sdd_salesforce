# House__c — comportamientos

Lo que pasa al guardar o borrar un registro de `House__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una casa, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una casa o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra casa ya tiene el mismo nombre, con «Ya existe una casa con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras casas: una habitación, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, pero en habitaciones, estanterías y baldas sí cuentan, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene habitaciones

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una casa, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna habitación (`Room__c`) tiene esta casa en su campo `House__c`, impide el borrado con «No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.». Una casa sin habitaciones se borra con normalidad.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Room__c/fields/House__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy
