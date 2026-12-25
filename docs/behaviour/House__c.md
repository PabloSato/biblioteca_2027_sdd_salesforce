# House__c — comportamientos

Lo que pasa al guardar o borrar un registro de `House__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una casa, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una casa o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra casa ya tiene el mismo `Normalized_Name__c`, con «Ya existe una casa con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otras casas: una habitación, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 002-feat-location-hierarchy; cambia en 012-feat-name-normalization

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

## Limitación conocida: restaurar una casa desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una casa desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
