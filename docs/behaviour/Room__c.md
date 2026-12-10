# Room__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Room__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la casa, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos (por ejemplo `a0B5g00000AbCdEFGH|salón`). Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su casa

- **Tipo:** unicidad
- **Se dispara:** al crear una habitación, al cambiarle el nombre o al moverla a otra casa, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra habitación de la misma casa ya tiene el mismo nombre, con «Ya existe una habitación con ese nombre en esta casa.» en el campo Nombre. En casas distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan («Salón» y «Salon» pueden convivir en la misma casa). Si una misma carga trae dos habitaciones iguales en la misma casa, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene estanterías

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna estantería (`Bookcase__c`) tiene esta habitación en su campo `Room__c`, impide el borrado con «No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.». Una habitación sin estanterías se borra con normalidad.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Bookcase__c/fields/Room__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy

## Su casa no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `House__c`)
- **Se dispara:** al intentar borrar la casa a la que apunta el campo `House__c` de una habitación.
- **Hace:** mientras al menos una habitación tenga esa casa, la casa no se puede borrar. Detalle en [House__c — No se puede borrar si tiene habitaciones](House__c.md#no-se-puede-borrar-si-tiene-habitaciones).
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy
