# Bookcase__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Bookcase__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`, `TextNormalizer`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la habitación, una barra vertical `|` y el `Normalized_Name__c`. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

## Nombre único dentro de su habitación

- **Tipo:** unicidad
- **Se dispara:** al crear una estantería, al cambiarle el nombre o al moverla a otra habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra estantería de la misma habitación ya tiene el mismo `Normalized_Name__c`, con «Ya existe una estantería con ese nombre en esta habitación.» en el campo Nombre. En habitaciones distintas sí puede repetirse. Al comparar se usa `Normalized_Name__c`: no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Si una misma carga trae dos estanterías iguales en la misma habitación, se guarda la primera y se rechaza la siguiente. Hermanos que antes solo diferían en tildes pasan a chocar.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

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

## Limitación conocida: restaurar una estantería desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una estantería desde la papelera.
- **Hace:** Restaurar no recalcula `Name`, `Normalized_Name__c` ni `Unique_Key__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
