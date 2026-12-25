# Shelf__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Shelf__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`, `TextNormalizer`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la estantería, una barra vertical `|` y el `Normalized_Name__c`. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

## Nombre único dentro de su estantería

- **Tipo:** unicidad
- **Se dispara:** al crear una balda, al cambiarle el nombre o al moverla a otra estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra balda de la misma estantería ya tiene el mismo `Normalized_Name__c`, con «Ya existe una balda con ese nombre en esta estantería.» en el campo Nombre. En estanterías distintas sí puede repetirse. Al comparar se usa `Normalized_Name__c`: no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Si una misma carga trae dos baldas iguales en la misma estantería, se guarda la primera y se rechaza la siguiente. Hermanos que antes solo diferían en tildes pasan a chocar.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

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

## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la balda; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra la ruta de la balda desde la casa: casa › habitación › estantería (por ejemplo «Casa de ejemplo › Salón › Estantería del salón»). Si cambia el nombre de alguno de ellos, o la balda pasa a otra estantería, la balda lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Su nombre forma la ruta de ubicación de sus copias (resumen)

- **Tipo:** fórmula (en `Copy__c`)
- **Se dispara:** al mostrar o consultar una copia de esta balda.
- **Hace:** el nombre de la balda es el último tramo de la «Ubicación» de sus copias; si se cambia el nombre, las copias lo muestran ya cambiado sin editarlas. Detalle en [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Limitación conocida: restaurar una balda desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una balda desde la papelera.
- **Hace:** Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
