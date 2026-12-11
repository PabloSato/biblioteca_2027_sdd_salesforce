# Spec — 004 feat/book-saga-universe

Status: In progress

## Goal (the destination)

Cada libro (`Book__c`) puede pertenecer a una saga, con su posición dentro de ella, o, si no
tiene saga, a un universo propio; y el libro muestra siempre su universo efectivo (el de la
saga si tiene saga, si no el suyo). Los datos se mantienen coherentes: posición obligatoria
y única dentro de la saga, sin universo propio cuando hay saga, y sin poder borrar sagas o
universos que tengan libros.

## In scope

- Campos nuevos en `Book__c`: Saga, Nº en la saga, Universo propio, Universo (el universo
  efectivo) y la clave única interna.
- Reglas de coherencia entre Saga, Nº en la saga y Universo propio del libro.
- Unicidad del Nº en la saga dentro de la misma saga.
- Bloqueo del borrado de una saga o de un universo que tengan libros.
- Diseño de página de Libro (sección «Saga y universo») y listas relacionadas «Libros» en los
  diseños de Saga y de Universo.
- Permisos de los campos nuevos en el permission set `LibraryManager`.
- Documentación de comportamiento (`docs/behaviour/`) de `Book__c`, `Saga__c` y
  `Universe__c`, incluida la limitación conocida al restaurar desde la papelera.
- Cambio de etiqueta de `Book__c.Is_Comic__c`: de «Es cómic» a «Cómic».

## Out of scope

- Cualquier cambio en `Saga__c` o `Universe__c` que no sea el bloqueo de borrado por libros
  y la lista relacionada «Libros» en su diseño de página.
- Ediciones (`Edition__c`) y cualquier otro objeto no citado.
- Mostrar en la página de Universo los libros que le pertenecen a través de sus sagas.
- Comprobar las reglas al restaurar un libro desde la papelera (ver «Limitación conocida»).
- Página de registro Lightning con campos condicionales para Libro (mostrar un solo
  «Universo» según tenga o no saga): decisión del owner, se hará más adelante junto con las
  páginas de los demás objetos, no en esta rama.

## Requirements — observable behaviour

### Campos nuevos en `Book__c`

- **Saga** (`Saga__c`) — lookup opcional a `Saga__c`. Relación `Books`, etiqueta «Libros»
  en la saga.
- **Nº en la saga** (`Saga_Number__c`) — número con 2 decimales y hasta 4 cifras enteras
  (Number(6,2)). Posición del libro en su saga; admite saltos y decimales (1, 2, 2.5, 7).
- **Universo propio** (`Universe__c`) — lookup opcional a `Universe__c`. Relación `Books`,
  etiqueta «Libros» en el universo. Solo para libros sin saga: un libro con saga toma el
  universo de su saga. Etiqueta «Universo propio» y texto de ayuda exacto: «Solo para
  libros sin saga: un libro de una saga toma el universo de su saga» (decisión del owner en
  la replanificación; antes se llamaba «Universo» y no tenía texto de ayuda).
- **Universo** (`Effective_Universe__c`) — el universo efectivo del libro. Etiqueta
  «Universo» (decisión del owner en la replanificación; antes «Universo efectivo»). El API
  name no cambia. Sin texto de ayuda (decisión del owner). Fórmula de texto con HYPERLINK que
  muestra el nombre del universo y enlaza a su registro. Si el libro tiene saga: el universo de la saga (vacío si la saga no
  tiene universo). Si no tiene saga: el universo del propio libro. Si no hay ninguno: vacía.
  El texto visible es solo el nombre del universo; el enlace lleva al registro del universo y
  se abre en la misma pestaña (`_self`), como al pulsar un lookup. Como es una fórmula, refleja
  siempre el estado actual: si cambia el universo de la saga o el nombre del universo, el
  libro lo muestra ya cambiado sin tener que editarlo.
- **Clave única** (`Unique_Key__c`) — texto de 100, Unique, distingue mayúsculas,
  mantenida por el sistema (mismo patrón que `Unique_Key__c` de `Room__c`, `Bookcase__c` y
  `Shelf__c`). Formato: Id de la saga de 18 caracteres, `|` y el Nº en la saga con punto
  decimal y siempre 2 decimales, sea cual sea el idioma o la configuración regional del
  usuario (2.5 → `a0B5g00000AbCdEFGH|2.50`; 0 → `…|0.00`; 7 → `…|7.00`). Vacía si el libro no
  tiene saga. Se recalcula en cada guardado (crear o editar), así que cualquier valor escrito
  a mano o cargado por API se sobrescribe siempre; si el guardado falla por un error, el
  libro no se guarda y la clave no cambia.

### Reglas al guardar un libro

Se aplican al crear o editar un libro, desde la interfaz o por API/cargas de datos. Cada
error sale en el campo indicado. Si un libro incumple reglas en campos distintos, se
muestran todos esos errores juntos, no solo el primero. En un mismo campo sale como mucho
un error, porque Salesforce solo conserva uno por campo (decisión del owner, tarea 01): sin
saga solo se comprueba «El número en la saga solo se puede indicar…» (la regla del número
negativo solo se aplica con saga), y un número negativo no se comprueba como repetido.

| Regla                                                                                      | Campo del error | Mensaje exacto                                                                        |
| ------------------------------------------------------------------------------------------ | --------------- | ------------------------------------------------------------------------------------- |
| Con saga, el Nº en la saga es obligatorio.                                                 | Nº en la saga   | «Si el libro pertenece a una saga, indica su número en la saga.»                      |
| Sin saga, el Nº en la saga tiene que estar vacío.                                          | Nº en la saga   | «El número en la saga solo se puede indicar si el libro pertenece a una saga.»        |
| Con saga, el libro no puede tener universo propio, aunque su saga no tenga universo.       | Universo propio | «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.» |
| El Nº en la saga no puede ser negativo (el 0 sí se admite).                                | Nº en la saga   | «El número en la saga no puede ser negativo.»                                         |
| Dos libros de la misma saga no pueden tener el mismo Nº en la saga; en sagas distintas sí. | Nº en la saga   | «Ya existe un libro con ese número en esta saga.»                                     |

Mecanismo (aprobado por el owner): todas estas reglas son `addError` en el handler de
`Book__c` (trigger before insert/update), en el campo indicado. Error esperado en los tests:
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION` en ese campo, con el mensaje exacto. No se usan
validation rules.

Valores del Nº en la saga: se admiten el 0 y los decimales (0, 0.5, 1, 2.5, 7). Si se
introduce con más de 2 decimales, el sistema lo redondea a 2 decimales al guardar (la mitad
hacia arriba: 2.555 → 2.56), también por API, sin error propio, y la clave única usa el
valor ya redondeado. Lo redondea el handler de `Book__c`, porque la plataforma no redondea
al guardar desde Apex (decisión del owner, tarea 01).

### Unicidad del Nº en la saga — cómo se detecta y qué error se espera

Técnica impuesta por el owner (la misma que ya usan `Room__c`, `Bookcase__c` y `Shelf__c`):

- Antes de guardar, el handler de `Book__c` calcula `Unique_Key__c` y comprueba si otro
  libro ya tiene la misma clave, tanto en la org como en el mismo lote. Si la tiene, marca el
  error con `addError` en el campo Nº en la saga (`Saga_Number__c`) y el mensaje
  «Ya existe un libro con ese número en esta saga.».
- En un mismo lote con dos libros de la misma saga y el mismo número, se guarda el primero y
  se rechaza el siguiente.
- Error esperado (lo comprueban los tests): `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`
  en `Saga_Number__c` con ese mensaje exacto. **Nunca `DUPLICATE_VALUE`** en el flujo normal:
  la marca Unique de `Unique_Key__c` es solo una red de seguridad (por ejemplo, ante dos
  guardados simultáneos) y el usuario no debe ver el error genérico del campo único.

### Reglas al borrar

Se aplican al borrar desde la interfaz o por API/cargas de datos. El error sale a nivel de
registro (no en un campo) y el registro no se borra.

Mecanismo (aprobado por el owner): `addError` a nivel de registro en el trigger before
delete de `Saga__c` y de `Universe__c`. Error esperado en los tests:
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, sin campo, con el mensaje exacto. Como red de
seguridad, los lookups `Book__c.Saga__c` y `Book__c.Universe__c` tienen borrado **Restrict**
(como `Bookcase__c.Room__c`); su error de plataforma (`DELETE_FAILED`) no se espera en el flujo
normal. Una saga sin libros y un universo sin libros ni sagas se borran con normalidad.

| Caso                                                                            | Mensaje exacto                                                                                                                                                    |
| ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Saga que tiene al menos un libro (`Book__c.Saga__c` apunta a ella).             | «No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.»                                       |
| Universo con al menos un libro (`Book__c.Universe__c` apunta a él) y sin sagas. | «No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.»                               |
| Universo con al menos una saga y al menos un libro a la vez.                    | «No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.» (un solo mensaje, no los dos) |
| Universo con al menos una saga y sin libros.                                    | Sin cambios: «No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.»                    |

En el universo, «libros» son solo los que lo tienen como universo propio (`Book__c.Universe__c`).
Los libros que llegan a él a través de una saga no cuentan aparte: ya los cubre el bloqueo
por sagas.

### Etiqueta de `Is_Comic__c`

- La etiqueta de `Book__c.Is_Comic__c` pasa de «Es cómic» a «Cómic» (con tilde). No cambian el
  API name, el tipo (casilla) ni el valor por defecto (sin marcar); en el diseño sigue en su
  sitio actual.

### Diseño de página de Libro

- Sección nueva **«Saga y universo»**, a una columna, justo debajo de la sección
  «Información», con estos campos en este orden: Saga (editable), Nº en la saga (editable),
  Universo propio (`Universe__c`, editable), Universo (`Effective_Universe__c`, solo
  lectura). Ninguno es obligatorio en el diseño: la obligatoriedad del Nº en la saga la
  ponen las reglas al guardar. Con las etiquetas nuevas el orden no cambia (decisión del
  owner en la replanificación).
- La Clave única (`Unique_Key__c`) no aparece en el diseño (como en `Room__c`).
- El resto del diseño no cambia.

### Listas relacionadas «Libros»

- **Página de Saga:** lista relacionada «Libros» (libros cuyo `Saga__c` es esta saga) con las
  columnas Nº en la saga, Título y Estado de lectura, en ese orden, ordenada por Nº en la
  saga ascendente.
- **Página de Universo:** lista relacionada «Libros» (libros cuyo `Universe__c` es este
  universo) debajo de la lista «Sagas», con las columnas Título y Estado de lectura, en ese
  orden, ordenada por Título ascendente. Solo muestra los libros con ese universo propio; los
  que pertenecen al universo a través de una saga no aparecen.

### Permisos (permission set `LibraryManager`, «Gestor de Biblioteca»)

- `Book__c.Saga__c`, `Book__c.Saga_Number__c`, `Book__c.Universe__c`: lectura y edición.
- `Book__c.Effective_Universe__c`: solo lectura.
- `Book__c.Unique_Key__c`: solo lectura (como las `Unique_Key__c` de `Room__c`,
  `Bookcase__c` y `Shelf__c`); la rellena el sistema.
- Los permisos de objeto de `Book__c`, `Saga__c` y `Universe__c` no cambian.

### Limitación conocida: restaurar un libro desde la papelera

Las reglas de este spec se comprueban al crear y al editar un libro, no al restaurarlo desde
la papelera. Decisión del owner: queda fuera de alcance y se documenta como limitación en
`docs/behaviour/Book__c.md`. Casos conocidos:

- Si al restaurar un libro otro libro de la misma saga ya tiene su número, la marca Unique de
  la Clave única impide restaurarlo con el error genérico de la plataforma (no con el mensaje
  propio).
- Si el único libro de una saga está en la papelera, la saga puede borrarse (no cuenta como
  «con libros»); qué ocurre al restaurar después ese libro no se ha comprobado y podría quedar
  un libro con número y sin saga.

## Constraints

- Unicidad compuesta con el patrón `Unique_Key__c` existente, rellenado por el trigger
  before insert/update de `Book__c` (un trigger por objeto + handler) — impuesto por el
  owner.
- Mensajes al usuario personalizados, en español y no técnicos (regla del owner).
- Todas las reglas al guardar y los bloqueos al borrar se implementan con `addError` en
  triggers (un trigger por objeto + handler); no se usan validation rules — aprobado por el
  owner.
- Etiquetas en español; API names en inglés. Confirmados por el owner: `Book__c.Saga__c`
  (relación `Books`), `Book__c.Saga_Number__c`, `Book__c.Universe__c` (relación `Books`),
  `Book__c.Effective_Universe__c`, `Book__c.Unique_Key__c`.

## Impact on existing behaviour

- `Book__c` — título obligatorio y recortado (`BookTrigger` → `BookHandler`, before
  insert/update) → la nueva lógica convive en el mismo trigger y handler; el título sigue
  igual.
- `Book__c` — estado de lectura obligatorio, «Pendiente» por defecto → no cambia.
- `Book__c` — al borrar el libro se borran sus Libro-Autor → no cambia.
- `Saga__c` — nombre obligatorio, recortado y único (`SagaTrigger`, solo before
  insert/update) → no cambia; el bloqueo de borrado por libros es nuevo en `Saga__c`.
- `Universe__c` — no se puede borrar si tiene sagas (`UniverseTrigger`, before delete) → se
  mantiene igual cuando solo hay sagas; se añaden los casos «solo libros» y «sagas y libros»
  con sus mensajes (ver Reglas al borrar).
- `Universe__c` — nombre obligatorio, recortado y único → no cambia.

## Acceptance (feature-level)

- Dos libros de la misma saga con el mismo número dan error («Ya existe un libro con ese
  número en esta saga.» en Nº en la saga, `FIELD_CUSTOM_VALIDATION_EXCEPTION`, nunca
  `DUPLICATE_VALUE`); con números distintos, o en sagas distintas, no. En un mismo lote se
  guarda el primero y se rechaza el siguiente.
- Un libro con saga y sin número da error; un libro sin saga y con número, también; un
  número negativo, también; el 0 se admite. Cada uno con su mensaje exacto en su campo.
- Un libro con saga no acepta universo propio, aunque la saga no tenga universo.
- Un libro que incumple reglas en campos distintos muestra todos esos errores a la vez; en
  un mismo campo, uno solo.
- La Clave única tiene el formato acordado (`<Id de saga de 18>|<número con 2 decimales>`),
  vacía sin saga, y se sobrescribe en cada guardado.
- El universo efectivo se ve bien en los tres casos: libro con saga que tiene universo,
  libro sin saga con universo propio y libro sin ninguno; el enlace abre el universo en la
  misma pestaña. (owner-verified)
- Una saga o un universo con libros no se pueden borrar, con el mensaje exacto de cada caso
  (incluido el combinado «sagas y libros»); el bloqueo actual por sagas sigue igual.
- En Libro, `Universe__c` se llama «Universo propio» con su texto de ayuda y
  `Effective_Universe__c` se llama «Universo», sin texto de ayuda. (owner-verified)
- Diseño de Libro con la sección «Saga y universo» y la etiqueta «Cómic»; listas «Libros» en
  Saga y en Universo con sus columnas y orden. (owner-verified)
- Los campos nuevos tienen el acceso acordado en `LibraryManager`.
- `docs/behaviour/` de `Book__c`, `Saga__c` y `Universe__c` describe los comportamientos
  nuevos y la limitación al restaurar desde la papelera.

## Open questions

- Ninguna.
