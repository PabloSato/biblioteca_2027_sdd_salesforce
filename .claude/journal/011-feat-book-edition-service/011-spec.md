# Spec — 011 feat/book-edition-service

Status: In progress

## Goal (the destination)

Libros y ediciones se dan de alta solo a través de un servicio de Apex (o por carga de
datos marcada), y el sistema garantiza las reglas del modelo: un libro siempre tiene al
menos un autor (VV.AA. si no hay otro) y una edición nunca existe sin al menos una copia
(el bloque edición + Libro-Edición + copia es todo o nada, y la edición se borra al
quedarse sin copias).

## In scope

- Servicio de Apex `BookService` con dos operaciones: alta de libro completo y alta de
  edición.
- Guard en el trigger de `Book__c` y en el de `Edition__c` que rechaza la inserción fuera
  del servicio, con dos checkbox de salto para cargas de datos.
- VV.AA. automático: al crear un libro por carga, al borrar el último autor de un libro;
  flag de sustitución `Book_Author__c.Replace_Default_Author__c`.
- Borrado automático de la edición que se queda sin copias.
- Campo nuevo `Author__c.Code__c` y valor `VVAA` en el autor VV.AA. (fichero semilla y
  registro ya existente en la org).
- Ajuste de los datos de ejemplo (`data/sample/`) y recarga de los datos de ejemplo en la
  org.
- Ajuste de los tests de Apex existentes afectados (los escribe solo `test-writer`).
- Documentación en `docs/behaviour/` de los objetos afectados.

## Out of scope

- Alta de copias (`Copy__c`): se usa el formulario estándar; no va en el servicio.
- Crear catálogos (`Saga__c`, `Universe__c`, `Collection__c`, `Shelf__c`, `Author__c`)
  desde el servicio: solo recibe Ids de registros que ya existen.
- Cualquier interfaz (LWC, flow, acción) que llame al servicio: en esta rama el servicio
  solo se invoca desde Apex. Mientras no haya interfaz, libros y ediciones solo se crean
  por carga de datos (con el checkbox de salto) o desde Apex — owner, 2026-12-18.
- Quitar, ocultar o sustituir el botón «Nuevo» estándar de `Book__c` y `Edition__c`
  (pestaña, vista de lista, listas relacionadas, «+ Nuevo» de los lookups). En esta rama
  el botón sigue visible y, si se pulsa, el guard rechaza el guardado con su mensaje. Una
  rama futura sustituirá la acción «Nuevo» por la pantalla que llama al servicio. El owner
  acepta el botón sin función mientras tanto: la org no se usa hasta terminar todo el
  desarrollo — owner, 2026-12-18.
- Corregir datos ya existentes en la org que incumplan las reglas (libros sin autores,
  ediciones sin copia): se quedan como están; no hay datos reales, solo los de ejemplo —
  owner, 2026-12-18.

## Requirements — observable behaviour

### Reglas del modelo

- Un libro siempre tiene al menos un autor: VV.AA. si no se indica otro. No hay
  atomicidad libro–autor real: el libro se guarda aunque fallen sus vínculos con autores
  reales. La regla se garantiza al crear el libro (servicio o carga) y al borrar su último
  `Book_Author__c` (ver las secciones siguientes) — owner, 2026-12-18.
- Un libro creado fuera del servicio con `Skip_Author_Guard__c` a `true` (cargas de
  datos, tests) recibe VV.AA. automáticamente al crearse, para que nunca quede sin autor
  aunque fallen después los `Book_Author__c` de la carga — owner, 2026-12-18 (sustituye a
  la decisión anterior «no recibe VV.AA.»).
- Flag de sustitución en `Book_Author__c` (opción A del owner): un `Book_Author__c` que se
  crea con ese checkbox a `true` quita el vínculo con VV.AA. de su libro y queda él en su
  lugar. Con el checkbox a `false` (por defecto), el vínculo se suma a VV.AA. (caso
  antología). Es transitorio: `false` por defecto y el sistema lo vuelve a poner a
  `false` antes de guardar — owner, 2026-12-18.
  - API name `Replace_Default_Author__c`, etiqueta «Sustituir VV.AA.»; no va en ningún
    page layout; sí tiene permiso de campo en `LibraryManager`.
  - Si el libro no tiene vínculo con VV.AA., o el autor del nuevo `Book_Author__c` es el
    propio VV.AA., el flag no hace nada: el vínculo se guarda con normalidad y sin error.
  - VV.AA. solo se quita si el nuevo `Book_Author__c` se guarda. Si falla (autor repetido,
    rol inválido…), VV.AA. se queda.
- El servicio no cambia: solo vincula VV.AA. si no se guardó ningún autor; si se guarda al
  menos un autor real, el libro no recibe VV.AA.
- Todo vínculo automático con VV.AA. (alta por el servicio, carga, borrado del último
  autor) se crea con rol «Autor» (`Author`) — owner, 2026-12-18.
- VV.AA. puede convivir con autores reales en el mismo libro (por ejemplo, una antología
  con VV.AA. y Tolkien, para que salga al buscar a Tolkien). Añadir un autor real a un
  libro que tiene VV.AA. no quita VV.AA. — owner, 2026-12-18.
- Un libro puede existir sin ediciones ni copias.
- Una edición no puede existir sin al menos una copia.
- Excepción aceptada: una edición creada con `Skip_Copy_Guard__c` (cargas de ejemplo,
  tests) cuya copia falla después se queda sin copia; no se programa nada para evitarlo
  (no hay copia «por defecto» posible sin balda). El script de carga se para y lo dice, y
  `clean` deja la org limpia — owner, 2026-12-18.
- Atómico (todo o nada): el bloque `Edition__c` + sus `Book_Edition__c` + una `Copy__c`;
  y el libro con su vínculo automático a VV.AA. cuando ese vínculo hace falta. Los
  vínculos con autores reales nunca son atómicos con el libro — owner, 2026-12-18.

### VV.AA. no disponible

- Si un libro necesita VV.AA. (carga con `Skip_Author_Guard__c`, o servicio sin ningún
  autor guardado) y no existe un autor con `Code__c` = `VVAA`, o su vínculo no se puede
  guardar, el libro no se crea. Mensaje: «No se encuentra el autor VV.AA. (código VVAA).
  Cárgalo desde los datos semilla antes de crear libros.» En una carga es el error del
  libro rechazado; en el servicio, el motivo devuelto — owner, 2026-12-18.
- Si se borra el último `Book_Author__c` de un libro (autor real) y no existe un autor con
  `Code__c` = `VVAA`, el borrado se impide con «No se encuentra el autor VV.AA. (código
  VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.» —
  owner, 2026-12-18.
- Los tests que crean libros crean antes su propio autor VV.AA. con `Code__c` = `VVAA`.

### Borrado del último autor de un libro

- Entra en esta rama (sustituye a la decisión anterior de dejarlo fuera) — owner,
  2026-12-18.
- Si se borra el último `Book_Author__c` de un libro y su autor es un autor real, el
  borrado se hace y el sistema vincula VV.AA. al libro con rol «Autor» (`Author`).
- Si el único `Book_Author__c` que le queda al libro es el de VV.AA., su borrado se impide
  con «Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único
  autor.».
- Varios `Book_Author__c` del mismo libro borrados a la vez que lo dejarían sin autores
  (solo por API o carga): si todos son de autores reales, se borran y el sistema vincula un
  solo VV.AA.; si entre ellos está el de VV.AA., solo se rechaza el borrado de VV.AA. (con
  el mensaje anterior), los demás se borran y el libro queda con VV.AA. — owner,
  2026-12-18.
- Al borrar el libro, sus `Book_Author__c` se borran en cascada y no se aplica nada de lo
  anterior.
- Es el único camino por el que un libro existente podría quedarse sin autor: cambiar el
  autor de un `Book_Author__c` deja otro autor; `Book_Author__c.Book__c` no es reasignable;
  un `Author__c` con libros no se puede borrar.

### Borrado de la última copia

- Si se borra la última copia (`Copy__c`) de una edición, la edición se borra también
  (y con ella, en cascada, sus `Book_Edition__c`) — owner, 2026-12-18.
- Si la última copia de una edición pasa a otra edición (se cambia `Copy__c.Edition__c`),
  la edición de origen, que se queda sin copias, se borra también — owner, 2026-12-18.
- Varias copias de la misma edición borradas (o movidas) a la vez que la dejan sin copias:
  la edición se borra una sola vez — owner, 2026-12-18.
- Limitación conocida (no se programa nada): restaurar desde la papelera una copia cuya
  edición se borró sola. La edición está en la papelera con sus `Book_Edition__c`; hay
  que restaurar primero la edición y luego la copia, y entretanto la edición restaurada
  está sin copias — owner, 2026-12-18.

### Servicio: forma general

- Cada llamada crea un solo libro (`createBook`) o una sola edición (`createEdition`) —
  owner, 2026-12-18.
- El servicio nunca lanza excepción: siempre devuelve un resultado que dice qué se creó y,
  de lo que no se creó, por qué (con el mensaje de la regla que falló, p. ej. «El título es
  obligatorio.») — owner, 2026-12-18.
- Si el propio libro no se puede guardar, no se crea nada (ni libro, ni vínculos, ni
  bloque de edición) y el resultado dice por qué — owner, 2026-12-18.

### Contrato de `createBook` — owner, 2026-12-18

- Recibe:
  - Libro: `Name`, `Subtitle__c`, `Synopsis__c`, `Tags__c`, `Is_Comic__c`,
    `Reading_Status__c`, `Saga__c`, `Saga_Number__c`, `Universe__c` (no los calculados:
    `Effective_Universe__c`, `Unique_Key__c`).
  - Autores: lista (puede venir vacía) de pares Id de `Author__c` + participación
    (`Role__c`: `Author`, `Illustrator`, `AuthorAndIllustrator`). Un par sin
    participación se guarda con `Author` (valor por defecto del campo).
  - Bloque de edición, opcional: campos de edición `Name`, `ISBN__c`, `Pages__c`,
    `Edition_Type__c`, `Languages__c`, `Collection__c`, `Collection_Number__c`,
    `Cover_URL__c` (no `Cover__c`, fórmula); y el Id de la balda (`Shelf__c`) de la copia
    (la copia no tiene más campos: su número es automático).
- Devuelve:
  - si el libro se creó, su Id; si no, la lista de mensajes de error (puede haber varios,
    en campos distintos);
  - los autores que fallaron, cada uno con su Id de autor, su participación y el mensaje
    (p. ej. «Este autor ya está en este libro.»);
  - si se vinculó VV.AA.;
  - si se pidió bloque de edición: los Id de la edición y de la copia creadas, o la lista
    de mensajes de por qué no se creó.

### Contrato de `createEdition` — owner, 2026-12-18

- Recibe: los mismos campos de edición que el bloque de `createBook`, la lista de Id de
  `Book__c` y el Id de la balda.
- Devuelve: los Id de la edición y de la copia creadas, o la lista de mensajes de error.

### Entradas incorrectas — owner, 2026-12-18

- `createEdition` con la lista de libros vacía: no se crea nada; mensaje «Indica al menos
  un libro para la edición.»
- `createEdition`, o el bloque de `createBook`, sin balda: no se crea nada del bloque;
  mensaje «Indica la balda donde está la copia.»
- El mismo libro dos veces en la lista de `createEdition`: el bloque falla con el mensaje
  existente «Este libro ya está en esta edición.» (no se corrige en silencio).
- Un Id que no existe (libro, balda, saga, universo, colección, autor): no se comprueba
  aparte; se devuelve el mensaje de la plataforma tal cual. Si es de un autor, ese
  vínculo cuenta como fallido y los demás siguen.

### Alta de libro completo

- Crea el libro, sus vínculos con autores (`Book_Author__c`, cada uno con su participación
  en `Role__c`) y, opcionalmente, el bloque de edición con una copia; los libros de esa
  edición son solo el libro recién creado.
- Si falla el bloque de edición, el libro y sus vínculos con autores se quedan; del bloque
  no queda nada (ni edición, ni Libro-Edición, ni copia).
- Los vínculos con autores se guardan por separado: si falla uno, los demás se quedan, y
  el servicio devuelve cuáles fallaron y por qué.
- Si no se guarda ningún vínculo con autor (no se pasó ninguno o fallaron todos), el
  servicio vincula el libro al autor VV.AA. Un libro sin autores no debe quedar nunca.

### Alta de edición

- Crea el bloque de edición con una sola copia sobre uno o varios libros que ya existen.
  Todo o nada.

### Catálogos

- El servicio solo recibe Ids de catálogos que ya existen (saga, universo, colección,
  autores, balda). No crea catálogos.

### Guard de inserción de libros y ediciones

- El trigger de `Book__c` y el de `Edition__c` rechazan la inserción, con mensaje en
  castellano, salvo que la marque el servicio o que el registro traiga a `true` su
  checkbox de salto: `Skip_Author_Guard__c` en `Book__c`, `Skip_Copy_Guard__c` en
  `Edition__c`.
- Etiquetas: `Skip_Author_Guard__c` «Saltar control de autor»; `Skip_Copy_Guard__c`
  «Saltar control de copia» — owner, 2026-12-18.
- Los dos checkbox son `false` por defecto y el trigger los vuelve a poner a `false` antes
  de guardar (nunca quedan a `true` en la base de datos).
- Mensajes del guard, como error del registro (no de un campo) — owner, 2026-12-18:
  - `Book__c`: «Los libros solo se pueden crear con el alta de libros, no directamente.»
  - `Edition__c`: «Las ediciones solo se pueden crear con el alta de ediciones, junto con
    su primera copia.»
- El guard actúa solo al crear. Editar, borrar o restaurar desde la papelera libros y
  ediciones sigue como hoy — owner, 2026-12-18.

### VV.AA. localizable sin Id fijo

- Campo nuevo `Code__c` en `Author__c`: etiqueta «Código», texto de 20 caracteres,
  External ID, único sin distinguir mayúsculas, opcional. No va en el page layout de
  `Author__c`; sí tiene permiso de campo en `LibraryManager` — owner, 2026-12-18.
- El autor VV.AA. tiene `Code__c` = `VVAA`, tanto en el fichero semilla como en el
  registro que ya existe en la org.
- El servicio encuentra VV.AA. por `Code__c` = `VVAA`, nunca por un Id escrito en código.
- El fichero semilla `data/seed/Author__c.json` incluye `Code__c` = `VVAA` en VV.AA.
- El registro VV.AA. que ya existe en la org recibe `Code__c` = `VVAA` con un
  `sf data update record`, después de desplegar `Code__c` y con aprobación del owner —
  owner, 2026-12-18.

### Datos de ejemplo y tests existentes

- Los datos de ejemplo de `data/sample/` que crean libros y ediciones traen los checkbox
  de salto a `true` (`Skip_Author_Guard__c` en libros, `Skip_Copy_Guard__c` en ediciones),
  y los `Book_Author__c` de ejemplo traen `Replace_Default_Author__c` a `true`: cada libro
  de ejemplo queda solo con sus autores reales, como hoy; un libro de ejemplo sin
  `Book_Author__c` en los ficheros queda con VV.AA. — owner, 2026-12-18.
- La carga y la limpieza (`scripts/sample-data.js load` / `clean`) siguen funcionando con
  las reglas nuevas.
- Recarga de los datos de ejemplo de la org, en este orden y cada paso con aprobación del
  owner: (1) `clean` antes de desplegar nada de esta rama, con el código actual;
  (2) despliegue; (3) `Code__c` = `VVAA` en el registro VV.AA.; (4) `load` con los ficheros
  actualizados. Al acabar la rama, la org tiene los datos de ejemplo cargados con las
  reglas nuevas — owner, 2026-12-18.
- Los tests de Apex existentes que insertan `Book__c` o `Edition__c` directamente ponen el
  checkbox de salto (solo los modifica `test-writer`).

## Constraints

- Servicio: clase `BookService`, operaciones `createBook` (alta de libro completo) y
  `createEdition` (alta de edición) — owner, 2026-12-18. Los nombres de las demás clases y
  triggers se deciden en la Fase 2.
- DML en modo usuario; los permisos los da el permission set `LibraryManager`.
- `Skip_Author_Guard__c` y `Skip_Copy_Guard__c`: no van en ningún page layout; sí tienen
  permiso de campo en `LibraryManager` (`sf data import tree` respeta los permisos de
  campo).
- Tests (a escribir por `test-writer`):
  - lo que falle en el bloque de edición no deja edición, vínculos ni copia (y en el alta
    de libro completo deja el libro y sus autores);
  - un autor que falla no tumba a los demás;
  - sin autores queda VV.AA.;
  - los guards rechazan insertar libros y ediciones fuera del servicio y dejan pasar con
    el checkbox de salto, que no se queda a `true`;
  - un libro creado con `Skip_Author_Guard__c` recibe VV.AA.; un `Book_Author__c` con
    `Replace_Default_Author__c` lo sustituye (y el flag no se queda a `true`); sin el flag,
    convive con VV.AA.; si el vínculo falla, VV.AA. se queda;
  - sin VV.AA. disponible, el libro no se crea (servicio y carga) y el borrado del último
    autor se impide;
  - borrar el último autor real añade un solo VV.AA. (también en bloque); borrar VV.AA.
    cuando es el único autor se impide;
  - borrar o mover la última copia borra la edición (una vez, también en bloque); con más
    copias, la edición se queda;
  - las entradas incorrectas devuelven sus mensajes y el servicio nunca lanza excepción;
  - triggers probados en bloque (200 registros), como el resto del proyecto.

## Impact on existing behaviour

- `Book__c` — título obligatorio, reglas de saga/número/universo y número único en la saga
  (trigger before insert/update) → siguen aplicándose a los libros que crea el servicio;
  un libro que las incumple no se crea.
- `Edition__c` — nombre obligatorio, formato y unicidad del ISBN, páginas, tipo de edición
  obligatorio, nº en la colección → un fallo de cualquiera de ellas hace fallar el bloque
  de edición entero.
- `Book_Author__c` — un autor solo una vez en cada libro; rol obligatorio con valores
  `Author`, `Illustrator`, `AuthorAndIllustrator` → un autor repetido o un rol inválido
  cuenta como vínculo fallido.
- `Book_Edition__c` — un libro solo una vez en cada edición → afecta al alta de edición
  con libros repetidos.
- `Copy__c` — `Edition__c` y `Shelf__c` obligatorios → la copia del bloque necesita balda.
- `Author__c` — nombre obligatorio y único; no se puede borrar si participa en algún
  libro → VV.AA. no se puede borrar mientras esté vinculado.
- `Edition__c` — «No se puede borrar si tiene copias» → no cambia; tras borrar su última
  copia la edición ya no existe (se borra sola), así que el camino «quitar las copias y
  luego borrar la edición» deja de poder hacerse en dos pasos.
- `Book_Author__c` — hoy se borra sin más → ahora el borrado del último vínculo de un
  libro añade VV.AA. o se impide (si es VV.AA. o si VV.AA. no existe).
- `Copy__c` — hoy no tiene trigger → ahora borrar o mover la última copia borra su
  edición.
- Tests existentes: 15 clases de test crean `Book__c` o `Edition__c` directamente y
  dejarán de pasar con el guard hasta que pongan el checkbox de salto. Además, todo libro
  que creen recibirá VV.AA. automáticamente: los tests que cuentan `Book_Author__c`,
  borran Libro-Autor o autores, o borran la última copia y después la edición, pueden
  cambiar de resultado. Los tests no ven los datos de la org: cada test que cree libros
  crea su propio VV.AA. con `Code__c` = `VVAA`.
- `docs/behaviour/` de `Book__c`, `Edition__c`, `Book_Author__c`, `Copy__c` y `Author__c`
  quedan desfasados y se actualizan en esta rama.
- Estos ficheros no son un análisis de impacto completo (CLAUDE.md).

## Acceptance (feature-level)

- Los gates (lint y tests en la org, cobertura ≥ 90 % por clase) pasan con todos los tests
  nuevos y los existentes ajustados.
- Desplegado en `biblioteca` sin errores; `Code__c`, `Skip_Author_Guard__c`,
  `Skip_Copy_Guard__c` y `Replace_Default_Author__c` existen con sus etiquetas, fuera de
  los page layouts y con permiso en `LibraryManager`.
- El autor VV.AA. de la org tiene `Code__c` = `VVAA` (comprobado con una consulta).
- Los datos de ejemplo se han limpiado y vuelto a cargar con las reglas nuevas; cada libro
  de ejemplo tiene sus autores reales (o VV.AA. si no tenía ninguno) y ningún checkbox de
  salto ni flag de sustitución queda a `true` (comprobado con consultas).
- `docs/behaviour/` describe los comportamientos nuevos.
- Sin «On review» en esta rama: no hay parte verificable solo en el navegador; se acepta
  por gates, despliegue y consultas — owner, 2026-12-18.

## Open questions

- (ninguna)
