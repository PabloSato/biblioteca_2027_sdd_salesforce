# Spec — 015 feat/book-default-edition

Status: In progress

## Goal (the destination)

Cada libro con ediciones tiene siempre exactamente una edición por defecto: la que lo
representa cuando una pantalla necesita enseñar una sola portada. La marca va en el vínculo
Libro-Edición y el sistema la mantiene sola; un libro sin ediciones no tiene ninguna.

## In scope

- Un campo Checkbox «Por defecto» (`Is_Default__c`) en `Book_Edition__c`, editable a mano.
- Su mantenimiento automático en Apex, siguiendo el patrón de triggers y handlers del repo,
  en operaciones de uno o varios registros a la vez.
- El cumplimiento de las reglas también cuando los vínculos se borran en cascada con su
  edición, incluido el borrado automático de la edición al perder su última copia.
- El marcado de los datos que ya existen, con un script de Apex anónimo guardado en el repo.
- La entrada del campo en el permission set `LibraryManager`, con lectura y edición.

## Out of scope

- Restaurar desde la papelera vínculos o ediciones: no se usa, y no corrige la marca. Se
  documenta como limitación conocida: un libro puede quedar con dos marcados o con ninguno;
  se corrige al crear, editar o borrar cualquier vínculo de ese libro, o relanzando el script
  de datos existentes.
- El campo en el page layout de Libro-Edición, en sus listas relacionadas (fichas de Libro y
  de Edición), en páginas Lightning o en list views: el dueño lo edita con «Show all data» de
  la extensión Salesforce Inspector, que no depende del layout.
- Entrada en `LibraryReader`: ya lee todos los campos en solo lectura.
- Enseñar la portada por defecto en alguna pantalla (ficha del libro, listas, LWC): esta
  feature solo deja decidido cuál es; usarla en la interfaz es otra feature.

## Requirements — observable behaviour

### Modelo que interviene (estado actual)

- `Book__c` (Libro): la obra. Puede existir sin ediciones.
- `Edition__c` (Edición): una publicación concreta; tiene la portada. Solo existe mientras
  tenga al menos una copia: al borrar o mover su última copia, se borra sola.
- `Copy__c` (Copia): el ejemplar físico de una edición.
- `Book_Edition__c` (Libro-Edición, «el vínculo»): une un libro con una edición, N:M.
  `Edition__c` es master-detail sin reparenting (borrar la edición borra sus vínculos, sin
  lanzar sus triggers); `Book__c` es un lookup obligatorio que no permite borrar un libro con
  ediciones y que sí se puede cambiar. El mismo libro no puede estar dos veces en una edición.
- Antología: una edición con varios libros. Puede ser la edición por defecto de uno de sus
  libros y no de otro; por eso la marca va en el vínculo y no en la edición.

### Campo «Por defecto»

- `Book_Edition__c.Is_Default__c`: Checkbox, etiqueta «Por defecto», editable a mano.

### Reglas

1. Todo libro con ediciones tiene exactamente un vínculo marcado. Un libro sin ediciones no
   tiene ninguno.
2. El primer vínculo de un libro queda marcado solo. Si se crean a la vez varios vínculos sin
   marcar de un libro que no tenía ninguno (por ejemplo, en una carga), queda marcado el más
   antiguo de ellos.
3. Al añadir más vínculos sin marcar a un libro, el que estaba marcado se mantiene. Las altas
   con `BookService` crean los vínculos sin marcar.
4. Al marcar otro a mano, el anterior se desmarca solo. Crear un vínculo ya marcado en un
   libro que tiene otro marcado cuenta como marcar a mano: el nuevo se queda con la marca y el
   anterior se desmarca solo.
5. Al desmarcar el marcado sin marcar otro, la marca pasa al más antiguo de los demás. Si es
   el único, se vuelve a marcar solo.
6. Al borrar el marcado, la marca pasa al más antiguo de los que quedan. También cuando el
   vínculo se borra en cascada con su edición, incluido el borrado automático de la edición
   al perder su última copia, y cuando se borra a mano una edición sin copias.

- Al crear, editar (aunque solo cambie otro campo) o borrar un vínculo, su libro, y el de
  origen si cambia de libro, quedan cumpliendo la regla 1, aunque antes no la cumplieran (por
  ejemplo, tras restaurar algo de la papelera).
- Todas las reglas funcionan con varios registros a la vez, en lotes de 200, también con
  antologías y con varios libros afectados en la misma operación.
- Si el mantenimiento de la marca falla, falla la operación entera (crear, editar o borrar el
  vínculo; borrar o mover la copia; borrar la edición; el alta con `BookService`) con el
  mensaje de la plataforma, sin texto propio, como «Lo tengo» en la 014. Ningún libro queda
  con dos marcados ni, teniendo ediciones, con ninguno.

### Varios vínculos del mismo libro marcados en una operación

- Si en una misma operación (inserción o actualización) quedan marcados a mano dos o más
  vínculos del mismo libro, gana el más antiguo de ellos según el criterio de «el más
  antiguo»; los demás de esa operación quedan desmarcados, y el que estaba marcado antes se
  desmarca solo (regla 4). La operación no falla. Al crear varios a la vez empatan en fecha y
  gana el de Id menor, que en la práctica es el primero de la carga.

### Cambio de libro de un vínculo

- Libro de destino con un vínculo marcado: el vínculo que llega queda desmarcado y el destino
  conserva el suyo (como la regla 3), aunque el vínculo viniera marcado.
- Excepción: si en el mismo guardado se cambia el libro y `Is_Default__c` pasa de
  false a true, cuenta como marcado a mano (regla 4): el vínculo que llega queda marcado y el
  que estaba marcado en el destino se desmarca solo.
- Libro de destino sin otros vínculos: el vínculo que llega queda marcado solo (regla 2),
  aunque viniera desmarcado.
- Libro de origen: si el vínculo que se va era su marcado, la marca pasa al más antiguo de los
  que le quedan (como la regla 6); si no le queda ninguno, se queda sin marca.

### Criterio de «el más antiguo»

- «El más antiguo» es el vínculo con la fecha de creación (`CreatedDate`) del propio vínculo
  más antigua, no la de su edición. A igual fecha (la plataforma no guarda fracciones de
  segundo, así que los vínculos creados juntos empatan), gana el de Id menor.

### Datos que ya existen

- Cada libro que ya tenga ediciones queda con un vínculo marcado: el más antiguo.
- Se hace con un script de Apex anónimo, guardado en el repo, que se lanza una vez con
  `sf apex run`. Reutiliza la misma clase que los triggers, sin duplicar la lógica.
- Recorre todos los libros con vínculos: si un libro no tiene ninguno marcado, marca el más
  antiguo; si tiene varios marcados, deja solo el más antiguo de los marcados. No toca los
  libros con exactamente uno marcado ni los libros sin ediciones, así que se puede relanzar sin
  efectos secundarios.
- Si hay más de 10 000 libros, falla sin cambiar nada y avisa, como el script de la 014.

### Acceso

- `LibraryManager` lleva la entrada del campo con lectura y edición: el dueño lo marca a mano
  con «Show all data» de Salesforce Inspector, que usa la API y respeta los permisos de campo.
- `LibraryReader` no lleva entrada propia.
- Ningún page layout, lista relacionada, página Lightning ni list view cambia.

## Constraints

- API names en inglés, etiquetas en español.
- Lógica en Apex, siguiendo el patrón de triggers y handlers del repo.

## Impact on existing behaviour

- `Book_Edition__c` — «Un libro solo una vez en cada edición» (before insert/update): la
  nueva lógica convive con esta regla en el mismo trigger, sin cambiarla.
- `Book_Edition__c` — «Recalcula «Lo tengo» de su libro» (after insert/update/delete): mismo
  trigger y mismos eventos; las dos lógicas conviven.
- `Copy__c` — «Al borrar o mover la última copia se borra su edición»: borra la edición y sus
  vínculos en cascada sin lanzar los triggers de Libro-Edición. «Lo tengo» lo resuelve
  recalculando desde el trigger de Copia antes de borrar la edición. → La regla 6 tiene que
  cumplirse en ese borrado.
- `Edition__c` — «Al borrar la edición se borran sus Libro-Edición» y «No se puede borrar si
  tiene copias»: una edición solo se puede borrar a mano si no tiene copias; sus vínculos se
  borran en cascada sin triggers. → La regla 6 tiene que cumplirse también aquí.
- `Edition__c` / `Book__c` — altas con `BookService`: crean vínculos de uno o varios libros a
  la vez; las reglas 2 y 3 se aplican en la misma transacción.
- `Book__c` — «No se puede borrar si tiene ediciones»: un libro con vínculos no se borra.

## Acceptance (feature-level)

- Al crear el primer vínculo de un libro, queda marcado aunque llegue sin marcar.
- Al añadir a un libro otra edición sin marcar, el marcado sigue siendo el que era.
- Al crear un vínculo marcado, o al marcar otro a mano, ese queda marcado y el anterior se
  desmarca.
- Al desmarcar el marcado, la marca pasa al más antiguo de los demás; si es el único, vuelve a
  quedar marcado.
- Al borrar el vínculo marcado, la marca pasa al más antiguo de los que quedan.
- Al borrar o mover la última copia de una edición, la edición se borra sola y, en cada libro
  cuyo marcado era el de esa edición, la marca pasa al más antiguo de los que le quedan; un
  libro que se queda sin vínculos no tiene marca. Igual al borrar a mano una edición sin
  copias.
- En una antología, cada libro conserva su propio marcado: la antología puede ser la marcada
  de un libro y no de otro.
- Si se marcan a la vez dos vínculos del mismo libro, queda marcado solo el más antiguo de
  ellos.
- Al cambiar de libro un vínculo, el libro de destino conserva su marcado (salvo que en el
  mismo guardado se marque a mano el que llega) o, si no tenía vínculos, queda marcado el que
  llega; el libro de origen pasa la marca al más antiguo que le queda.
- Al dar de alta con `BookService` una edición de varios libros, cada libro sin ediciones
  previas queda con esa edición marcada y los que ya tenían conservan la suya.
- Las operaciones de 200 vínculos o copias a la vez cumplen todas las reglas.
- Tras lanzar el script de datos existentes, todo libro con ediciones tiene exactamente un
  vínculo marcado, el más antiguo; relanzarlo no cambia nada.
- Un usuario con `LibraryManager` puede leer y editar el campo.

## Open questions
