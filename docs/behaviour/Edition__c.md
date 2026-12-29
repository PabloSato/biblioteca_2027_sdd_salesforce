# Edition__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Edition__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre en formato título y nombre normalizado

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** guarda `Name` (Nombre) según las [reglas de escritura](Spelling_Exception__mdt.md#reglas-de-escritura-de-nombres-y-títulos): sin espacios en los extremos, cada tramo interior de espacios, tabuladores o saltos de línea en uno solo, y en formato título. Calcula `Normalized_Name__c` («Nombre normalizado»): el nombre en minúsculas, sin tildes ni diéresis y con el artículo inicial al final («La Isla del Tesoro» → «isla del tesoro, la»). Se recalcula en cada guardado, aunque el nombre no cambie; lo escrito a mano o cargado por API se sobrescribe. No está en el formato de página y en `LibraryManager` solo se lee. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre. El nombre de edición no es único: dos ediciones pueden tener el mismo normalizado.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `TextNormalizer`)
- **Desde:** 005-feat-book-edition; cambia en 012-feat-name-normalization

## Formato del ISBN

- **Tipo:** validación (`ISBN_Format`)
- **Se dispara:** al crear o editar una edición con ISBN, desde la interfaz o por API/cargas de datos.
- **Hace:** si `ISBN__c` tiene valor, solo admite 10 caracteres (9 dígitos y un dígito o una `X` mayúscula al final) o 13 dígitos, sin guiones ni espacios; si no, impide guardar con «El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.» en el campo ISBN. No comprueba el dígito de control. Una `x` minúscula da este error y no se convierte. El sistema nunca modifica el ISBN escrito. Una edición sin ISBN se guarda.
- **Código:** `force-app/main/default/objects/Edition__c/validationRules/ISBN_Format.validationRule-meta.xml`
- **Desde:** 005-feat-book-edition

## ISBN único

- **Tipo:** unicidad
- **Se dispara:** al crear una edición o al cambiarle el ISBN, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra edición ya tiene el mismo ISBN, con «Ya existe una edición con ese ISBN.» en el campo ISBN. Editar otros campos no lo vuelve a comprobar. Las ediciones sin ISBN no se comparan con nada: puede haber varias. Solo se comprueba un ISBN bien formado: uno mal formado da solo el error de formato, porque Salesforce solo conserva un error por campo. Si una misma carga trae dos ediciones con el mismo ISBN, se guarda la primera y se rechaza la siguiente. La marca de único de `ISBN__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`); `force-app/main/default/objects/Edition__c/fields/ISBN__c.field-meta.xml`
- **Desde:** 005-feat-book-edition

## Páginas obligatorias y número entero mayor que 0

- **Tipo:** campo obligatorio y validación (`Pages_Positive_Integer`)
- **Se dispara:** al crear o editar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** la plataforma impide guardar sin `Pages__c` (Páginas), también por API. Si vale 0, es negativo o tiene decimales (estos solo pueden llegar por API), impide guardar con «Las páginas deben ser un número entero mayor que 0.» en el campo Páginas. El sistema no redondea nada.
- **Código:** `force-app/main/default/objects/Edition__c/fields/Pages__c.field-meta.xml`; `force-app/main/default/objects/Edition__c/validationRules/Pages_Positive_Integer.validationRule-meta.xml`
- **Desde:** 005-feat-book-edition

## Tipo de edición obligatorio e Idiomas «Castellano» por defecto

- **Tipo:** campo obligatorio y valor por defecto
- **Se dispara:** al crear o editar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** la plataforma impide guardar sin `Edition_Type__c` (Tipo de edición), que no tiene valor por defecto. Si se crea una edición sin `Languages__c` (Idiomas), se guarda con «Castellano» (`Spanish`), el valor por defecto del global value set `Language`, también por API.
- **Código:** `force-app/main/default/objects/Edition__c/fields/Edition_Type__c.field-meta.xml`; `force-app/main/default/objects/Edition__c/fields/Languages__c.field-meta.xml`; `force-app/main/default/globalValueSets/Language.globalValueSet-meta.xml`
- **Desde:** 005-feat-book-edition

## Nº en la colección: solo con colección y número entero mayor que 0

- **Tipo:** validación (`Collection_Number_Requires_Collection`, `Collection_Number_Positive_Integer`)
- **Se dispara:** al crear o editar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** sin colección (`Collection__c`), `Collection_Number__c` (Nº en la colección) tiene que estar vacío: si no, impide guardar con «El nº en la colección solo se puede indicar si la edición pertenece a una colección.». Con colección es opcional; si tiene valor y vale 0, es negativo o tiene decimales (estos solo por API), impide guardar con «El nº en la colección debe ser un número entero mayor que 0.». Las dos reglas nunca coinciden; ambos errores salen en el campo Nº en la colección. No es único y admite saltos (1, 2, 7). El sistema no redondea nada.
- **Código:** `force-app/main/default/objects/Edition__c/validationRules/Collection_Number_Requires_Collection.validationRule-meta.xml`; `force-app/main/default/objects/Edition__c/validationRules/Collection_Number_Positive_Integer.validationRule-meta.xml`
- **Desde:** 005-feat-book-edition

## Al borrar la edición se borran sus Libro-Edición

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** Al borrar una edición se borran con ella todos los registros de `Book_Edition__c` cuyo campo `Edition__c` apunta a ella. Los libros (`Book__c`) no cambian. Si la edición tiene alguna copia, no se puede borrar y sus Libro-Edición tampoco se borran (ver [No se puede borrar si tiene copias](#no-se-puede-borrar-si-tiene-copias)).
- **Código:** `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; ampliado en 006-feat-copy

## Siempre tiene al menos un libro (resumen)

- **Tipo:** restricción de borrado (en `Book_Edition__c`)
- **Se dispara:** al borrar un Libro-Edición de la edición.
- **Hace:** no se puede borrar el último Libro-Edición de una edición, ni uno a uno ni en bloque. El borrado de la edición con sus Libro-Edición en cascada sigue funcionando. Una edición creada con `Skip_Copy_Guard__c` puede quedar sin libros hasta que se le añadan (excepción aceptada). Detalle en [Book_Edition__c — Una edición siempre tiene al menos un libro](Book_Edition__c.md#una-edición-siempre-tiene-al-menos-un-libro).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`)
- **Desde:** 018-feat-home-latest-additions

## Al borrarla, sus libros conservan una edición por defecto (resumen)

- **Tipo:** trigger (before delete, after delete)
- **Se dispara:** al borrar una edición, a mano (si no tiene copias) o sola al quedarse sin copias.
- **Hace:** sus Libro-Edición se borran en cascada sin lanzar su trigger; antes de borrarlos, el sistema anota sus libros y, después, cada libro cuyo vínculo marcado «Por defecto» era el de esta edición pasa la marca al más antiguo de los que le quedan. Un libro que se queda sin vínculos no tiene marca. Si falla, el borrado de la edición (y la operación de la copia que lo provocó) falla con el mensaje de la plataforma. Detalle en [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`)
- **Desde:** 015-feat-book-default-edition

## No se puede borrar si tiene copias

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al intentar borrar una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** si al menos una copia (`Copy__c`) tiene en `Edition__c` esta edición, impide borrarla con «No se puede borrar esta edición porque tiene copias. Bórralas o asígnalas a otra edición antes de borrarla.», como error del registro (no de un campo). Sus Libro-Edición tampoco se borran. Una edición sin copias se borra con normalidad. La restricción de borrado del campo `Copy__c.Edition__c` es solo una red de seguridad. Como la edición se borra sola al quedarse sin copias, ya no se puede quitar las copias y después borrar la edición en dos pasos.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Copy__c/fields/Edition__c.field-meta.xml`
- **Desde:** 006-feat-copy; ampliado en 011-feat-book-edition-service

## Su colección no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Collection__c`)
- **Se dispara:** al intentar borrar la colección a la que apunta el campo `Collection__c` de la edición.
- **Hace:** mientras al menos una edición tenga esa colección, la colección no se puede borrar. Detalle en [Collection__c — No se puede borrar si tiene ediciones](Collection__c.md#no-se-puede-borrar-si-tiene-ediciones).
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 005-feat-book-edition

## Al borrarla o cambiarle la colección se borra la colección si queda vacía (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una edición (a mano o porque se borró sola al quedarse sin copias) o al cambiarle o vaciarle la colección (`Collection__c`).
- **Hace:** si la colección anterior se queda sin ediciones, el sistema la borra, sin aviso. Si no se puede borrar, el borrado o el cambio de la edición falla con el mensaje de la plataforma. Detalle en [Collection__c — Se borra sola al quedarse vacía](Collection__c.md#se-borra-sola-al-quedarse-vacía).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup

## Limitación conocida: restaurar una edición desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar una edición desde la papelera.
- **Hace:** el nombre obligatorio y el ISBN único se comprueban al crear y al editar una edición, no al restaurarla. Si al restaurar una edición otra ya tiene su ISBN, la marca de único de `ISBN__c` impide restaurarla con el error genérico de la plataforma, no con el mensaje propio. Restaurar tampoco recalcula `Name` ni `Normalized_Name__c`; se corrigen al volver a guardar la edición. Restaurar tampoco corrige «Por defecto» de sus libros (ver [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro)).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (sin evento after undelete); `force-app/main/default/objects/Edition__c/fields/ISBN__c.field-meta.xml`
- **Desde:** 005-feat-book-edition; cambia en 012-feat-name-normalization; cambia en 015-feat-book-default-edition

## Solo se crea con el alta de ediciones

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** impide crear la edición con «Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.», como error del registro (no de un campo), salvo que la cree el alta de ediciones o de libros (`BookService`) o que el registro traiga `Skip_Copy_Guard__c` («Saltar control de copia») a verdadero. Ese checkbox es para cargas de datos y tests: el sistema lo vuelve a poner a falso al crear y al editar. Una edición creada con él cuya copia falla después se queda sin copia (excepción aceptada). El botón «Nuevo» sigue visible y, si se usa, el guardado se rechaza con ese mensaje. Editar, borrar o restaurar ediciones sigue igual.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`); `force-app/main/default/objects/Edition__c/fields/Skip_Copy_Guard__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service

## Alta de ediciones (`BookService.createEdition`)

- **Tipo:** servicio Apex
- **Se dispara:** al pulsar «Guardar» en la pantalla «Nuevo libro» con «Añadir una edición con su copia» marcada (a través de `NewBookController.saveBook` → `BookService.createBook`), al pulsar «Guardar» en «Corregir la edición» (a través de `NewBookController.saveEdition` → `BookService.createEdition`), al pulsar «Guardar» en la pantalla «Nueva edición» (botón «Nueva edición» de la home), con los libros elegidos (a través de `NewEditionController.saveEdition` → `BookService.createEdition`), o cuando otro código Apex llama a `BookService.createEdition` o a `BookService.createBook` con edición.
- **Hace:** crea, todo o nada, la edición, un Libro-Edición por cada libro indicado (libros que ya existen) y una copia en la balda indicada. Si falla cualquier parte, no queda nada y devuelve los mensajes de por qué. Sin libros: «Indica al menos un libro para la edición.»; sin balda: «Indica la balda donde está la copia.»; el mismo libro dos veces: «Este libro ya está en esta edición.». Un Id que no existe devuelve el mensaje de la plataforma. Nunca lanza una excepción. Al terminar, todos los libros indicados quedan con «Lo tengo» en true (ver [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo)).
- **Código:** `force-app/main/default/classes/BookService.cls`; `force-app/main/default/classes/NewBookController.cls`; `force-app/main/default/classes/NewEditionController.cls`
- **Desde:** 011-feat-book-edition-service; cambia en 014-feat-book-owned-flag; cambia en 021-feat-new-book-screen; cambia en 022-feat-new-edition-screen

## Portada que falta: «Buscar portadas» y script

- **Tipo:** servicio Apex y script manual
- **Se dispara:** al pulsar «Buscar portadas» en la página de uno de sus libros, o al ejecutar a mano el script `edition-open-library-covers.apex`, que recorre todas las ediciones. Nada lo lanza solo.
- **Hace:** rellena `Cover_URL__c` (URL de portada) en las ediciones con ISBN y sin portada. El botón pregunta primero a Google Books y, si no trae portada, no conoce el ISBN o no contesta, a Open Library; el script solo pregunta a Open Library. No toca las ediciones sin ISBN ni las que ya tenían portada al empezar, ni guarda otro dato; el botón tampoco pisa una portada escrita mientras busca. Si una edición no se puede guardar, las demás sí. Como en cualquier edición, al guardar se recalculan `Name` y `Normalized_Name__c` y se comprueban las validaciones. Los dos dejan de preguntar antes de llegar al límite de llamadas de Salesforce y guardan lo encontrado; se pueden relanzar.
- **Código:** `force-app/main/default/classes/FindCoversController.cls`; `force-app/main/default/classes/OpenLibraryService.cls`; `scripts/apex/edition-open-library-covers.apex`
- **Desde:** 024-feat-open-library-covers

## Se borra sola al quedarse sin copias (resumen)

- **Tipo:** trigger (en `Copy__c`)
- **Se dispara:** al borrar la última copia de la edición o al pasarla a otra edición.
- **Hace:** la edición se borra, y con ella sus Libro-Edición. Detalle en [Copy__c — Al borrar o mover la última copia se borra su edición](Copy__c.md#al-borrar-o-mover-la-última-copia-se-borra-su-edición). Si con eso su colección se queda sin ediciones, también se borra la colección (ver [Al borrarla o cambiarle la colección se borra la colección si queda vacía (resumen)](#al-borrarla-o-cambiarle-la-colección-se-borra-la-colección-si-queda-vacía-resumen)). Sus libros recalculan «Lo tengo» (ver [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo)). Sus libros conservan una edición por defecto (ver [Al borrarla, sus libros conservan una edición por defecto (resumen)](#al-borrarla-sus-libros-conservan-una-edición-por-defecto-resumen)).
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`)
- **Desde:** 011-feat-book-edition-service; cambia en 013-feat-empty-catalog-cleanup; cambia en 014-feat-book-owned-flag; cambia en 015-feat-book-default-edition
