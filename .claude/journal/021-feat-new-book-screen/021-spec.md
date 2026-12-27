# Spec — 021 feat/new-book-screen

Status: Approved

## Goal (the destination)

Dar de alta desde la propia app un libro, o un libro con una edición y su copia, en una
pantalla propia «Nuevo libro» que se abre con el botón «Nuevo libro» de la home, sin pasar
por los formularios estándar de Salesforce.

## In scope

- Habilitar el botón «Nuevo libro» de la tarjeta «Añadir» de la home, que hoy está
  deshabilitado.
- Una pantalla nueva, «Nuevo libro», según el diseño de referencia, con relleno desde
  Google Books, creación al vuelo de registros auxiliares, comprobaciones antes de guardar,
  resultado «Guardado a medias» y «Corregir la edición».
- Solo para usuarios con el permission set `LibraryManager`.

## Out of scope

- El botón «Nueva edición» de la home (edición de un libro ya existente) sigue
  deshabilitado; irá en otra rama.
- Acceso para `LibraryReader`.
- Editar libros o ediciones existentes desde esta pantalla.
- Limpiar automáticamente lo creado al vuelo y no usado (ver limitación conocida).
- Usar las categorías de Google Books para las etiquetas.

## Design reference

- `example/Nuevo libro@2x.png` (imagen) y `example/Nuevo libro-html/Main.dc.html` (maqueta
  interactiva), en esta misma carpeta del journal. Los valores visuales (colores, tamaños,
  espaciados, radios, disposición) se replican de la maqueta. Los valores de ejemplo de la
  maqueta (opciones de listas, autores, sagas, ubicaciones) son ilustrativos: los reales
  salen de la org.
- Disposición: título «Nuevo libro»; tarjeta superior «Rellenar con el ISBN (Google
  Books)» con botón «Buscar»; a la izquierda, tarjetas «Libro» y «Autores»; a la derecha,
  tarjeta «Edición y copia» con la casilla «Añadir una edición con su copia»; abajo, barra
  con mensaje de estado y botones «Cancelar» y «Guardar».

## Requirements — observable behaviour

### Apertura

- Al pulsar «Nuevo libro» en la home se abre la pantalla «Nuevo libro» (pantalla nueva,
  no un modal), en la misma pestaña del navegador y dentro de la app Biblioteca.
- La pantalla no aparece como pestaña en la barra de navegación de la app: solo se llega
  desde el botón de la home.
- La pantalla siempre se abre vacía (con los valores iniciales que fija esta spec); no
  recuerda lo que se dejó a medias en una visita anterior.

### Libro

- «Título \*» (`Name`), «Subtítulo» (`Subtitle__c`) y «Sinopsis» (`Synopsis__c`, área de
  texto) empiezan vacíos. El título es obligatorio (ver comprobaciones); el formato título
  lo aplica la org al guardar.

### Listas de valores

- Estado de lectura (`Reading_Status__c`), Etiquetas (`Tags__c`), Tipo de edición
  (`Edition_Type__c`) e Idiomas (`Languages__c`) muestran siempre los valores activos de la
  org, con su etiqueta y en el orden de la metadata, sin reordenar. Un valor añadido a la
  metadata aparece en la pantalla sin cambiarla. Los valores de la maqueta no cuentan.
- Valores iniciales: Estado de lectura «Pendiente» (`Pending`); Idiomas con «Español»
  (`Spanish`) en Seleccionados; Etiquetas sin ninguna seleccionada.
- La casilla de `Is_Comic__c` se rotula «Es cómic» y empieza desmarcada.

### Selectores dobles (Etiquetas e Idiomas)

- Cada uno tiene dos listas, «Disponibles» y «Seleccionadas» (en Idiomas,
  «Seleccionados»), y entre ellas los botones ▶ y ◀.
- Pulsar un valor lo marca (fondo azul claro); pulsarlo otra vez lo desmarca. Se pueden
  marcar varios a la vez, en una lista o en las dos.
- ▶ pasa a la lista de seleccionados todos los marcados de «Disponibles»; ◀ devuelve a
  «Disponibles» todos los marcados de la lista de seleccionados. Tras mover no queda nada
  marcado. Sin nada marcado en la lista de origen, el botón no hace nada.
- Las dos listas siguen siempre el orden de la metadata: un valor que vuelve a una lista
  recupera su posición.
- Sin límites: se puede seleccionar todo o nada, también en Idiomas. Una edición guardada
  sin idiomas queda con «Español», el valor por defecto de la org.

### Saga, nº en la saga y universo

- «Saga»: desplegable con «Sin saga» (opción inicial) y todas las sagas de la org, por
  orden alfabético de nombre, con botón «Nueva» al lado.
- «Nº en la saga» (`Saga_Number__c`): deshabilitado y vacío mientras no hay saga. Al
  elegir una saga se habilita y su etiqueta pasa a «Nº en la saga \*». Admite el 0 y
  decimales, hasta 2. Al volver a «Sin saga» el número se vacía y se deshabilita.
- Sin saga se ve «Universo propio» (`Universe__c`): desplegable con «Sin universo» (opción
  inicial) y todos los universos de la org, por orden alfabético de nombre, con botón
  «Nuevo» al lado.
- Con saga, «Universo propio» no se ve; en su lugar sale «Universo (el de la saga)», de
  solo lectura, con el nombre del universo de la saga elegida o «La saga no tiene
  universo».
- Al elegir una saga, el universo propio elegido se vacía. Al volver a «Sin saga»,
  «Universo propio» aparece vacío (no recupera el valor anterior).

### Autores

- Al abrir hay una fila vacía: autor en «Elige un autor» y rol «Autor» (`Author`).
- Cada fila tiene: desplegable de autor; desplegable de rol; botón «Nuevo»; botón
  «Quitar».
  - Autor: «Elige un autor» (opción inicial); después VV.AA. (el autor con `Code__c` =
    `VVAA`) en primer lugar; después el resto de autores de la org por orden alfabético
    de nombre.
  - Rol (`Book_Author__c.Role__c`): los valores de la org en el orden de la metadata
    (Autor, Ilustrador, Autor e Ilustrador).
  - «Nuevo» crea un autor y lo deja elegido en esa fila.
  - «Quitar» elimina la fila.
- «Añadir autor» añade una fila vacía al final, sin límite de filas.
- Sin ninguna fila se muestra «Sin autores, el libro se guarda con VV.AA.».
- Al guardar:
  - Las filas en «Elige un autor» se ignoran. Si no queda ninguna fila con autor, el libro
    se guarda con VV.AA. (rol «Autor»), como ya hace el alta.
  - Si el mismo autor está en dos o más filas, no se guarda nada y se avisa en pantalla
    (ver «Guardar: comprobaciones de la pantalla»).
  - VV.AA. elegido junto a autores reales se guarda tal cual: el libro queda con todos
    ellos (caso antología).
  - Los autores se vinculan en el orden de las filas.

### Edición y copia

- La casilla «Añadir una edición con su copia» empieza marcada.
- Desmarcada: los campos de edición y de ubicación de la copia no se ven y se muestra «Se
  guardará solo el libro, sin ejemplar.». Al guardar solo se crean el libro y sus autores,
  y esos campos no se validan.
- Al volver a marcarla, los campos reaparecen con lo que tenían: ocultarlos no los vacía.
- «Nombre de la edición \*» empieza vacío y es obligatorio. No se copia del título del
  libro; solo lo rellena el usuario o la búsqueda en Google Books.
- «URL de portada» (`Cover_URL__c`) es opcional y se guarda tal cual; la pantalla no
  comprueba su formato (solo aplica lo que ya valide la org).
- La vista previa de portada, a la izquierda del nombre de la edición, muestra la imagen de
  la URL en cuanto se escribe o la rellena Google Books. Sin URL, o si la imagen no carga,
  es un recuadro gris con «Sin portada». Una URL que no carga no impide guardar.
- «ISBN» (`ISBN__c`) es opcional. Al guardar, la pantalla quita guiones y espacios de lo
  escrito («978-84-376-0494-7» → «9788437604947»). Formato (10 o 13) y unicidad los
  decide la org con sus mensajes actuales. Una «x» minúscula no se convierte.
- «Páginas \*» (`Pages__c`) es obligatorio: número entero mayor que 0, comprobado por la
  pantalla antes de guardar.
- «Tipo de edición \*» (`Edition_Type__c`) es obligatorio: desplegable con «Elige un
  tipo» (opción inicial) y los valores de la org.
- «Colección» (`Collection__c`): desplegable con «Sin colección» (opción inicial) y todas
  las colecciones de la org por orden alfabético de nombre, con botón «Nueva» al lado.
- «Nº en la colección» (`Collection_Number__c`): deshabilitado y vacío sin colección. Con
  colección se habilita y es opcional (sin asterisco); si tiene valor, debe ser un número
  entero mayor que 0. Al volver a «Sin colección» se vacía y se deshabilita.

### Ubicación de la copia

- Bloque «Ubicación de la copia», separado por una línea dentro de la tarjeta, con cuatro
  desplegables en cascada, todos obligatorios: «Casa \*» (`House__c`), «Habitación \*»
  (`Room__c`), «Estantería \*» (`Bookcase__c`) y «Balda \*» (`Shelf__c`), cada uno con
  su botón «Nueva». La copia se guarda en la balda elegida.
- Al abrir solo Casa está habilitada, con «Elige una casa». Habitación, Estantería y Balda,
  y sus botones «Nueva», están deshabilitados, con «Elige antes la casa», «Elige antes la
  habitación» y «Elige antes la estantería».
- Al elegir un nivel se habilita el siguiente, que muestra solo los hijos del elegido por
  orden alfabético de nombre, con opción inicial «Elige una habitación», «Elige una
  estantería» o «Elige una balda». Nunca se elige nada automáticamente, aunque haya una
  sola opción.
- Cambiar un nivel vacía los inferiores; devolverlo a su opción «Elige…» los vuelve a
  deshabilitar.
- Para guardar basta con una balda elegida.

### Crear al vuelo («Nuevo» / «Nueva»)

- Los botones «Nuevo»/«Nueva» de autor (`Author__c`), saga (`Saga__c`), universo
  (`Universe__c`), colección (`Collection__c`), casa, habitación, estantería y balda abren
  un diálogo modal sobre la pantalla con:
  - Título: «Nuevo autor», «Nueva saga», «Nuevo universo», «Nueva colección», «Nueva
    casa», «Nueva habitación», «Nueva estantería» o «Nueva balda».
  - Solo en habitación, estantería y balda: la línea «En: » con la ruta de lo ya elegido,
    separada por « › » (p. ej. «En: Casa › Salón › Estantería 1»). El registro se crea
    dentro del nivel elegido encima.
  - Campo «Nombre \*», vacío; en el autor, rellenado con el nombre que propone Google
    Books cuando se abre desde una fila con propuesta (ver Google Books).
  - Solo en la saga: desplegable opcional «Universo», con «Sin universo» (opción inicial)
    y los universos de la org por orden alfabético; no permite crear universos.
  - El texto «Se crea ahora y se queda aunque canceles el libro.».
  - Botones «Cancelar» y «Crear».
- «Crear» guarda el registro en la org en ese momento. Si sale bien, el diálogo se cierra,
  el nuevo valor aparece en su desplegable en su posición alfabética y queda elegido (en el
  autor, en la fila desde la que se abrió). En ubicación, los niveles inferiores se vacían
  y se habilita el siguiente. Al crear una saga, el universo propio se vacía como al
  elegir cualquier saga.
- Si falla, el diálogo sigue abierto y muestra el mensaje de la org en el campo «Nombre»
  (p. ej. «Ya existe una saga con ese nombre.», «El nombre es obligatorio.»).
- «Cancelar» o la tecla Escape cierran el diálogo sin crear nada.
- El nombre se muestra como lo guarda la org (formato título).
- Al autor solo se le pide el nombre.
- Limitación conocida (aceptada por el owner): lo creado al vuelo y no usado (porque se
  eligió otro valor, se canceló la pantalla, se desmarcó la edición o se cerró la pestaña)
  se queda en la org. Las sagas, universos y colecciones así creados quedan vacíos y no se
  borran solos, porque la limpieza de vacíos solo actúa cuando un libro o una edición los
  dejan. Aparecen en los desplegables en adelante y se pueden usar o borrar a mano.

### Google Books

- Tarjeta superior: campo «Rellenar con el ISBN (Google Books)», vacío al abrir, y botón
  «Buscar». La búsqueda usa la consulta de ISBN existente (`GoogleBooksService`).
- Si Google devuelve varios resultados se usa el primero.
- Pulsar «Buscar» o Intro en el campo lanza la búsqueda. Mientras busca, el botón está
  deshabilitado y dice «Buscando…». El ISBN no se valida antes de buscar.
- Mensajes, debajo del campo, en la tarjeta (cada uno sustituye al anterior y se queda
  hasta la siguiente búsqueda):
  - Campo vacío o solo espacios: no se llama a Google; caja naranja clara con «Escribe un
    ISBN para buscar.».
  - Encontrado: se rellena la pantalla; caja azul clara con «Datos rellenados. Revísalos:
    no se guarda nada hasta que pulses «Guardar».».
  - No encontrado: no cambia nada; caja naranja clara con «Google Books no conoce este
    ISBN. Rellena el libro a mano.».
  - Error (sin respuesta, error de Google o respuesta no válida): no cambia nada; caja
    naranja clara con «Google Books no responde. Puedes intentarlo otra vez o rellenar el
    libro a mano.».
- Qué rellena (lo que Google trae sustituye lo que hubiera en ese campo; lo que no trae
  deja el campo como estaba):
  - Título de Google → «Título» y «Nombre de la edición».
  - Subtítulo → «Subtítulo».
  - Descripción → «Sinopsis», como texto plano (sin etiquetas HTML).
  - Autores → filas de «Autores» (ver más abajo).
  - Número de páginas → «Páginas».
  - Imagen de portada → «URL de portada», siempre con `https://`.
  - El ISBN buscado, sin guiones ni espacios → «ISBN» de la edición.
  - Idioma → «Idiomas», sustituyendo la selección, solo si es uno de la org: `es` →
    Español, `en` → Inglés, `fr` → Francés, `la` → Latín, `pt` → Portugués. Cualquier
    otro idioma, o ninguno, deja «Idiomas» como estaba.
- Autores de Google: si Google trae al menos uno, todas las filas de «Autores» se
  sustituyen por una fila por autor de Google, en su orden y con rol «Autor»; si no trae
  ninguno, las filas no cambian.
  - Cada nombre se busca entre los autores de la org sin distinguir mayúsculas, tildes ni
    espacios de los extremos (como la regla de nombre único): primero por nombre; si no hay
    ninguno, por alias, solo si exactamente un autor tiene ese alias. Si se encuentra,
    queda elegido en su fila. El nombre de Google no se reordena.
  - Si no se encuentra, la fila queda en «Elige un autor» y debajo, en naranja: «Google
    propone «{nombre}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige
    otro.». «Nuevo» en esa fila abre el diálogo con ese nombre escrito. El aviso desaparece
    al elegir o crear un autor en esa fila.
  - Al guardar, una fila con aviso y sin autor elegido se ignora como cualquier fila vacía.
- Las categorías de Google no se usan.
- Al rellenar se marca la casilla «Añadir una edición con su copia».
- Nunca toca: Estado de lectura, Es cómic, Etiquetas, Saga, Nº en la saga, Universo propio,
  Tipo de edición, Colección, Nº en la colección ni Ubicación de la copia.

### Guardar: comprobaciones de la pantalla

- Al pulsar «Guardar», antes de enviar nada a la org, la pantalla comprueba, en este
  orden:
  1. Título (vacío o solo espacios = falta).
  2. Con saga: Nº en la saga (vacío = falta; negativo = error de formato).
  3. Solo con la casilla de edición marcada: Nombre de la edición (vacío o solo espacios
     = falta), Páginas (vacío = falta; no entero mayor que 0 = error de formato), Tipo de
     edición (sin elegir = falta), Nº en la colección (con valor y no entero mayor que 0
     = error de formato), Ubicación de la copia (sin balda = falta).
  4. Autores: cada autor elegido en más de una fila = error.
- Si algo falla no se envía nada. La barra inferior muestra en rojo (`#a3211b`): primero
  «Falta: » con los que falten, en minúsculas, separados por «, », en este orden y
  terminado en punto: título, nº en la saga, nombre de la edición, páginas, tipo de
  edición, ubicación de la copia (p. ej. «Falta: título, páginas.»); detrás, una frase por
  cada error de formato o de autor repetido, en el orden de la lista de arriba.
- Mensajes de formato y repetición (los de la org donde existen):
  - Nº en la saga negativo: «El número en la saga no puede ser negativo.».
  - Páginas: «Las páginas deben ser un número entero mayor que 0.».
  - Nº en la colección: «El nº en la colección debe ser un número entero mayor que 0.».
  - Autor repetido: «{Autor} está en más de una fila de Autores.», una vez por autor.
- Además, cada campo con error tiene borde rojo (`#a3211b`) y debajo su mensaje en rojo:
  «Falta el título.», «Falta el nº en la saga.», «Falta el nombre de la edición.»,
  «Faltan las páginas.», «Falta el tipo de edición.», «Falta la ubicación de la copia.», o
  el mensaje de formato o de autor repetido de ese campo.
  - Autor repetido: se marca el desplegable de autor de todas las filas con ese autor.
  - Ubicación: se marca el primer nivel sin elegir (Casa, Habitación, Estantería o Balda).
- La marca de un campo desaparece en cuanto el usuario lo cambia (en autor repetido, la
  de todas sus filas cuando cambia cualquiera de ellas). El mensaje de la barra se queda
  hasta el siguiente «Guardar».
- La pantalla no comprueba formato ni unicidad del ISBN, número repetido en la saga ni
  título repetido para el mismo autor: los dice la org al guardar.

### Guardar: mientras guarda

- En el alta y en «Corregir la edición»: mientras guarda, «Guardar» está deshabilitado y
  dice «Guardando…»; «Cancelar», «Buscar» (si se ve) y todos los «Nuevo»/«Nueva» también
  están deshabilitados. Los campos no se bloquean.
- Un segundo «Guardar» no es posible mientras dura: un doble clic no crea el libro dos
  veces.
- Al terminar, según el resultado (ver abajo), los botones vuelven a su estado.

### Guardar: resultado

- Todo creado (libro, todos los autores elegidos y, si se pidió, edición y copia): se abre
  la ficha del libro.
- El libro no se crea (falla el propio libro, o algún autor choca por «ya tiene otro libro
  con este título», que deshace el alta entera): la pantalla sigue con todo lo escrito y la
  barra inferior muestra en rojo los mensajes de la org, una frase por mensaje.
- El libro se crea pero falla algún autor o la edición con su copia: el formulario se
  sustituye, en la misma pantalla, por el resultado «Guardado a medias» (diseño de
  referencia `example/Guardado a medias@2x.png`):
  - Título: «{Título}» se ha guardado, pero no entero (con el título entre comillas angulares) y el
    título tal como lo guardó la org.
  - Tarjeta «Guardado»: «Libro: {título}»; una línea «Autor: {nombre}» por cada autor
    vinculado, en el orden de las filas; si no se vinculó ninguno y el sistema puso VV.AA.,
    «Autor: VV.AA.».
  - Tarjeta con borde y título rojos «No se ha guardado»: un bloque por cada autor que
    falló, en el orden de las filas, con «Autor: {nombre}» en negrita, el mensaje de la org
    y «Puedes añadirlo desde la ficha del libro.»; después, si falló la edición, un bloque
    «Edición y copia» en negrita con el mensaje o mensajes de la org (uno por línea), «No
    se ha creado ni la edición ni la copia. Lo que escribiste se conserva.» y el botón
    «Corregir la edición». Los bloques se separan con una línea fina.
  - Botón principal «Ir al libro», abajo a la derecha: abre la ficha del libro.
  - No hay «Cancelar». Salir por la barra de navegación deja el libro creado y pierde lo no
    guardado.

### Corregir la edición

- «Corregir la edición» vuelve al formulario mostrando solo la tarjeta «Edición y copia»,
  con todos sus valores tal como estaban (nombre, URL de portada, ISBN, páginas, tipo,
  idiomas, colección, nº en la colección y ubicación).
  - Sin la casilla «Añadir una edición con su copia»: aquí siempre se crea la edición.
  - Sin las tarjetas de Google Books, Libro y Autores; en su lugar, arriba, la línea
    «Libro: {título} (ya guardado)».
  - Título de la pantalla: Edición de «{Título}» (título entre comillas angulares).
  - Los botones «Nueva» de colección y ubicación funcionan igual que en el alta.
- «Guardar» aplica las comprobaciones de la edición de «Guardar: comprobaciones de la
  pantalla» (con su «Falta: …» y campos en rojo) y después crea, todo o nada, la edición,
  su Libro-Edición con ese libro y la copia en la balda elegida.
  - Si sale bien, se abre la ficha del libro.
  - Si la org lo rechaza, no queda nada de la edición; sigue el formulario con los mensajes
    de la org en rojo en la barra, y se puede corregir y reintentar sin límite.
- «Cancelar» abre la ficha del libro, sin crear la edición.

### Salida

- «Cancelar» vuelve a la home sin pedir confirmación, aunque haya datos escritos, y no
  guarda nada del libro. Lo creado al vuelo con los botones «Nuevo»/«Nueva» se queda en la
  org.
- Tras guardar con éxito se abre la ficha del libro recién creado.

## Constraints

- Los libros y las ediciones solo se pueden crear con el alta de libros/ediciones
  (`BookService`); el «Nuevo» estándar se rechaza. La pantalla crea a través de ese alta.
- Una edición siempre se crea con su primera copia en una balda.
- Alta desde la pantalla: si el libro se crea, se conserva aunque fallen autores o la
  edición (comportamiento actual de `BookService.createBook`); «Corregir la edición» crea
  la edición todo o nada (comportamiento actual de `BookService.createEdition`).
- Google Books se consulta con el servicio existente `GoogleBooksService`, que devuelve la
  respuesta de Google sin adaptar; la interpretación es de esta feature.
- Acceso: solo `LibraryManager`.
- Mensajes al usuario en castellano, no técnicos.

## Impact on existing behaviour

Análisis parcial: la metadata no muestra todo lo que depende de esto.

- Book__c — «Solo se crea con el alta de libros» → la pantalla crea mediante
  `BookService.createBook`, nunca directamente.
- Book__c — «Alta de libros (`BookService.createBook`)» → es el alta que usa la pantalla;
  sus resultados (libro, autores fallidos, VV.AA., edición) alimentan «Guardar:
  resultado». Su documentación dice «en esta versión no hay pantalla que lo llame»: hay
  que actualizarla.
- Book__c — formato título y normalizado, estado de lectura por defecto, reglas de saga,
  número y universo, número único en la saga → los aplica la org al guardar; sus mensajes
  salen en la barra.
- Book__c / Book_Author__c — «Un autor no puede tener dos libros con el mismo título» →
  deshace el alta entera; la pantalla se queda en el formulario con el mensaje.
- Book_Author__c — «Un autor solo una vez en cada libro» → la pantalla lo evita antes con
  su comprobación de autor repetido.
- Book__c — VV.AA. cuando no se guarda ningún autor; Book_Author__c — rol por defecto →
  reflejado en la tarjeta «Guardado».
- Edition__c — «Solo se crea con el alta de ediciones», «Alta de ediciones
  (`BookService.createEdition`)» → usado por «Corregir la edición». Su documentación dice
  que no hay pantalla que lo llame: hay que actualizarla.
- Edition__c — formato y unicidad del ISBN, páginas, tipo obligatorio, idiomas «Español»
  por defecto, reglas de nº en la colección → la pantalla repite páginas, tipo y nº en la
  colección con los mismos mensajes; el ISBN lo valida la org.
- Book__c — «Lo tengo» y Book_Edition__c — edición por defecto → se recalculan solos al
  crear la edición; nada que hacer en la pantalla.
- Author__c, Saga__c, Universe__c, Collection__c, House__c, Room__c, Bookcase__c,
  Shelf__c — nombre en formato título y nombre único (en habitación, estantería y balda,
  dentro de su padre) → mensajes mostrados en los diálogos de crear al vuelo.
- Saga__c, Universe__c, Collection__c — «Se borra sola al quedarse vacía» → no aplica a
  lo creado al vuelo y no usado (limitación conocida aceptada).
- Home (tarjeta «Añadir») — el botón «Nuevo libro» pasa de deshabilitado a abrir la
  pantalla; «Nueva edición» y «Nueva copia» no cambian.

## Acceptance (feature-level)

- Desde la home, «Nuevo libro» abre la pantalla vacía con los valores iniciales de esta
  spec.
- Se puede crear un libro solo, o un libro con edición y copia, y al terminar se abre su
  ficha.
- La búsqueda en Google Books rellena los campos de la tabla y propone autores, con los
  mensajes de cada caso.
- Los diálogos «Nuevo»/«Nueva» crean el registro y lo dejan elegido, o muestran el mensaje
  de la org.
- Las comprobaciones antes de guardar muestran el «Falta: …», los errores de formato y
  marcan en rojo los campos.
- Si el libro se crea pero falla algo, sale «Guardado a medias» y «Corregir la edición»
  permite crear la edición pendiente.
- La documentación de comportamiento de `Book__c` y `Edition__c` refleja que el alta ya
  tiene pantalla.
- Tests Jest de la pantalla y de la home cubren este comportamiento.

## Open questions
