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

## Su nombre forma la ruta de ubicación de lo que contiene (resumen)

- **Tipo:** fórmula (en `Room__c`, `Bookcase__c`, `Shelf__c` y `Copy__c`)
- **Se dispara:** al mostrar o consultar una habitación, estantería, balda o copia que cuelga de esta casa.
- **Hace:** el nombre de la casa es el primer tramo de la «Ubicación» de todo lo que cuelga de ella; si se cambia el nombre, todos lo muestran ya cambiado sin editarlos. Detalle en [Room__c — Ruta de ubicación](Room__c.md#ruta-de-ubicación), [Bookcase__c — Ruta de ubicación](Bookcase__c.md#ruta-de-ubicación), [Shelf__c — Ruta de ubicación](Shelf__c.md#ruta-de-ubicación) y [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Room__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
