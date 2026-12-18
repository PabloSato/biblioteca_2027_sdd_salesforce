# Bookcase__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Bookcase__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la habitación, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su habitación

- **Tipo:** unicidad
- **Se dispara:** al crear una estantería, al cambiarle el nombre o al moverla a otra habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra estantería de la misma habitación ya tiene el mismo nombre, con «Ya existe una estantería con ese nombre en esta habitación.» en el campo Nombre. En habitaciones distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan. Si una misma carga trae dos estanterías iguales en la misma habitación, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene baldas

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna balda (`Shelf__c`) tiene esta estantería en su campo `Bookcase__c`, impide el borrado con «No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de borrarla.». Una estantería sin baldas se borra con normalidad.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Shelf__c/fields/Bookcase__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy

## Su habitación no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Room__c`)
- **Se dispara:** al intentar borrar la habitación a la que apunta el campo `Room__c` de una estantería.
- **Hace:** mientras al menos una estantería tenga esa habitación, la habitación no se puede borrar. Detalle en [Room__c — No se puede borrar si tiene estanterías](Room__c.md#no-se-puede-borrar-si-tiene-estanterías).
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la estantería; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra la ruta de la estantería desde la casa: casa › habitación (por ejemplo «Casa de ejemplo › Salón»). Si cambia el nombre de la casa o de la habitación, o la estantería pasa a otra habitación, la estantería lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Su nombre forma la ruta de ubicación de lo que contiene (resumen)

- **Tipo:** fórmula (en `Shelf__c` y `Copy__c`)
- **Se dispara:** al mostrar o consultar una balda o copia que cuelga de esta estantería.
- **Hace:** el nombre de la estantería aparece en la «Ubicación» de sus baldas y de las copias de esas baldas; si se cambia el nombre, todas lo muestran ya cambiado sin editarlas. Detalle en [Shelf__c — Ruta de ubicación](Shelf__c.md#ruta-de-ubicación) y [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
