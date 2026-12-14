# Spec — 007 feat/book-list

Status: In progress

## Goal (the destination)

La biblioteca registra listas de libros: secuencias ordenadas de libros (`Book__c`), como
«orden de lectura» o «lista de deseos». El nombre de la lista dice para qué sirve; no hay
campo de tipo. Una lista puede ser sencilla (solo libros en orden) o usar capas opcionales
para listas complejas: fases, carriles, hilos y «dialoga con». Ninguna capa es obligatoria:
una lista puede no tener fases, carriles ni hilos, y un libro de la lista puede no dialogar
con ningún otro.

## In scope

- Objetos nuevos (decisión del owner): `Book_List__c` (lista), `Book_List_Phase__c` (fase),
  `Book_List_Lane__c` (carril), `Book_List_Item__c` (libro en la lista),
  `Book_List_Thread__c` (hilo), `Book_List_Thread_Item__c` (unión hilo–item) y
  `Book_List_Item_Link__c` («dialoga con»), con los campos de «Requirements».
- Unicidades compuestas con el patrón del proyecto: campo de clave de texto marcado único
  (`Unique_Key__c` y, donde hay dos unicidades, `Order_Key__c` / `Position_Key__c`),
  rellenado por un trigger before insert/update con su handler, con mensaje propio en
  castellano (decisión del owner).
- Reglas que cruzan registros (misma lista; un item no dialoga consigo mismo).
- Bloqueos de borrado directo con mensaje propio (fase o carril con items, item con
  diálogos, libro en alguna lista) y borrado en cascada de la lista completa.
- Tres campos de solo lectura con el título del libro (libro del hilo y diálogo).
- Por cada objeto nuevo: pestaña, diseño de página, listas relacionadas en sus padres y
  entradas en el permission set `LibraryManager`, igual que los objetos existentes
  (decisión del owner). En `Book__c`: lista relacionada «Listas» y bloqueo de borrado.
- Comprobación con tests Apex (escritos por `test-writer`) y deploy.

## Out of scope

- Campo de tipo de lista (decisión del owner: el nombre dice para qué sirve).
- Ordenación propia de filas en listas relacionadas, reordenación o renumeración
  automática de posiciones u órdenes.
- Comprobar las reglas al restaurar desde la papelera (queda como limitación conocida,
  decisión del owner).
- Registros de prueba manuales en la org (decisión del owner: los tests Apex cubren el
  comportamiento).
- Revisión visual del owner en esta rama (decisión del owner: se da por buena con el
  deploy).
- App Lightning, páginas de registro Lightning y cualquier LWC.
- Cambios en `Book__c` más allá de su lista relacionada «Listas» y su nuevo bloqueo de
  borrado; cambios en cualquier otro objeto existente.

## Requirements — observable behaviour

### Etiquetas de objeto y `Name` (decisión del owner)

| Objeto                     | Etiqueta / plural (= pestaña)          | `Name`                                                                 |
| -------------------------- | -------------------------------------- | ---------------------------------------------------------------------- |
| `Book_List__c`             | Lista / Listas                         | texto, etiqueta «Nombre»                                               |
| `Book_List_Phase__c`       | Fase / Fases                           | texto, «Nombre»                                                        |
| `Book_List_Lane__c`        | Carril / Carriles                      | texto, «Nombre»                                                        |
| `Book_List_Item__c`        | Libro de la lista / Libros de la lista | numeración automática `LI-{00000}`, «Número»; el primero es `LI-00001` |
| `Book_List_Thread__c`      | Hilo / Hilos                           | texto, «Nombre»                                                        |
| `Book_List_Thread_Item__c` | Libro del hilo / Libros del hilo       | numeración automática `LH-{00000}`, «Número»; el primero es `LH-00001` |
| `Book_List_Item_Link__c`   | Diálogo / Diálogos                     | numeración automática `LD-{00000}`, «Número»; el primero es `LD-00001` |

- Etiquetas de los campos simples: `Description__c` «Descripción», `Version__c` «Versión»,
  `Order__c` «Orden», `Position__c` «Posición», `Inclusion_Status__c` «Estado de inclusión»,
  `Rationale__c` «Justificación», `Notes__c` «Notas», `Note__c` «Nota».
- Los siete objetos: con búsqueda e informes; sin actividades ni historial (como
  `Copy__c`).

### Lista — `Book_List__c`

- `Name`: obligatorio y único en toda la app, resuelto igual que el nombre único de
  `Collection__c`, `Saga__c` y `Universe__c` (decisión del owner).
- `Description__c`: área de texto largo, opcional (la tesis o pregunta central de la lista).
- `Version__c`: texto (20), opcional (para distinguir revisiones, p. ej. «v2» o «2026-12»).

### Fase — `Book_List_Phase__c`

- Bloque ordenado de la lista. Master-detail a `Book_List__c`.
- `Order__c`: número entero (6,0), obligatorio, mayor que 0, único dentro de la lista (ver
  «Números de orden y posición»).
- `Name`: obligatorio, único dentro de la lista.
- `Description__c`: área de texto largo, opcional.

### Carril — `Book_List_Lane__c`

- Línea que corre en paralelo a lo largo de la lista. Master-detail a `Book_List__c`.
- `Name`: obligatorio, único dentro de la lista.
- `Description__c`: área de texto largo, opcional.

### Item — `Book_List_Item__c`

- Un libro (`Book__c`) dentro de una lista. Master-detail a `Book_List__c`.
- Lookup obligatorio a `Book__c`, «no permitir borrado»: no se puede borrar un libro que
  está en una lista.
- Lookup opcional a `Book_List_Phase__c` y lookup opcional a `Book_List_Lane__c`, los dos
  con «borrar el valor» (no «no permitir borrado»: decisión del owner, ver «Borrado»). No se
  puede borrar directamente una fase o un carril que tenga items: lo impide un bloqueo con
  mensaje propio en castellano (ver «Borrado»).
- `Position__c`: número entero (6,0), obligatorio, mayor que 0, único dentro de la lista
  (ver «Números de orden y posición»). Es el orden global del libro en la lista. La fase
  agrupa, pero no ordena.
- `Inclusion_Status__c`: lista de selección propia del campo (no global value set),
  obligatoria, valor por defecto `Included`. Valores (API name / etiqueta): `Included` /
  «Incluido», `Candidate` / «Candidato», `Extra` / «Extra», `Discarded` / «Descartado». Los
  descartados no se borran: se les cambia el estado.
- `Rationale__c`: área de texto largo, opcional (por qué está el libro en la lista).
- `Notes__c`: área de texto largo, opcional.
- Un mismo libro no puede estar dos veces en la misma lista.

### Hilo — `Book_List_Thread__c`

- Tema que cruza fases (p. ej. «autoras» o «España»). Master-detail a `Book_List__c`.
- `Name`: obligatorio, único dentro de la lista.
- `Description__c`: área de texto largo, opcional.

### Unión hilo–item — `Book_List_Thread_Item__c`

- Unión N:M entre hilo e item. Master-detail a `Book_List_Thread__c` y master-detail a
  `Book_List_Item__c`.
- `Order__c`: número entero (6,0), opcional; si está relleno, mayor que 0 y único dentro del
  hilo (ver «Números de orden y posición»).
- Un mismo item no puede estar dos veces en el mismo hilo.

### «Dialoga con» — `Book_List_Item_Link__c`

- Dos items de la lista que dialogan entre sí.
- Master-detail a `Book_List__c` (decisión del owner, para que se borre con la lista y
  herede sus permisos como los demás objetos de la lista).
- Dos lookups a `Book_List_Item__c`, los dos con «borrar el valor» (no «no permitir
  borrado»: decisión del owner, ver «Borrado»). Los dos son obligatorios para el usuario:
  como un lookup obligatorio en la plataforma solo admite «no permitir borrado», la
  obligatoriedad la impone la app con mensaje propio en castellano, también por API.
- Los dos items son de la lista de su master-detail.
- `Note__c`: área de texto largo, opcional.
- Simétrico: «A dialoga con B» es lo mismo que «B dialoga con A». El mismo par no puede
  registrarse dos veces, en ningún orden. La clave única lleva los dos Ids ordenados para
  que A|B y B|A coincidan (decisión del owner).

### Campos de relación (decisión del owner)

| Objeto                     | Campo          | Etiqueta          | Tipo          | Relación          | Etiqueta en el padre |
| -------------------------- | -------------- | ----------------- | ------------- | ----------------- | -------------------- |
| `Book_List_Phase__c`       | `Book_List__c` | Lista             | master-detail | `Phases`          | Fases                |
| `Book_List_Lane__c`        | `Book_List__c` | Lista             | master-detail | `Lanes`           | Carriles             |
| `Book_List_Item__c`        | `Book_List__c` | Lista             | master-detail | `Items`           | Libros               |
| `Book_List_Item__c`        | `Book__c`      | Libro             | lookup        | `Book_List_Items` | Listas               |
| `Book_List_Item__c`        | `Phase__c`     | Fase              | lookup        | `Items`           | Libros               |
| `Book_List_Item__c`        | `Lane__c`      | Carril            | lookup        | `Items`           | Libros               |
| `Book_List_Thread__c`      | `Book_List__c` | Lista             | master-detail | `Threads`         | Hilos                |
| `Book_List_Thread_Item__c` | `Thread__c`    | Hilo              | master-detail | `Thread_Items`    | Libros               |
| `Book_List_Thread_Item__c` | `Item__c`      | Libro de la lista | master-detail | `Thread_Items`    | Hilos                |
| `Book_List_Item_Link__c`   | `Book_List__c` | Lista             | master-detail | `Item_Links`      | Diálogos             |
| `Book_List_Item_Link__c`   | `Item_A__c`    | Libro A           | lookup        | `Links_As_A`      | Dialoga con (A)      |
| `Book_List_Item_Link__c`   | `Item_B__c`    | Libro B           | lookup        | `Links_As_B`      | Dialoga con (B)      |

- Un item muestra dos listas relacionadas de «dialoga con», una por cada lado del par
  (consecuencia aceptada de guardar la relación como par).
- API names de los campos simples (decisión del owner): `Description__c`, `Version__c`,
  `Order__c`, `Position__c`, `Inclusion_Status__c`, `Rationale__c`, `Notes__c`, `Note__c`.

### Cómo se comparan los nombres (decisión del owner)

- `Book_List__c.Name` (único en toda la app): igual que colección, saga y universo. Se
  quitan los espacios de los extremos; vacío → «El nombre es obligatorio.». Al comparar no
  cuentan mayúsculas, acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni
  espacios de los extremos; los interiores sí cuentan.
- `Name` de fase, carril e hilo (único dentro de su lista): igual que las ubicaciones
  (habitación, estantería, balda). Se quitan los espacios de los extremos; vacío → «El
  nombre es obligatorio.». Al comparar no cuentan mayúsculas ni espacios de los extremos;
  **los acentos y los espacios interiores sí cuentan** («Iniciación» e «Iniciacion» pueden
  convivir en la misma lista).
- En ambos casos: si una misma carga trae dos nombres iguales, se guarda el primero y se
  rechaza el siguiente. En listas distintas el nombre puede repetirse. Una fase, un carril
  y un hilo de la misma lista sí pueden llamarse igual entre sí (objetos distintos).

### Números de orden y posición (decisión del owner)

- `Book_List_Phase__c.Order__c`, `Book_List_Item__c.Position__c` y
  `Book_List_Thread_Item__c.Order__c` son EXCLUSIVAMENTE enteros mayores que 0 (de 1 a
  999 999): tipo número (6,0). Sustituye al número (6,2) de la petición inicial; desaparece
  el «3,5 entre el 3 y el 4».
- Un 0, un negativo o un número con decimales se rechaza con mensaje propio en ese campo,
  también por API. No se redondea: un 3,5 por API se rechaza, no se convierte en 4.
- Para meter un libro entre otros dos hay que renumerar a mano (numerar de 10 en 10 para
  dejar huecos es solo una costumbre de uso, no una regla de la app).
- Unicidad: el orden de la fase es único dentro de la lista; la posición del item es única
  dentro de la lista; el orden del libro del hilo, si está relleno, es único dentro del
  hilo (los vacíos no cuentan: puede haber muchos sin orden en el mismo hilo). Si una misma
  carga trae dos repetidos, se guarda el primero y se rechaza el siguiente.

### Qué se puede cambiar después de crear (decisión del owner)

Todos los master-detail son no reasignables (como en Libro-Autor y Libro-Edición): para
corregirlos hay que borrar el registro y crearlo de nuevo.

| Registro          | No se puede cambiar            | Sí se puede cambiar (y vuelve a comprobarse al guardar)                                                                                    |
| ----------------- | ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Lista             | —                              | nombre (único en toda la app), descripción, versión                                                                                        |
| Fase              | la lista                       | nombre (único en la lista), orden (entero > 0, único en la lista), descripción                                                             |
| Carril, hilo      | la lista                       | nombre (único en la lista), descripción                                                                                                    |
| Libro de la lista | la lista                       | libro (no repetido en la lista), fase y carril (de la misma lista), posición (entero > 0, única en la lista), estado, justificación, notas |
| Libro del hilo    | el hilo y el libro de la lista | orden (entero > 0 si está relleno, único en el hilo)                                                                                       |
| Diálogo           | la lista                       | Libro A y Libro B (obligatorios, de la lista del diálogo, distintos entre sí, par no repetido en ningún orden), nota                       |

### Claves únicas (decisión del owner)

Patrón del proyecto: campo de texto marcado único (sensible a mayúsculas), rellenado por el
sistema en cada guardado; cualquier valor escrito a mano o cargado por API se sobrescribe.
La marca de único es solo una red de seguridad: los rechazos los hace la app con los
mensajes propios. Los Ids, de 18 caracteres.

| Objeto                     | Campo             | Etiqueta          | Contenido                                                              |
| -------------------------- | ----------------- | ----------------- | ---------------------------------------------------------------------- |
| `Book_List_Phase__c`       | `Unique_Key__c`   | Clave única       | Id de la lista `\|` nombre en minúsculas, sin espacios en los extremos |
| `Book_List_Phase__c`       | `Order_Key__c`    | Clave de orden    | Id de la lista `\|` orden (entero, sin decimales)                      |
| `Book_List_Lane__c`        | `Unique_Key__c`   | Clave única       | Id de la lista `\|` nombre en minúsculas, sin espacios en los extremos |
| `Book_List_Thread__c`      | `Unique_Key__c`   | Clave única       | Id de la lista `\|` nombre en minúsculas, sin espacios en los extremos |
| `Book_List_Item__c`        | `Unique_Key__c`   | Clave única       | Id de la lista `\|` Id del libro                                       |
| `Book_List_Item__c`        | `Position_Key__c` | Clave de posición | Id de la lista `\|` posición (entero, sin decimales)                   |
| `Book_List_Thread_Item__c` | `Unique_Key__c`   | Clave única       | Id del hilo `\|` Id del item                                           |
| `Book_List_Thread_Item__c` | `Order_Key__c`    | Clave de orden    | Id del hilo `\|` orden; vacía si no hay orden                          |
| `Book_List_Item_Link__c`   | `Unique_Key__c`   | Clave única       | el menor `\|` el mayor de los Ids de los dos items                     |

- Si falta una parte de la clave, o el número no es válido, la clave queda vacía.
- `Book_List__c` no lleva clave: su nombre único funciona como el de `Collection__c`.

### Título del libro en libro del hilo y diálogo (decisión del owner)

El `Name` del item es un número (`LI-00001`), así que los lookups a item muestran ese
número, no el título; el buscador de esos lookups busca por `LI-…` (limitación aceptada).
Para que se vea el libro, se añaden tres campos de solo lectura:

| Objeto                     | Campo             | Etiqueta | Muestra                                      |
| -------------------------- | ----------------- | -------- | -------------------------------------------- |
| `Book_List_Thread_Item__c` | `Book_Title__c`   | Título   | el título (`Name`) del libro de su `Item__c` |
| `Book_List_Item_Link__c`   | `Book_A_Title__c` | Título A | el título del libro de `Item_A__c`           |
| `Book_List_Item_Link__c`   | `Book_B_Title__c` | Título B | el título del libro de `Item_B__c`           |

- Siempre muestran el título actual: si cambia el título del libro o el libro del item, se
  ve ya cambiado sin editar el registro. Si el lookup está vacío, el campo está vacío.
- No son editables ni se pueden cargar por API.

### Reglas que cruzan registros

- La fase y el carril de un item son de la misma lista que el item.
- En la unión hilo–item, el hilo y el item son de la misma lista.
- En «dialoga con», los dos items son de la misma lista y no son el mismo item.

### Mensajes (decisión del owner)

Al guardar (desde la interfaz o por API/cargas de datos), en el campo indicado:

| Objeto                    | Cuándo                                 | Campo         | Mensaje                                               |
| ------------------------- | -------------------------------------- | ------------- | ----------------------------------------------------- |
| Lista, fase, carril, hilo | nombre vacío                           | `Name`        | El nombre es obligatorio.                             |
| Lista                     | nombre repetido                        | `Name`        | Ya existe una lista con ese nombre.                   |
| Fase                      | nombre repetido en la lista            | `Name`        | Ya existe una fase con ese nombre en esta lista.      |
| Fase                      | orden no válido (0, negativo, decimal) | `Order__c`    | El orden debe ser un número entero mayor que 0.       |
| Fase                      | orden repetido en la lista             | `Order__c`    | Ya existe una fase con ese orden en esta lista.       |
| Carril                    | nombre repetido en la lista            | `Name`        | Ya existe un carril con ese nombre en esta lista.     |
| Hilo                      | nombre repetido en la lista            | `Name`        | Ya existe un hilo con ese nombre en esta lista.       |
| Libro de la lista         | libro repetido en la lista             | `Book__c`     | Este libro ya está en esta lista.                     |
| Libro de la lista         | posición no válida                     | `Position__c` | La posición debe ser un número entero mayor que 0.    |
| Libro de la lista         | posición repetida en la lista          | `Position__c` | Ya hay un libro en esa posición en esta lista.        |
| Libro de la lista         | fase de otra lista                     | `Phase__c`    | La fase tiene que ser de esta lista.                  |
| Libro de la lista         | carril de otra lista                   | `Lane__c`     | El carril tiene que ser de esta lista.                |
| Libro del hilo            | item de otra lista que el hilo         | `Item__c`     | El libro tiene que ser de la misma lista que el hilo. |
| Libro del hilo            | item repetido en el hilo               | `Item__c`     | Este libro ya está en este hilo.                      |
| Libro del hilo            | orden no válido                        | `Order__c`    | El orden debe ser un número entero mayor que 0.       |
| Libro del hilo            | orden repetido en el hilo              | `Order__c`    | Ya hay un libro con ese orden en este hilo.           |
| Diálogo                   | Libro A vacío                          | `Item_A__c`   | Indica el libro A.                                    |
| Diálogo                   | Libro B vacío                          | `Item_B__c`   | Indica el libro B.                                    |
| Diálogo                   | Libro A de otra lista                  | `Item_A__c`   | El libro A tiene que ser de esta lista.               |
| Diálogo                   | Libro B de otra lista                  | `Item_B__c`   | El libro B tiene que ser de esta lista.               |
| Diálogo                   | A y B son el mismo item                | `Item_B__c`   | Un libro no puede dialogar consigo mismo.             |
| Diálogo                   | par ya registrado, en cualquier orden  | `Item_B__c`   | Estos dos libros ya dialogan en esta lista.           |

Al borrar directamente (error del registro, no de un campo):

| Objeto            | Cuándo                | Mensaje                                                                                                     |
| ----------------- | --------------------- | ----------------------------------------------------------------------------------------------------------- |
| Fase              | tiene libros          | No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra fase antes de borrarla.     |
| Carril            | tiene libros          | No se puede borrar este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de borrarlo. |
| Libro de la lista | está en algún diálogo | No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus diálogos.               |
| Libro (`Book__c`) | está en alguna lista  | No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.        |

- Un solo error por campo (Salesforce solo conserva uno). Si coinciden varios en el mismo
  campo, sale solo el primero de este orden: números, «no válido» antes que «repetido» (un
  número no válido no se comprueba como repetido); `Item__c` del libro del hilo, «otra
  lista» antes que «repetido»; `Item_B__c` del diálogo, «vacío» → «otra lista» → «el
  mismo» → «par repetido». Errores en campos distintos se muestran a la vez.
- Obligatorios de la plataforma, con su mensaje genérico (como `Copy__c` y el estado de
  lectura del libro): `Book_List_Item__c.Book__c`, `Book_List_Item__c.Position__c`,
  `Book_List_Item__c.Inclusion_Status__c` y `Book_List_Phase__c.Order__c` (y los
  master-detail). Solo `Item_A__c` e `Item_B__c` llevan mensaje propio de obligatorio.

### Interfaz (decisión del owner; se da por buena con el deploy, sin `On review`)

Diseños de página, cada uno con una sección «Información» con estos campos en este orden
(Número y los títulos, solo lectura):

| Diseño            | Campos                                                                                  |
| ----------------- | --------------------------------------------------------------------------------------- |
| Lista             | Nombre, Versión, Descripción                                                            |
| Fase              | Nombre, Lista, Orden, Descripción                                                       |
| Carril            | Nombre, Lista, Descripción                                                              |
| Libro de la lista | Número, Lista, Libro, Posición, Estado de inclusión, Fase, Carril, Justificación, Notas |
| Hilo              | Nombre, Lista, Descripción                                                              |
| Libro del hilo    | Número, Hilo, Libro de la lista, Título, Orden                                          |
| Diálogo           | Número, Lista, Libro A, Título A, Libro B, Título B, Nota                               |

Listas relacionadas (orden de filas: el de la plataforma, sin ordenación propia):

| En el diseño de              | Lista relacionada | Columnas                                                   |
| ---------------------------- | ----------------- | ---------------------------------------------------------- |
| Lista                        | Fases             | Nombre, Orden                                              |
| Lista                        | Carriles          | Nombre                                                     |
| Lista                        | Libros            | Número, Posición, Libro, Estado de inclusión, Fase, Carril |
| Lista                        | Hilos             | Nombre                                                     |
| Lista                        | Diálogos          | Número, Título A, Título B                                 |
| Fase                         | Libros            | Número, Posición, Libro, Estado de inclusión, Carril       |
| Carril                       | Libros            | Número, Posición, Libro, Estado de inclusión, Fase         |
| Hilo                         | Libros            | Número, Orden, Título                                      |
| Libro de la lista            | Hilos             | Número, Hilo, Orden                                        |
| Libro de la lista            | Dialoga con (A)   | Número, Título B, Nota                                     |
| Libro de la lista            | Dialoga con (B)   | Número, Título A, Nota                                     |
| Libro (`Book__c`, existente) | Listas            | Número, Lista, Posición, Estado de inclusión               |

- `Inclusion_Status__c` es una lista de selección restringida: por API solo se admiten
  `Included`, `Candidate`, `Extra` y `Discarded` (como el rol de Libro-Autor).
- Siete pestañas nuevas (una por objeto), visibles en `LibraryManager` (`Visible`, como las
  demás), con estos iconos (nombres comprobados en el plugin de `sf`; ninguno lo usa otra
  pestaña de la app):

  | Pestaña            | Icono                    |
  | ------------------ | ------------------------ |
  | Listas             | `Custom18: Form`         |
  | Fases              | `Custom26: Flag`         |
  | Carriles           | `Custom73: Highway Sign` |
  | Libros de la lista | `Custom11: Star`         |
  | Hilos              | `Custom12: Circle`       |
  | Libros del hilo    | `Custom7: Square`        |
  | Diálogos           | `Custom14: Hands`        |

### Borrado de una lista

- Al borrar una lista se van con ella sus fases, carriles, items, hilos, uniones y
  «dialoga con» (decisión del owner). Nada de lo que está dentro de la lista impide ese
  borrado.
- Motivo del diseño (análisis presentado al owner y aceptado): con «no permitir borrado»
  en los lookups internos de la lista, un «dialoga con» sin master-detail no se borra en
  cascada y bloquearía borrar los items, y por tanto la lista. Que la plataforma bloquee
  también una restricción entre registros que se borran en la misma cascada (item → fase o
  carril) no se ha comprobado. Por eso los lookups internos usan «borrar el valor» y los
  bloqueos de borrado directo los hace la app.
- Bloqueos de borrado directo, con mensaje propio en castellano como error del registro:
  - una fase que tenga items;
  - un carril que tenga items;
  - un item que esté en algún «dialoga con» (en cualquiera de los dos lados).
    Estos bloqueos solo actúan al borrar el registro directamente, no cuando se borra por la
    cascada de su lista.
- Un libro (`Book__c`) que está en alguna lista no se puede borrar (decisión del owner):
  al intentar borrarlo (desde la interfaz o por API/cargas de datos), si al menos un
  `Book_List_Item__c` tiene ese libro en `Book__c` (en cualquier estado, también
  Descartado), el borrado se impide con «No se puede borrar este libro porque está en
  alguna lista. Quítalo de esas listas antes de borrarlo.», como error del registro (no de
  un campo). La restricción «no permitir borrado» de `Book_List_Item__c.Book__c` queda como
  red de seguridad.
- Si el libro tiene ediciones y además está en listas, solo se muestra el mensaje de
  ediciones que ya existe; al quitar las ediciones y reintentar, sale el de listas.
- Un libro sin ediciones ni listas se borra como hoy (y con él sus Libro-Autor).
- Borrar directamente un item sin diálogos se permite, y se borran con él sus libros del
  hilo (master-detail). Borrar un hilo borra sus libros del hilo; los items no cambian.
  Borrar un diálogo no cambia los items.
- Una fase o un carril sin items se borra con normalidad.

### Limitación conocida: restaurar desde la papelera (decisión del owner)

- Las reglas se comprueban al crear y al editar, no al restaurar desde la papelera. Si al
  restaurar un registro otro ya tiene el mismo nombre, orden, posición, libro o par dentro
  de su lista o hilo, la marca de único de su clave impide restaurarlo con el error
  genérico de la plataforma, no con el mensaje propio. Una lista restaurada cuyo nombre ya
  usa otra lista se restaura sin comprobarlo (la lista no lleva clave). Se documenta, no se
  resuelve (como en `Book__c` y `Book_Edition__c`).

### Comprobación (decisión del owner)

- Tests Apex, escritos por `test-writer` antes de la implementación, con cobertura ≥ 90 %
  por clase. Cubren cada regla de este spec: obligatorios con mensaje propio, recorte y
  comparación de nombres, unicidades (también en lote de 200 y con repetidos en la misma
  carga), números no válidos (0, negativo, decimal), reglas de misma lista, diálogo
  consigo mismo, par repetido en los dos órdenes, recálculo de claves, títulos de solo
  lectura, cada bloqueo de borrado con su mensaje exacto, y el borrado en cascada de una
  lista completa con fases, carriles, items, hilos, libros del hilo y diálogos.
- Lo visual se da por bueno con el deploy sin errores.
- Sin registros de prueba manuales en la org.

## Constraints

- API names en inglés, etiquetas en castellano.
- Lo visual (pestañas, diseños, listas relacionadas) se da por bueno con el deploy, sin
  dejar ninguna tarea `On review` (decisión del owner).
- `LibraryManager` (decisión del owner): los siete objetos con crear, leer, editar y
  borrar, sin «ver todo» ni «modificar todo». Campos: las claves y los tres títulos, solo
  lectura; los opcionales (`Description__c` de lista, fase, carril e hilo;
  `Book_List__c.Version__c`; `Book_List_Item__c.Phase__c`, `Lane__c`, `Rationale__c`,
  `Notes__c`; `Book_List_Thread_Item__c.Order__c`; `Book_List_Item_Link__c.Item_A__c`,
  `Item_B__c`, `Note__c`), leer y editar; los obligatorios y los master-detail, sin entrada
  (la plataforma no la admite). Entrada de pestaña `Visible` para cada pestaña nueva.

- Nombre único de la lista: se resuelve como `Collection__c`, `Saga__c` y `Universe__c`
  (hoy, `RecordNameUniqueness`); la clase ya existe en `force-app/`.
- Nombre único dentro de la lista: se resuelve como las ubicaciones (hoy,
  `LocationHandler`), con acentos que cuentan.
- Las claves de unicidad siguen el patrón de `Book_Author__c` / `Book_Edition__c` y de las
  ubicaciones.

## Impact on existing behaviour

- `Book__c` — «No se puede borrar si tiene ediciones» → se respeta y tiene prioridad: si el
  libro tiene ediciones, sale solo ese mensaje. Se añade un segundo bloqueo de borrado
  («está en alguna lista»). `BookTrigger` ya tiene before delete (ediciones) y before
  insert/update (título y saga): las reglas al guardar no cambian.
- `Book__c` — «Al borrar el libro se borran sus Libro-Autor» → sigue igual para un libro
  sin ediciones ni listas; un libro en alguna lista no se borra y sus Libro-Autor se quedan.
- `Book__c` — título obligatorio y no único → los títulos que muestran los campos de solo
  lectura pueden repetirse entre libros distintos; no afecta a ninguna regla (la unicidad
  del item compara el Id del libro, no el título).
- `Collection__c`, `Saga__c`, `Universe__c` — «Nombre único» compara solo con registros del
  mismo objeto → una lista puede llamarse igual que una colección, saga o universo.
- `Book_Author__c`, `Book_Edition__c`, `Edition__c`, `Copy__c` y ubicaciones — ninguno
  documentado que cambie.
- Este análisis parte de `docs/behaviour/` y de lo revisado en `force-app/`; no es un
  análisis de impacto completo.

## Acceptance (feature-level)

- Deploy a `biblioteca` sin errores con los siete objetos, sus campos, claves, títulos,
  pestañas, diseños, listas relacionadas (también «Listas» en el diseño de Libro) y
  `LibraryManager`.
- Tests Apex en verde con cobertura ≥ 90 % por clase, cubriendo lo que dice «Comprobación».
- Al borrar una lista con fases, carriles, items, hilos, libros del hilo y diálogos, se
  borra todo sin error (comprobado por test).
- Borrar una fase o un carril con items, un item con diálogos o un libro que está en alguna
  lista falla con el mensaje propio exacto (comprobado por test).
- Lo visual se da por bueno con el deploy, sin `On review`.
- `docs/behaviour/` actualizado: un fichero nuevo por cada objeto nuevo y `Book__c.md` con
  su nuevo bloqueo de borrado y la limitación conocida de la papelera donde aplique.

## Open questions

<!-- Ninguna. -->
