# Spec — 022 feat/new-edition-screen

Status: Approved

## Goal (the destination)

Dar de alta desde la propia app una edición nueva de uno o varios libros que ya existen,
con su primera copia, en una pantalla propia «Nueva edición», hermana de «Nuevo libro», sin
pasar por los formularios estándar de Salesforce.

## In scope

- Habilitar el botón «Nueva edición» de la tarjeta «Añadir» de la home, que hoy está
  deshabilitado.
- Una pantalla nueva, «Nueva edición», según el diseño de referencia.
- Solo para usuarios con el permission set `LibraryManager`.

## Out of scope

- Abrir la pantalla desde la ficha de un libro con ese libro ya elegido.
- Acceso para `LibraryReader`.
- Crear libros desde esta pantalla.
- Buscar libros por saga, universo o colección.
- Limpiar automáticamente lo creado al vuelo y no usado (ver limitación conocida).
- Rellenar Idiomas desde Google Books.

## Design reference

- `example/Nueva edición@2x.png` (estado inicial), `example/Error al guardar@2x.png`
  (resultado con error) y `example/Nueva edición-html/Main.dc.html` (maqueta interactiva),
  en esta misma carpeta del journal. Los valores visuales (colores, tamaños, espaciados,
  radios, disposición) se replican de la maqueta. Los valores de ejemplo de la maqueta
  (libros, idiomas, colecciones, ubicaciones) son ilustrativos: los reales salen de la org.
- Disposición: título «Nueva edición»; tarjeta superior «Rellenar con el ISBN (Google
  Books)» con botón «Buscar»; a la izquierda, tarjeta «Libros que contiene \*»; a la
  derecha, tarjeta «Edición y copia» (sin casilla «Añadir una edición con su copia»);
  debajo, cuando falla el guardado, tarjeta roja «No se ha guardado nada»; abajo, barra con
  mensaje de estado y botones «Cancelar» y «Guardar».

## Requirements — observable behaviour

### Apertura

- Al pulsar «Nueva edición» en la tarjeta «Añadir» de la home (hoy deshabilitado) se abre
  la pantalla «Nueva edición» (pantalla nueva, no un modal), en la misma pestaña del
  navegador y dentro de la app Biblioteca.
- La pantalla no aparece como pestaña en la barra de navegación de la app: solo se llega
  desde el botón de la home.
- La pantalla siempre se abre vacía (con los valores iniciales que fija esta spec), sin
  ningún libro elegido en «Libros que contiene»; no recuerda lo que se dejó a medias en una
  visita anterior.
- Solo la usan los usuarios con el permission set `LibraryManager`.

### Libros que contiene

- Tarjeta «Libros que contiene \*» con el campo «Buscar por título o autor», vacío al abrir.
- Búsqueda:
  - Sin botón: se lanza 300 ms después de la última tecla.
  - El texto se trata como en el buscador de libros de la home: no distingue mayúsculas,
    tildes ni diéresis (la `ñ` se conserva), quita el artículo inicial y descarta cada
    palabra de menos de 2 caracteres. Sin ninguna palabra válida no se busca y no hay
    lista de resultados.
  - Un libro coincide si cada palabra aparece en su título o en el nombre o alias de
    alguno de sus autores. No busca por saga, universo ni colección.
- Resultados, en una lista debajo del campo:
  - Hasta 10 libros, por orden de título normalizado (a igualdad, título; a igualdad,
    fecha de creación).
  - Cada fila: el título en negrita y, debajo, sus autores por orden alfabético de nombre,
    separados por «, » (VV.AA. se muestra tal cual).
  - Los libros ya elegidos no aparecen.
  - Con más de 10 coincidencias, debajo de la lista y en gris: «Hay más libros: escribe más
    para afinar.».
  - Sin coincidencias: «Ningún libro coincide. Si no lo tienes dado de alta, créalo desde
    «Nuevo libro».» (texto, no enlace).
  - Si la búsqueda falla: «No se ha podido buscar. Inténtalo otra vez.».
- Al pulsar un resultado, el libro se añade al final de los elegidos, el campo se vacía y
  la lista de resultados desaparece.
- Elegidos: en el orden en que se eligieron, cada uno con su título en negrita, sus
  autores debajo (mismo formato que en los resultados) y el botón «Quitar», que lo saca de
  la lista. Sin límite de libros (antologías).
- Sin ningún libro elegido se muestra «Busca y elige al menos un libro. Una antología
  puede llevar varios.».
- Desde esta pantalla no se pueden crear libros.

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
  - Encontrado: se rellena la pantalla; caja azul clara con «Datos rellenados. Revísalos y
    elige el libro: no se guarda nada hasta que pulses «Guardar».».
  - No encontrado: no cambia nada; caja naranja clara con «Google Books no conoce este
    ISBN. Rellena la edición a mano.».
  - Error (sin respuesta, error de Google o respuesta no válida): no cambia nada; caja
    naranja clara con «Google Books no responde. Puedes intentarlo otra vez o rellenar la
    edición a mano.».
- Qué rellena (lo que Google trae sustituye lo que hubiera en ese campo; lo que no trae
  deja el campo como estaba):
  - Título de Google → «Nombre de la edición».
  - Número de páginas → «Páginas».
  - Imagen de portada → «URL de portada», siempre con `https://`.
  - El ISBN buscado, sin guiones ni espacios → «ISBN».
- Propuesta de libro: solo si no hay ningún libro elegido, el título de Google se escribe
  en «Buscar por título o autor» y se lanza esa búsqueda (ver «Libros que contiene»).
  Nunca se elige un libro automáticamente. Con algún libro elegido, el campo de búsqueda
  no cambia.
- Nunca toca: los libros elegidos, Tipo de edición, Idiomas (aunque Google traiga
  idioma: se elige a mano), Colección, Nº en la colección ni Ubicación de la copia.

### Edición y copia

- Tarjeta «Edición y copia», sin casilla «Añadir una edición con su copia»: la edición y
  su copia se crean siempre.
- «Nombre de la edición \*» (`Name`) empieza vacío y es obligatorio. Solo lo rellena el
  usuario o la búsqueda en Google Books.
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

### Listas de valores

- Tipo de edición (`Edition_Type__c`) e Idiomas (`Languages__c`) muestran siempre los
  valores activos de la org, con su etiqueta y en el orden de la metadata, sin reordenar.
  Un valor añadido a la metadata aparece en la pantalla sin cambiarla. Los valores de la
  maqueta no cuentan.
- Valor inicial de Idiomas: «Español» (`Spanish`) en Seleccionados.

### Selector doble de Idiomas

- Dos listas, «Disponibles» y «Seleccionados», y entre ellas los botones ▶ y ◀.
- Pulsar un valor lo marca (fondo azul claro); pulsarlo otra vez lo desmarca. Se pueden
  marcar varios a la vez, en una lista o en las dos.
- ▶ pasa a «Seleccionados» todos los marcados de «Disponibles»; ◀ devuelve a «Disponibles»
  todos los marcados de «Seleccionados». Tras mover no queda nada marcado. Sin nada marcado
  en la lista de origen, el botón no hace nada.
- Las dos listas siguen siempre el orden de la metadata: un valor que vuelve a una lista
  recupera su posición.
- Sin límites: se puede seleccionar todo o nada. Una edición guardada sin idiomas queda
  con «Español», el valor por defecto de la org.

### Guardar: comprobaciones de la pantalla

- Al pulsar «Guardar», antes de enviar nada a la org, la pantalla comprueba, en este
  orden:
  1. Libros que contiene (ninguno elegido = falta).
  2. Nombre de la edición (vacío o solo espacios = falta).
  3. Páginas (vacío = falta; no entero mayor que 0 = error de formato).
  4. Tipo de edición (sin elegir = falta).
  5. Nº en la colección (con valor y no entero mayor que 0 = error de formato).
  6. Ubicación de la copia (sin balda = falta).
- Si algo falla no se envía nada. La barra inferior muestra en rojo (`#a3211b`): primero
  «Falta: » con los que falten, en minúsculas, separados por «, », en este orden y
  terminado en punto: al menos un libro, nombre de la edición, páginas, tipo de edición,
  ubicación de la copia (p. ej. «Falta: al menos un libro, páginas.»); detrás, una frase
  por cada error de formato, en el orden de la lista de arriba.
- Mensajes de formato (los de la org):
  - Páginas: «Las páginas deben ser un número entero mayor que 0.».
  - Nº en la colección: «El nº en la colección debe ser un número entero mayor que 0.».
- Además, cada campo con error tiene borde rojo (`#a3211b`) y debajo su mensaje en rojo:
  «Falta al menos un libro.» (en el campo «Buscar por título o autor»), «Falta el nombre
  de la edición.», «Faltan las páginas.», «Falta el tipo de edición.», «Falta la ubicación
  de la copia.», o el mensaje de formato de ese campo.
  - Ubicación: se marca el primer nivel sin elegir (Casa, Habitación, Estantería o Balda).
- La marca de un campo desaparece en cuanto el usuario lo cambia; la de libros, al elegir
  un libro. El mensaje de la barra se queda hasta el siguiente «Guardar».
- La pantalla no comprueba formato ni unicidad del ISBN: los dice la org al guardar.

### Guardar: mientras guarda

- Mientras guarda, «Guardar» está deshabilitado y dice «Guardando…»; «Cancelar»,
  «Buscar», todos los «Quitar» y todos los «Nueva» también están deshabilitados. Los
  campos no se bloquean.
- Un segundo «Guardar» no es posible mientras dura: un doble clic no crea la edición dos
  veces.
- Al terminar, según el resultado (ver abajo), los botones vuelven a su estado.

### Guardar: resultado

- Se crea, todo o nada, la edición, un Libro-Edición por cada libro elegido (en el orden
  de los elegidos) y una copia en la balda elegida.
- Si sale bien: se abre la ficha de la edición recién creada.
- Si la org lo rechaza: no queda nada de la edición, sus Libro-Edición ni la copia. La
  pantalla sigue con todo lo escrito y, entre las tarjetas y la barra inferior, aparece la
  tarjeta «No se ha guardado nada» (diseño de referencia `example/Error al guardar@2x.png`):
  borde y título rojos (`#a3211b`); debajo, los mensajes de la org, uno por línea; y al
  final, en gris, «No se ha creado ni la edición ni la copia. Corrige los datos y vuelve a
  guardar.».
- La tarjeta «No se ha guardado nada» desaparece al pulsar «Guardar» otra vez (antes de
  las comprobaciones). Se puede corregir y reintentar sin límite.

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

### Crear al vuelo («Nueva»)

- Los botones «Nueva» de colección (`Collection__c`), casa, habitación, estantería y balda
  abren un diálogo modal sobre la pantalla con:
  - Título: «Nueva colección», «Nueva casa», «Nueva habitación», «Nueva estantería» o
    «Nueva balda».
  - Solo en habitación, estantería y balda: la línea «En: » con la ruta de lo ya elegido,
    separada por « › » (p. ej. «En: Casa › Salón › Estantería 1»). El registro se crea
    dentro del nivel elegido encima.
  - Campo «Nombre \*», vacío.
  - El texto «Se crea ahora y se queda aunque canceles la edición.».
  - Botones «Cancelar» y «Crear».
- «Crear» guarda el registro en la org en ese momento. Si sale bien, el diálogo se cierra,
  el nuevo valor aparece en su desplegable en su posición alfabética y queda elegido. En
  ubicación, los niveles inferiores se vacían y se habilita el siguiente.
- Si falla, el diálogo sigue abierto y muestra el mensaje de la org en el campo «Nombre»
  (p. ej. «Ya existe una colección con ese nombre.», «El nombre es obligatorio.»).
- «Cancelar» o la tecla Escape cierran el diálogo sin crear nada.
- El nombre se muestra como lo guarda la org (formato título).
- Limitación conocida (aceptada por el owner): lo creado al vuelo y no usado (porque se
  eligió otro valor, se canceló la pantalla o se cerró la pestaña) se queda en la org. Las
  colecciones así creadas quedan vacías y no se borran solas, porque la limpieza de vacíos
  solo actúa cuando una edición las deja. Aparecen en los desplegables en adelante y se
  pueden usar o borrar a mano.

### Salida

- «Cancelar» vuelve a la home sin pedir confirmación, aunque haya datos escritos, y no
  guarda nada de la edición. Lo creado al vuelo con los botones «Nueva» se queda en la org.
- Tras guardar con éxito se abre la ficha de la edición recién creada.

## Constraints

- Las ediciones solo se pueden crear con el alta de ediciones (`BookService`); el «Nuevo»
  estándar se rechaza. La pantalla crea a través de `BookService.createEdition`, que crea
  todo o nada la edición, sus Libro-Edición y la copia.
- Una edición siempre se crea con su primera copia en una balda y con al menos un libro.
- Google Books se consulta con el servicio existente `GoogleBooksService`.
- Acceso: solo `LibraryManager`.
- Mensajes al usuario en castellano, no técnicos.

## Impact on existing behaviour

Análisis parcial: la metadata no muestra todo lo que depende de esto.

- Edition__c — «Solo se crea con el alta de ediciones» → la pantalla crea mediante
  `BookService.createEdition`, nunca directamente.
- Edition__c — «Alta de ediciones (`BookService.createEdition`)» → es el alta que usa la
  pantalla; sus mensajes («Indica al menos un libro para la edición.», «Indica la balda
  donde está la copia.», «Este libro ya está en esta edición.» y los de la plataforma)
  salen en la tarjeta «No se ha guardado nada». Su documentación («Se dispara») hay que
  ampliarla con la pantalla «Nueva edición».
- Edition__c — nombre en formato título, formato y unicidad del ISBN, páginas, tipo
  obligatorio, idiomas «Español» por defecto, reglas de nº en la colección → los aplica la
  org; la pantalla repite páginas, tipo y nº en la colección con los mismos mensajes.
- Book_Edition__c — «Un libro solo una vez en cada edición» → la pantalla lo evita porque
  un libro elegido no vuelve a salir en los resultados.
- Book_Edition__c — «Una edición siempre tiene al menos un libro» → la pantalla exige al
  menos un libro antes de guardar.
- Book_Edition__c — «Edición por defecto de su libro» → los vínculos nuevos se crean sin
  marcar; un libro sin ediciones queda con la nueva como por defecto. Nada que hacer en la
  pantalla.
- Book__c — «Lo tengo» se calcula solo → los libros elegidos quedan con «Lo tengo» en true;
  nada que hacer en la pantalla.
- Collection__c, House__c, Room__c, Bookcase__c, Shelf__c — nombre en formato título y
  nombre único (en habitación, estantería y balda, dentro de su padre) → mensajes
  mostrados en los diálogos de crear al vuelo.
- Collection__c — «Se borra sola al quedarse vacía» → no aplica a lo creado al vuelo y no
  usado (limitación conocida aceptada).
- Home (tarjeta «Añadir») — el botón «Nueva edición» pasa de deshabilitado a abrir la
  pantalla; «Nuevo libro» y «Nueva copia» no cambian.

## Acceptance (feature-level)

- Desde la home, «Nueva edición» abre la pantalla vacía con los valores iniciales de esta
  spec.
- Se puede buscar y elegir uno o varios libros existentes, y crear la edición con su copia;
  al terminar se abre la ficha de la edición.
- La búsqueda en Google Books rellena nombre, páginas, portada e ISBN, y propone el libro
  en el buscador cuando no hay ninguno elegido, con los mensajes de cada caso.
- Los diálogos «Nueva» crean el registro y lo dejan elegido, o muestran el mensaje de la
  org.
- Las comprobaciones antes de guardar muestran el «Falta: …», los errores de formato y
  marcan en rojo los campos.
- Si la org rechaza el alta, sale la tarjeta «No se ha guardado nada» con sus mensajes y se
  puede corregir y reintentar.
- La documentación de comportamiento de `Edition__c` refleja que el alta de ediciones
  también se llama desde «Nueva edición».
- Tests Jest de la pantalla y de la home cubren este comportamiento.

## Open questions
