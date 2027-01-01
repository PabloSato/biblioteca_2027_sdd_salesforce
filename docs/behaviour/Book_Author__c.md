# Book_Author__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_Author__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Un autor solo una vez en cada libro

- **Tipo:** unicidad
- **Se dispara:** al crear un Libro-Autor o al cambiarle el autor, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro Libro-Autor ya une el mismo libro con el mismo autor, sea cual sea el rol, con «Este autor ya está en este libro.» en el campo Autor. El mismo autor en libros distintos sí se permite. Cambiar solo el rol no vuelve a comprobarlo. Si una misma carga trae dos veces el mismo par libro–autor, se guarda el primero y se rechaza el siguiente. En cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id del libro, `|` y el Id del autor (18 caracteres cada uno); cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad. Los Libro-Autor que ya existían se rellenaron con una actualización puntual.
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/objects/Book_Author__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 003-feat-book-author; ampliado en 005-feat-book-edition

## Un autor no puede tener dos libros con el mismo título

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear un Libro-Autor o al cambiarle el autor, desde la interfaz o por API/cargas de datos, también entre registros de la misma carga.
- **Hace:** si el autor, salvo VV.AA., ya está en otro libro con la misma combinación de título normalizado (`Book__c.Normalized_Name__c`), subtítulo (`Book__c.Subtitle__c`, comparado con el mismo criterio que el título) y casilla «Cómic» (`Book__c.Is_Comic__c`), impide guardar con un error del registro (no en el campo Autor): «{Autor} ya tiene otro libro con este título: «{Título}».»; si es un cómic, «otro cómic»; si tiene subtítulo, «con este título y subtítulo: «{Título}: {Subtítulo}».». El título y el subtítulo son los del otro libro (si son varios, el primero en orden alfabético). Un libro y un cómic con el mismo título se permiten, y también dos libros con distinto subtítulo o uno con subtítulo y otro sin él. Si una misma carga vincula el autor a dos libros con la misma combinación, se guarda el primero y se rechaza el siguiente. No se comprueba un Libro-Autor ya rechazado por «Este autor ya está en este libro.». Los vínculos de VV.AA., incluidos los que crean «Sustituir VV.AA.», «Borrar el último autor» y «Saltar control de autor», no cuentan. En el alta de libros, un fallo por esta regla deshace el alta entera (ver [Book__c — Alta de libros](Book__c.md#alta-de-libros-bookservicecreatebook)). Al cambiar el título, el subtítulo o la casilla «Cómic» de un libro, la misma regla se comprueba en el libro (ver [Book__c — Un autor no puede tener dos libros con el mismo título](Book__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 012-feat-name-normalization; cambia en 028-feat-refine-duplicate-titles

## Rol obligatorio, «Autor» por defecto y solo valores de la lista

- **Tipo:** campo obligatorio con valor por defecto (lista restringida)
- **Se dispara:** al crear o editar un Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea sin `Role__c`, se guarda con «Autor» (`Author`), también por API. La plataforma impide guardarlo con el campo vacío o con un valor distinto de `Author`, `Illustrator` o `AuthorAndIllustrator`.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Role__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## El libro no se puede cambiar

- **Tipo:** restricción de edición (master-detail no reasignable)
- **Se dispara:** al editar un Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** el campo `Book__c` no se puede cambiar después de crear el registro; para corregirlo hay que borrar el Libro-Autor y crearlo en el libro correcto. El autor y el rol sí se pueden cambiar.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## Se borra al borrar su libro (resumen)

- **Tipo:** borrado en cascada (en `Book__c`)
- **Se dispara:** al borrar el libro al que apunta el campo `Book__c`.
- **Hace:** todos los Libro-Autor de ese libro se borran con él; los autores no cambian. Detalle en [Book__c — Al borrar el libro se borran sus Libro-Autor](Book__c.md#al-borrar-el-libro-se-borran-sus-libro-autor). Si el libro tiene algún Libro-Edición, el libro no se puede borrar y sus Libro-Autor se quedan (ver [Book__c — No se puede borrar si tiene ediciones](Book__c.md#no-se-puede-borrar-si-tiene-ediciones)). Este borrado no aplica las reglas del último autor (ver [Borrar el último autor de un libro](#borrar-el-último-autor-de-un-libro)).
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author; ampliado en 005-feat-book-edition; ampliado en 011-feat-book-edition-service

## Su autor no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Author__c`)
- **Se dispara:** al intentar borrar el autor al que apunta el campo `Author__c`.
- **Hace:** mientras al menos un Libro-Autor tenga ese autor, el autor no se puede borrar. Detalle en [Author__c — No se puede borrar si participa en algún libro](Author__c.md#no-se-puede-borrar-si-participa-en-algún-libro).
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 003-feat-book-author

## Sustituir VV.AA. al crear un Libro-Autor

- **Tipo:** trigger (before insert/update, after insert)
- **Se dispara:** al crear un Libro-Autor con `Replace_Default_Author__c` («Sustituir VV.AA.») a verdadero, desde la interfaz o por API/cargas de datos.
- **Hace:** borra el Libro-Autor de VV.AA. de ese libro, y el nuevo queda en su lugar. Sin el checkbox, el nuevo autor se suma a VV.AA. (caso antología). Si el libro no tiene VV.AA., o el nuevo autor es el propio VV.AA., no hace nada y se guarda sin error. Si el nuevo Libro-Autor no se guarda (autor repetido, rol no válido…), VV.AA. se queda. Varios en la misma carga para el mismo libro quitan VV.AA. una sola vez. El checkbox no está en el formato de página; el sistema lo vuelve a poner a falso al crear y al editar (al editar no hace nada más).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/objects/Book_Author__c/fields/Replace_Default_Author__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service

## Borrar el último autor de un libro

- **Tipo:** trigger (before delete, after delete)
- **Se dispara:** al borrar Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** un libro siempre tiene al menos un autor. Si se borra el último Libro-Autor de un libro y es de un autor real, se borra y el sistema crea un Libro-Autor con VV.AA. (rol «Autor»). Si el único que le queda es el de VV.AA., el borrado se impide con «Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.». Si VV.AA. no existe (ningún autor con código `VVAA`), el borrado del último autor se impide con «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.». Ambos son errores del registro. Si se borran a la vez varios del mismo libro y lo dejarían sin autores: si todos son autores reales, se borran y se crea un solo VV.AA.; si entre ellos está VV.AA., solo se rechaza el de VV.AA. y los demás se borran. Al borrar el libro, sus Libro-Autor se borran en cascada sin aplicar nada de esto.
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service

## VV.AA. al crear un libro (resumen)

- **Tipo:** trigger y servicio (en `Book__c`)
- **Se dispara:** al crear un libro con «Saltar control de autor» o con el alta de libros sin ningún autor guardado.
- **Hace:** se crea un Libro-Autor con VV.AA. y rol «Autor». Detalle en [Book__c — VV.AA. como autor al crear con «Saltar control de autor»](Book__c.md#vvaa-como-autor-al-crear-con-saltar-control-de-autor) y [Book__c — Alta de libros](Book__c.md#alta-de-libros-bookservicecreatebook).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/classes/BookService.cls`
- **Desde:** 011-feat-book-edition-service
