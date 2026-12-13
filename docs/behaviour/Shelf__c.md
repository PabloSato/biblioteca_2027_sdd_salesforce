# Shelf__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Shelf__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la estantería, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su estantería

- **Tipo:** unicidad
- **Se dispara:** al crear una balda, al cambiarle el nombre o al moverla a otra estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra balda de la misma estantería ya tiene el mismo nombre, con «Ya existe una balda con ese nombre en esta estantería.» en el campo Nombre. En estanterías distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan. Si una misma carga trae dos baldas iguales en la misma estantería, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene copias

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos una copia (`Copy__c`) tiene en `Shelf__c` esta balda, impide borrarla con «No se puede borrar esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.», como error del registro (no de un campo). Una balda sin copias se borra con normalidad. La restricción de borrado del campo `Copy__c.Shelf__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Copy__c/fields/Shelf__c.field-meta.xml`
- **Desde:** 006-feat-copy

## Su estantería no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Bookcase__c`)
- **Se dispara:** al intentar borrar la estantería a la que apunta el campo `Bookcase__c` de una balda.
- **Hace:** mientras al menos una balda tenga esa estantería, la estantería no se puede borrar. Detalle en [Bookcase__c — No se puede borrar si tiene baldas](Bookcase__c.md#no-se-puede-borrar-si-tiene-baldas).
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy
