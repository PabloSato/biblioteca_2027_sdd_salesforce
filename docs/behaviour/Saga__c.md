# Saga__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Saga__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una saga o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra saga ya tiene el mismo `Normalized_Name__c`, con «Ya existe una saga con ese nombre.» en el campo Nombre. Así no cuentan las mayúsculas, las tildes ni las diéresis (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`), ni los espacios de los extremos, y varios espacios seguidos cuentan como uno. El artículo inicial sí cuenta («La Fundación» y «Fundación» son distintos), y también los signos y los espacios sueltos («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otras sagas: una colección o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`, `TextNormalizer`)
- **Desde:** 001-feat-catalog-base-objects; cambia en 012-feat-name-normalization

## Su universo no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Universe__c`)
- **Se dispara:** al intentar borrar el universo al que apunta el campo `Universe__c` de una saga.
- **Hace:** mientras al menos una saga tenga ese universo, el universo no se puede borrar. Detalle en [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects

## No se puede borrar si tiene libros

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún libro (`Book__c`) tiene esta saga en su campo `Saga__c`, impide el borrado con «No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.». Una saga sin libros se borra con normalidad. Los libros que están en la papelera no cuentan (ver [Book__c — Limitación conocida: restaurar un libro desde la papelera](Book__c.md#limitación-conocida-restaurar-un-libro-desde-la-papelera)).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book__c/fields/Saga__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Se borra sola al quedarse vacía

- **Tipo:** trigger (after update, after delete, en `Book__c`)
- **Se dispara:** al borrar un libro de la saga (desde la interfaz o por API/cargas de datos) o al cambiarle o vaciarle la saga (`Saga__c`).
- **Hace:** si la saga de la que sale el libro se queda sin libros al final de la operación, el sistema la borra, sin ningún aviso (queda en la papelera). Si en la misma operación la saga pierde un libro y gana otro, no se borra. Una saga que se crea o se edita sin libros no se borra: solo cuenta quedarse vacía. Al borrarse, se comprueba su universo (ver [Al borrarla o cambiarle el universo se comprueba su universo (resumen)](#al-borrarla-o-cambiarle-el-universo-se-comprueba-su-universo-resumen)). Si la saga no se puede borrar, el borrado o el cambio del libro falla con el mensaje de la plataforma y no se guarda nada de la operación, también en una carga de varios libros. Limitación conocida: restaurar desde la papelera no tiene lógica propia. Para recuperar un libro cuya saga se borró sola, hay que restaurar primero la saga y después el libro. Restaurar solo la saga la deja vacía, y no se vuelve a borrar sola. Qué ocurre al restaurar el libro mientras la saga sigue borrada no se ha comprobado.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup

## Al borrarla o cambiarle el universo se comprueba su universo (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una saga (a mano o porque se borró sola) o al cambiarle o vaciarle el universo (`Universe__c`).
- **Hace:** si el universo anterior se queda sin sagas ni libros, el sistema lo borra. Editar una saga sin cambiarle el universo no comprueba nada. Detalle en [Universe__c — Se borra solo al quedarse vacío](Universe__c.md#se-borra-solo-al-quedarse-vacío).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `SagaHandler`, `UniverseHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup

## Número de sus libros único dentro de la saga (resumen)

- **Tipo:** unicidad (en `Book__c`)
- **Se dispara:** al crear o editar un libro de esta saga.
- **Hace:** dos libros de la misma saga no pueden tener exactamente el mismo número o el mismo rango, aunque sí solaparse (el 1-3 y el 2); en sagas distintas se puede repetir todo. Detalle en [Book__c — Número único dentro de la saga](Book__c.md#número-único-dentro-de-la-saga).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe; cambia en 026-feat-saga-number-range

## Su universo es el universo efectivo de sus libros (resumen)

- **Tipo:** fórmula (en `Book__c`)
- **Se dispara:** cada vez que se muestra o se consulta un libro de esta saga.
- **Hace:** los libros de la saga muestran en su campo «Universo» (`Effective_Universe__c`, el universo efectivo) el universo de la saga (vacío si no tiene); si se cambia el universo de la saga, sus libros lo muestran ya cambiado sin editarlos. Detalle en [Book__c — Universo efectivo](Book__c.md#universo-efectivo).
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Limitación conocida: restaurar una saga desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una saga desde la papelera.
- **Hace:** Restaurar no recalcula `Name` ni `Normalized_Name__c` ni comprueba la unicidad: el registro vuelve con lo que tenía y se corrige al volver a guardarlo.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (sin evento after undelete)
- **Desde:** 012-feat-name-normalization
