# Copy__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Copy__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Su edición no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Edition__c`)
- **Se dispara:** al intentar borrar la edición a la que apunta el campo `Edition__c` de una copia.
- **Hace:** mientras al menos una copia tenga esa edición, la edición no se puede borrar. Detalle en [Edition__c — No se puede borrar si tiene copias](Edition__c.md#no-se-puede-borrar-si-tiene-copias).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 006-feat-copy

## Su balda no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Shelf__c`)
- **Se dispara:** al intentar borrar la balda a la que apunta el campo `Shelf__c` de una copia.
- **Hace:** mientras al menos una copia tenga esa balda, la balda no se puede borrar. Detalle en [Shelf__c — No se puede borrar si tiene copias](Shelf__c.md#no-se-puede-borrar-si-tiene-copias).
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 006-feat-copy
