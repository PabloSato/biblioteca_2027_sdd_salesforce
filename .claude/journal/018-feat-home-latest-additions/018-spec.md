# Spec — 018 feat/home-latest-additions

Status: In progress

## Goal (the destination)

Completar la página de inicio de la app Biblioteca, en escritorio y en móvil: además del
buscador, ver lo último que ha entrado en la biblioteca (libros, ediciones y copias) y tener
a mano los botones de alta, con la sección ancha a la izquierda y la estrecha a la derecha.

## In scope

- Corregir un fallo: hoy puede existir una edición sin libros, y el propietario exige que
  ninguna edición se quede nunca sin libros. Es la primera tarea del plan, antes que todo lo
  demás.
- Una plantilla de página propia para App Pages: componente Aura sin lógica que implementa
  `lightning:appHomeTemplate`, con su fichero de diseño. Tres regiones: arriba a todo el
  ancho; debajo, la ancha a la izquierda y la estrecha a la derecha. Declara los form
  factors Large y Small.
- La FlexiPage `Library_Home` («Inicio») pasa a usar esa plantilla. El buscador (`bookSearch`)
  se queda en la región de arriba, sin cambios en su componente.
- Un LWC «Últimos añadidos» en la región ancha.
- Un LWC «Añadir» en la región estrecha.
- Un controlador Apex que da los datos de las tres pestañas de «Últimos añadidos».
- Acceso a la clase nueva en el permission set `LibraryManager`.
- Tests de Apex del controlador (los escribe `test-writer`) y tests de Jest de los dos LWC.

## Out of scope

- Cualquier cambio en el componente `bookSearch` y en su controlador.
- Pantallas de alta de libros y de ediciones: sus botones se ven, pero desactivados.
- Cualquier cambio en objetos, campos, triggers o en `BookService`, salvo lo que haga falta
  para la corrección de las ediciones sin libros.
- Que la galería se actualice sola al volver a la home o tras crear una copia (aplazado por
  el propietario). Con el formulario estándar no hay aviso fiable; la vía estudiada fue un
  formulario propio de Copia en una ventana, con un canal de mensajes entre los dos LWC.
- Acceso de `LibraryReader` a la clase nueva: su licencia no permite acceso a clases Apex,
  y ya no tiene la pestaña de la home.

## Requirements — observable behaviour

### Ninguna edición sin libros (corrección)

- Regla: toda edición (`Edition__c`) está vinculada al menos a un libro mediante
  `Book_Edition__c`. Hoy se puede romper de dos formas: borrando a mano el único
  Libro-Edición de una edición, o cargando una edición con `Skip_Copy_Guard__c` («Saltar
  control de copia»), que no pasa por `BookService`.
- Borrar el último Libro-Edición de una edición, desde la interfaz o por API/cargas de
  datos, se impide con «Una edición siempre tiene al menos un libro: no se puede quitar el
  último.», como error del registro (no de un campo).
- Si en una misma operación se borran varios Libro-Edición de la misma edición y la
  dejarían sin libros, se rechazan todos los de esa edición en esa operación, cada uno con
  ese mensaje. Los de otras ediciones de la misma operación se borran con normalidad.
- Se sigue permitiendo el borrado de los Libro-Edición en cascada con su edición (al
  borrarla a mano o al borrarse sola al quedarse sin copias).
- Cambiar el libro de un Libro-Edición sigue permitido (la edición no pierde vínculos).
- Descartado: borrar la edición con sus copias al quitarle el último libro.
- Excepción aceptada por el propietario: una edición creada con `Skip_Copy_Guard__c`
  (cargas masivas o por script: datos de muestra, tests) se guarda antes que sus
  Libro-Edición, así que al guardarla no se exige que tenga libros. Quien carga así es
  responsable de crear después sus Libro-Edición; si no lo hace, la edición queda sin libros
  hasta que se le añadan. `Skip_Copy_Guard__c` no se quita.
- Datos que ya existen: consultada la org el 2026-12-26, no hay ninguna edición sin libros.
  La corrección no incluye arreglo de datos. Además, los datos de la org son de prueba: se
  pueden borrar, corregir y volver a cargar con el script de datos de muestra del repo.

### Plantilla de página

- Tres regiones. En escritorio: arriba, una región a todo el ancho; debajo, una región ancha
  a la izquierda y una estrecha a la derecha.
- En móvil las regiones se apilan en una sola columna, en este orden: arriba, ancha,
  estrecha.
- Las regiones de la plantilla se llaman igual que las que ya usa `Library_Home`: `region1`
  (arriba), `region2` (ancha) y `region3` (estrecha).
- Es una plantilla sin lógica: solo coloca las regiones.

### Página de inicio (`Library_Home`)

- Usa la plantilla propia. En la región de arriba, el buscador, como hoy. En la ancha,
  «Últimos añadidos». En la estrecha, «Añadir».

### LWC «Últimos añadidos»

- Título «Últimos añadidos» y tres pestañas, en este orden: «Libros», «Ediciones» y
  «Copias». Al entrar en la home se ve «Libros».
- Cada pestaña muestra los 10 registros más recientes de su objeto (`Book__c`, `Edition__c`,
  `Copy__c`) por fecha de creación (`CreatedDate`), del más nuevo al más antiguo; a igual
  fecha de creación, primero el de Id mayor. Cada copia es una tarjeta propia, aunque haya
  varias de la misma edición o del mismo libro.
- Galería en rejilla que se adapta al ancho. Cada tarjeta: portada vertical (proporción 2:3)
  y el texto debajo, con el mismo aspecto que los resultados del buscador. Las columnas
  siguen la misma regla que el buscador, según el tamaño de la pantalla (no el ancho de la
  región): 2 tarjetas por fila en teléfono, 4 en tableta y 6 en escritorio. En escritorio
  las portadas salen algo más pequeñas que en el buscador, porque la región ancha no ocupa
  toda la pantalla; el propietario lo acepta. El texto se muestra entero, como en el
  buscador.
- Pestaña «Libros»: la portada de la edición marcada «Por defecto» del libro y el título del
  libro. Al pulsar, se abre la ficha del libro. Si el libro tuviera dos vínculos marcados
  (solo posible tras restaurar desde la papelera), vale la portada de cualquiera de los dos,
  como en el buscador.
- Pestaña «Ediciones»: la portada y el nombre de la edición. Al pulsar, se abre la ficha de
  la edición.
- Pestaña «Copias»: la portada de su edición y un texto. Si la edición está vinculada a
  exactamente un libro, el título de ese libro. Si está vinculada a varios (antología) o a
  ninguno (solo posible por la excepción de carga con `Skip_Copy_Guard__c`), el nombre de la
  edición. Al pulsar, se abre la ficha de la copia.
- Portada: la URL de portada (`Cover_URL__c`) de la edición. Sin URL de portada, o si el
  libro no tiene ediciones, la imagen por defecto (static resource `Default_Cover`). Es la
  misma regla que el campo fórmula `Edition__c.Cover__c` y que el buscador.
- Pestaña sin registros: en lugar de la galería, un texto. «Libros»: «Todavía no hay
  libros.»; «Ediciones»: «Todavía no hay ediciones.»; «Copias»: «Todavía no hay copias.».
  Las tres pestañas se siguen viendo y se puede cambiar entre ellas.
- Error al cargar: cada pestaña cuyos datos no se hayan podido cargar muestra, en lugar de
  la galería, un aviso rojo de error (mismo estilo que los del buscador) con «No se han
  podido cargar los últimos añadidos. Inténtalo de nuevo.». El detalle del error no se
  enseña ni se registra. No hay botón de reintentar: se reintenta al recargar la página o
  al volver a entrar en la home. «Añadir» no se ve afectado y sus botones siguen
  funcionando.
- Solo lectura y con los permisos del usuario, como el buscador: nunca escribe nada, y cada
  pestaña muestra los 10 más recientes de entre los registros que el usuario puede ver. Si
  el usuario no puede leer un objeto o un campo necesario, esa pestaña muestra el aviso de
  error. (Hoy solo hay un usuario, el propietario, con `LibraryManager`, que lee los cuatro
  objetos.)
- Los datos se cargan cada vez que el componente se pone en marcha. No se pide que la
  galería se actualice sola: para ver un registro recién creado (por ejemplo, una copia
  creada con «Nueva copia»), basta con recargar la página.

### LWC «Añadir»

- Título «Añadir» y tres botones, uno debajo de otro, en este orden: «Nuevo libro»
  (destacado), «Nueva edición» y «Nueva copia».
- «Nueva copia» abre el formulario estándar de alta de Copia.
- «Nuevo libro» y «Nueva edición» se ven pero están desactivados: sus pantallas de alta
  todavía no existen. No reaccionan al pulsarlos y no llevan ningún texto ni tooltip que
  explique por qué. Se activarán en la feature que cree esas pantallas.

## Constraints

- Nombres decididos por el propietario:
  - Plantilla (Aura): `appHomeHeaderTwoColumnsRightSidebar`, con la etiqueta «Cabecera y
    dos columnas, lateral derecho» en el App Builder.
  - LWC de la región ancha: `latestAdditions`, con la etiqueta «Últimos añadidos».
  - LWC de la región estrecha: `addRecords`, con la etiqueta «Añadir».
  - Controlador Apex: `LatestAdditionsController`.
- La plantilla es un componente Aura porque las plantillas de página no se pueden hacer en
  LWC (impuesto por el propietario).
- Libros y ediciones solo se crean con `BookService`; el formulario estándar no sirve para
  ellos. Las copias sí se crean con el formulario estándar.
- La plantilla de una App Page tiene que declarar en su fichero de diseño los form factors
  Large y Small (documentación oficial, comprobado por el propietario).
- A una plantilla se le pueden añadir regiones en cualquier momento, pero no quitar una que
  use alguna página (documentación oficial, comprobado por el propietario).
- El campo `template` de FlexiPage es obligatorio y la referencia no pone ninguna
  restricción a cambiarlo en una página que ya existe (documentación oficial, comprobado por
  el propietario).
- **Supuesto sin documentar:** la plantilla propia se referencia en la FlexiPage con el
  prefijo `c:`.
- **Supuesto sin documentar:** los nombres de las regiones de la página tienen que coincidir
  con los de la plantilla. Por eso la plantilla usa los mismos nombres que `Library_Home`.
- Orden de las tareas impuesto por el propietario: la tarea 1 es la corrección de las
  ediciones sin libros; la tarea 2 crea la plantilla y cambia la página; el resto va
  después.
- Los dos supuestos se comprueban en el deploy normal de la tarea 2, la que crea la
  plantilla y cambia la página, antes de construir lo demás. No hay deploy de prueba
  aparte. Si ese deploy falla por la plantilla, se para y se avisa al propietario. Plan B: desplegar solo la plantilla,
  que el propietario cambie la plantilla de la página por clics en el App Builder y traer la
  página al repo con un retrieve.
- La clase nueva da acceso solo a `LibraryManager` (lección del branch 016: `LibraryReader`
  no puede tener `classAccesses`).

## Impact on existing behaviour

Análisis parcial: la metadata no muestra todo lo que depende de ella.

- `Book_Edition__c` — hoy se puede borrar a mano el último de una edición → cambia: la
  corrección lo impide. Su documentación de comportamiento se actualiza.
- `Edition__c` — Al borrar la edición se borran sus Libro-Edición, y se borra sola al
  quedarse sin copias → debe seguir funcionando: el borrado en cascada no se bloquea.
- `Edition__c` — Solo se crea con el alta de ediciones, salvo `Skip_Copy_Guard__c` → se
  respeta; la carga con ese checkbox queda como excepción aceptada a la regla de «al menos
  un libro».
- `Edition__c` — Alta de ediciones (`BookService.createEdition`): ya exige al menos un libro
  → se respeta, sin cambios.
- `Book__c` — No se puede borrar si tiene ediciones → sin cambios: borrar un libro nunca
  deja una edición sin libros, porque mientras tenga Libro-Edición no se puede borrar.
- `Book_Edition__c` — Limitación conocida al restaurar desde la papelera → sin cambios; la
  corrección no añade lógica al restaurar.
- `Book_Edition__c` — Edición por defecto de su libro: todo libro con ediciones tiene
  exactamente un vínculo marcado `Is_Default__c`, y un libro sin ediciones ninguno → la
  pestaña «Libros» usa la edición marcada como portada; sin vínculo marcado, la imagen por
  defecto. Hay una limitación conocida: tras restaurar desde la papelera, un libro puede
  quedar con dos marcados o con ninguno.
- `Edition__c` — Solo se crea con el alta de ediciones → el botón «Nueva edición» no puede
  abrir el formulario estándar; queda desactivado.
- `Book__c` — Solo se crea con el alta de libros → el botón «Nuevo libro» no puede abrir el
  formulario estándar; queda desactivado.
- `Copy__c` — Ruta de ubicación y recálculo de «Lo tengo» al crear una copia → se disparan
  igual al usar «Nueva copia», que es el formulario estándar. Esta feature no los cambia.
- `Copy__c` — Al borrar o mover la última copia se borra su edición → las pestañas reflejan
  lo que exista al cargarse; esta feature no lo cambia.

## Acceptance (feature-level)

- No se puede borrar el último Libro-Edición de una edición, ni uno a uno ni en bloque, con
  el mensaje acordado; el borrado en cascada con la edición sigue funcionando. Lo cubren
  tests de Apex.
- La home usa la plantilla propia, con el buscador arriba, «Últimos añadidos» en la región
  ancha (izquierda) y «Añadir» en la estrecha (derecha), y el deploy pasa.
- Los tests de Apex del controlador y los de Jest de los dos LWC pasan y cubren los
  requisitos de arriba.

## Open questions
