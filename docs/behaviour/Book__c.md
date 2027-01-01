# Book__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Título y subtítulo en formato título; título normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` (Título) según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Título normalizado»): el título en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el título no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el título queda vacío, impide guardar con «El título es obligatorio.» en el campo Título. El subtítulo (`Subtitle__c`) se guarda en formato título, sin normalizado; vacío o solo con espacios se guarda vacío. Dos libros pueden seguir llamándose igual, salvo por la regla de libros duplicados de un mismo autor (ver [Un autor no puede tener dos libros con el mismo título](#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`, `TextNormalizer`)
- **Desde:** 003-feat-book-author; cambia en 012-feat-name-normalization

## Un autor no puede tener dos libros con el mismo título

- **Tipo:** trigger (before update)
- **Se dispara:** al cambiar el título, el subtítulo (`Subtitle__c`) o la casilla «Cómic» (`Is_Comic__c`) de un libro que ya tiene autores, desde la interfaz o por API/cargas de datos. Un cambio solo de mayúsculas, tildes o espacios en el título o el subtítulo no se comprueba. Un título vacío tampoco (ya lleva «El título es obligatorio.»).
- **Hace:** si alguno de sus autores, salvo VV.AA., ya tiene otro libro con la misma combinación de título normalizado, subtítulo y casilla «Cómic», impide guardar con un error en el campo Título, aunque lo cambiado sea el subtítulo o la casilla. Un libro y un cómic pueden llamarse igual, y también dos tomos con distinto subtítulo. El subtítulo se compara con el mismo criterio que el título; no tener subtítulo es distinto de tener uno. Las etiquetas no cuentan. Con un autor: «{Autor} ya tiene otro libro con este título: «{Título}».»; si es un cómic, «otro cómic»; si tiene subtítulo, «con este título y subtítulo: «{Título}: {Subtítulo}».». Con varios autores, un solo mensaje que los enumera por orden de su nombre normalizado (`Author__c.Normalized_Name__c`: no cuentan las tildes ni las mayúsculas, y el artículo inicial va al final), separados por «; »: «Ya hay otros libros con este título: Ana Pérez («La Isla»); Luis Gil («La Isla»).», con los mismos cambios para cómics («otros cómics») y subtítulo. El título y el subtítulo son los del otro libro (si son varios, el primero en orden alfabético). En una misma carga, si un libro cambia y pasa a coincidir con otro que conserva su combinación, se rechaza el que cambia, sea cual sea el orden de los dos, y el otro se guarda; si cambian los dos y acaban iguales, se guarda el primero y se rechaza el siguiente; si uno deja libre su combinación y otro la ocupa, se guardan los dos. Esto vale para los libros que Salesforce procesa juntos (bloques de 200 registros): en una carga mayor, si el libro que ocupa una combinación va en un bloque anterior al del libro que la deja libre, se rechaza, y dos libros que la intercambian desde bloques distintos pueden rechazarse. Al crear un libro no se comprueba aquí, sino al vincularle autores (ver [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 012-feat-name-normalization; cambia en 027-fix-isbn-form-and-duplicate-titles; cambia en 028-feat-refine-duplicate-titles

## Estado de lectura obligatorio, «Pendiente» por defecto

- **Tipo:** campo obligatorio con valor por defecto
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea un libro sin `Reading_Status__c`, se guarda con «Pendiente» (`Pending`), también por API. Si se intenta guardar con el campo vacío, la plataforma lo impide.
- **Código:** `force-app/main/default/objects/Book__c/fields/Reading_Status__c.field-meta.xml`; `force-app/main/default/globalValueSets/ReadingStatus.globalValueSet-meta.xml`
- **Desde:** 003-feat-book-author

## Al borrar el libro se borran sus Libro-Autor

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** borra todos los registros de `Book_Author__c` cuyo campo `Book__c` apunta a este libro. Los autores (`Author__c`) no cambian. Si el libro tiene algún Libro-Edición o está en alguna lista, no se puede borrar y sus Libro-Autor tampoco se borran (ver [No se puede borrar si tiene ediciones](#no-se-puede-borrar-si-tiene-ediciones) y [No se puede borrar si está en alguna lista](#no-se-puede-borrar-si-está-en-alguna-lista)). Este borrado en cascada no aplica las reglas del último autor de un libro.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author; ampliado en 005-feat-book-edition y 007-feat-book-list; ampliado en 011-feat-book-edition-service

## Saga, número en la saga y universo: reglas al guardar

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar el libro si tiene saga (`Saga__c`) y no tiene número (`Saga_Number__c`), con «Si el libro pertenece a una saga, indica su número en la saga.» en el campo Nº en la saga; si no tiene saga y sí número, con «El número en la saga solo se puede indicar si el libro pertenece a una saga.» en Nº en la saga; si tiene saga y universo propio (`Universe__c`), aunque la saga no tenga universo, con «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.» en el campo Universo propio; y si tiene saga y el número es negativo, con «El número en la saga no puede ser negativo.» en Nº en la saga. El 0 y los decimales se admiten; con más de 2 decimales el sistema redondea el número a 2 decimales al guardar, también por API (la mitad hacia arriba: 2,555 → 2,56). Si el libro incumple reglas en campos distintos, se muestran todos esos errores a la vez; en un mismo campo sale solo uno, porque Salesforce solo conserva un error por campo: sin saga solo se avisa de que el número sobra, y un número negativo no se comprueba como repetido. Un libro que reúne varios números de la saga guarda el primero en `Saga_Number__c` y el último en `Saga_Number_End__c` («Nº en la saga (hasta)»); con un solo número, `Saga_Number_End__c` queda vacío. Con saga, si el último no es mayor que el primero, impide guardar con «El último número del rango debe ser mayor que el primero.» en Nº en la saga (hasta). Sin saga, el aviso de que el número sobra sale en cada uno de los dos campos que esté relleno. Con saga y sin primer número, sale solo el aviso de que falta en Nº en la saga; con el primero negativo, solo el de negativo. El último también se redondea a 2 decimales, y las reglas se comprueban con los números ya redondeados.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe; cambia en 026-feat-saga-number-range

## Número único dentro de la saga

- **Tipo:** unicidad
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro libro de la misma saga ya tiene exactamente el mismo número o el mismo rango, con «Ya existe un libro con ese número en esta saga.» en el campo Nº en la saga. Los solapes se permiten: un libro 1-3 convive con el 1, el 2 y el 3 sueltos, y con el 1-2 o el 2-4. En sagas distintas se puede repetir todo. Si una misma carga trae dos libros de la misma saga con el mismo número o el mismo rango, se guarda el primero y se rechaza el siguiente. Un libro con el rango mal puesto no se comprueba como repetido. Para comprobarlo, en cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la saga (18 caracteres), `|` y el número con punto decimal y 2 decimales (por ejemplo, `…|2.50`) y, si hay rango, otro `|` y el último número (`…|1.00|3.00`), o lo deja vacío si el libro no tiene saga; cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe; cambia en 026-feat-saga-number-range

## Universo efectivo

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta el libro; no hace falta guardarlo.
- **Hace:** `Effective_Universe__c` (campo «Universo») muestra el nombre del universo del libro, enlazado a su registro (se abre en la misma pestaña): si el libro tiene saga, el universo de la saga (vacío si la saga no tiene universo); si no tiene saga, su universo propio (`Universe__c`, campo «Universo propio»); si no hay ninguno, vacío. Si cambia el universo de la saga o el nombre del universo, el libro lo muestra ya cambiado sin editarlo.
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## «Lo tengo» se calcula solo

- **Tipo:** trigger (after insert, after update, after delete, en `Copy__c` y en `Book_Edition__c`)
- **Se dispara:** al crear o borrar una copia de alguna edición del libro, o al pasarla a otra edición, y al crear o borrar un Libro-Edición del libro o cambiarle el libro, desde la interfaz o por API/cargas de datos.
- **Hace:** `Is_Owned__c` («Lo tengo») vale true si hay al menos una copia de alguna edición vinculada al libro por un Libro-Edición, y false si no. Nadie lo rellena a mano: es de solo lectura en `LibraryManager` y `LibraryReader`, y el sistema lo guarda aunque el usuario no pueda editarlo. Se recalcula en la misma operación en todos los libros afectados: los de la edición de la copia (los de la edición antigua y los de la nueva si la copia cambia de edición; todos, si es una antología) o el libro del Libro-Edición (el antiguo y el nuevo si cambia el libro). Perder una copia no lo pasa a false si al libro le quedan copias por esa u otra edición. Cuando una edición se borra sola al quedarse sin copias, sus libros también se recalculan. Solo se guardan los libros cuyo valor cambia. Si el recálculo falla, la operación entera falla con el mensaje de la plataforma. Restaurar desde la papelera no lo recalcula. Los libros que ya existían se calcularon una vez con `scripts/apex/book-owned-initial-calculation.apex`, que se puede relanzar sin efectos secundarios: corrige los que estén mal y no toca los demás.
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`, `BookOwnership`); `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookOwnership`); `force-app/main/default/objects/Book__c/fields/Is_Owned__c.field-meta.xml`
- **Desde:** 014-feat-book-owned-flag

## Siempre tiene una edición por defecto (resumen)

- **Tipo:** trigger (en `Book_Edition__c` y en `Edition__c`)
- **Se dispara:** al crear, editar o borrar un Libro-Edición del libro, y al borrarse una de sus ediciones.
- **Hace:** si el libro tiene ediciones, exactamente uno de sus Libro-Edición está marcado «Por defecto» (`Is_Default__c`): la edición que lo representa cuando hay que enseñar una sola portada. Sin ediciones, ninguno. Detalle en [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookDefaultEdition`); `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`)
- **Desde:** 015-feat-book-default-edition

## «Buscar portadas» guarda sus ediciones (resumen)

- **Tipo:** servicio Apex
- **Se dispara:** al pulsar «Buscar portadas» en la página del libro.
- **Hace:** busca y guarda la portada de sus ediciones con ISBN y sin portada, también si la edición es de varios libros. El libro no se guarda. Detalle en [Edition__c — Portada que falta: «Buscar portadas» y script](Edition__c.md#portada-que-falta-buscar-portadas-y-script).
- **Código:** `force-app/main/default/quickActions/Book__c.Find_Covers.quickAction-meta.xml` (→ `FindCoversController`)
- **Desde:** 024-feat-open-library-covers

## Su saga y su universo no se pueden borrar (resumen)

- **Tipo:** restricción de borrado (en `Saga__c` y en `Universe__c`)
- **Se dispara:** al intentar borrar la saga a la que apunta el campo `Saga__c` del libro o el universo al que apunta su campo `Universe__c`.
- **Hace:** mientras al menos un libro tenga esa saga, la saga no se puede borrar; mientras al menos un libro tenga ese universo como universo propio, el universo no se puede borrar. Detalle en [Saga__c — No se puede borrar si tiene libros](Saga__c.md#no-se-puede-borrar-si-tiene-libros) y [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 004-feat-book-saga-universe

## Al borrarlo o cambiarle la saga o el universo se borran los que quedan vacíos (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar un libro o al cambiarle o vaciarle la saga (`Saga__c`) o el universo propio (`Universe__c`).
- **Hace:** si la saga o el universo propio anteriores se quedan vacíos, el sistema los borra, sin aviso, y si con la saga su universo queda vacío, también el universo. Si alguno no se puede borrar, el borrado o el cambio del libro falla con el mensaje de la plataforma. Detalle en [Saga__c — Se borra sola al quedarse vacía](Saga__c.md#se-borra-sola-al-quedarse-vacía) y [Universe__c — Se borra solo al quedarse vacío](Universe__c.md#se-borra-solo-al-quedarse-vacío).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`, `UniverseHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup

## No se puede borrar si tiene ediciones

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos un registro de `Book_Edition__c` tiene en `Book__c` este libro, impide borrarlo con «No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.», como error del registro (no de un campo). Sus Libro-Autor tampoco se borran. Un libro sin ediciones se borra con normalidad. La restricción de borrado del campo `Book_Edition__c.Book__c` es solo una red de seguridad. Si además está en alguna lista, solo se muestra este mensaje; al quitar las ediciones y reintentar, sale el de listas.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_Edition__c/fields/Book__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; ampliado en 007-feat-book-list

## No se puede borrar si está en alguna lista

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos un libro de la lista (`Book_List_Item__c`) tiene en `Book__c` este libro, en cualquier estado (también Descartado), impide borrarlo con «No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.», como error del registro (no de un campo), una sola vez aunque esté en varias listas. Sus Libro-Autor tampoco se borran. Si el libro también tiene ediciones, sale solo el mensaje de ediciones. La restricción de borrado del campo `Book_List_Item__c.Book__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`, `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Book__c.field-meta.xml`
- **Desde:** 007-feat-book-list

## Limitación conocida: restaurar un libro desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un libro desde la papelera.
- **Hace:** las reglas de saga, número y universo y la unicidad del número se comprueban al crear y al editar un libro, no al restaurarlo. Si al restaurar un libro otro libro de la misma saga ya tiene su mismo número o rango, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Si el único libro de una saga está en la papelera, la saga puede borrarse (no cuenta como «con libros»); qué ocurre al restaurar después ese libro no se ha comprobado y podría quedar un libro con número y sin saga. Restaurar tampoco recalcula `Name`, `Normalized_Name__c` ni `Subtitle__c`, ni comprueba la regla de libros duplicados: el libro vuelve con lo que tenía y se corrige al volver a guardarlo. Un libro duplicado restaurado no da error al volver a guardarlo mientras no cambie su título, su subtítulo o su casilla «Cómic», porque la regla solo se comprueba cuando cambia. Como la saga o el universo se borran solos al perder su último libro, es más frecuente que al restaurar un libro su saga o su universo ya no existan: hay que restaurarlos primero (ver [Saga__c — Se borra sola al quedarse vacía](Saga__c.md#se-borra-sola-al-quedarse-vacía)).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (sin evento after undelete); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe; cambia en 012-feat-name-normalization; cambia en 013-feat-empty-catalog-cleanup; cambia en 026-feat-saga-number-range; cambia en 028-feat-refine-duplicate-titles

## Solo se crea con el alta de libros

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide crear el libro con «Los libros solo se pueden crear con el alta de libros, no directamente.», como error del registro (no de un campo), salvo que lo cree el alta de libros (`BookService`) o que el registro traiga `Skip_Author_Guard__c` («Saltar control de autor») a verdadero. Ese checkbox es para cargas de datos y tests: el sistema lo vuelve a poner a falso al crear y al editar, así que nunca queda a verdadero. El botón «Nuevo» sigue visible y, si se usa, el guardado se rechaza con ese mensaje. Editar, borrar o restaurar libros sigue igual.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/objects/Book__c/fields/Skip_Author_Guard__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service

## VV.AA. como autor al crear con «Saltar control de autor»

- **Tipo:** trigger (after insert)
- **Se dispara:** al crear un libro con `Skip_Author_Guard__c` a verdadero (cargas de datos, tests).
- **Hace:** crea un Libro-Autor que une el libro con VV.AA. (el autor con `Code__c` = `VVAA`) con rol «Autor» (`Author`). El libro y ese vínculo van juntos: si no existe ningún autor con código `VVAA` o el vínculo no se puede guardar, el libro no se crea, con «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.» como error del registro. Para dejar al libro solo con sus autores reales, sus Libro-Autor se crean con «Sustituir VV.AA.» (ver [Book_Author__c — Sustituir VV.AA. al crear un Libro-Autor](Book_Author__c.md#sustituir-vvaa-al-crear-un-libro-autor)). VV.AA. no cuenta para la regla de libros duplicados, así que no choca.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service; cambia en 012-feat-name-normalization

## Alta de libros (`BookService.createBook`)

- **Tipo:** servicio Apex
- **Se dispara:** al pulsar «Guardar» en la pantalla «Nuevo libro» (botón «Nuevo libro» de la home), que lo llama a través de `NewBookController.saveBook`, o cuando otro código Apex llama a `BookService.createBook`.
- **Hace:** crea un libro, sus Libro-Autor (cada uno con su rol; sin rol, «Autor») y, si se pide, una edición con el libro y una copia en la balda indicada. Nunca lanza una excepción: devuelve el Id del libro o los mensajes de por qué no se creó; los autores que fallaron, con su mensaje; si se vinculó VV.AA.; y, si se pidió edición, los Id de la edición y la copia o los mensajes de por qué no se crearon. Si el libro no se puede guardar, no se crea nada. Cada Libro-Autor se guarda por separado: si uno falla, los demás se quedan. Si no se guarda ningún autor, vincula VV.AA. con rol «Autor»; si VV.AA. no existe o ese vínculo falla, el libro no se crea («No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.»). Si falla la edición, el libro y sus autores se quedan y de la edición no queda nada (ver [Edition__c — Alta de ediciones](Edition__c.md#alta-de-ediciones-bookservicecreateedition)). Solo recibe Ids de sagas, universos, colecciones, autores y baldas que ya existen. Si algún Libro-Autor falla porque su autor ya tiene otro libro con el mismo título, subtítulo y casilla «Cómic» (ver [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)), el alta se deshace entera: no queda libro, Libro-Autor, VV.AA. ni edición; el resultado trae `bookId` vacío, en `errors` el mensaje de cada autor que choca (una vez por autor, en el orden de la lista) y en `authorFailures` esos autores con su rol y el mismo mensaje. Los fallos por otras causas siguen como antes. Si se crea la edición, el libro queda con «Lo tengo» en true (ver [«Lo tengo» se calcula solo](#lo-tengo-se-calcula-solo)).
- **Código:** `force-app/main/default/classes/BookService.cls`; `force-app/main/default/classes/BookAuthorHandler.cls`; `force-app/main/default/classes/NewBookController.cls`
- **Desde:** 011-feat-book-edition-service; cambia en 012-feat-name-normalization; cambia en 014-feat-book-owned-flag; cambia en 021-feat-new-book-screen; cambia en 028-feat-refine-duplicate-titles

## Siempre tiene al menos un autor (resumen)

- **Tipo:** trigger (en `Book_Author__c`)
- **Se dispara:** al borrar Libro-Autor del libro.
- **Hace:** si se borra el último autor real del libro, el sistema le pone VV.AA.; quitar VV.AA. cuando es su único autor está impedido. Detalle en [Book_Author__c — Borrar el último autor de un libro](Book_Author__c.md#borrar-el-último-autor-de-un-libro).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service
