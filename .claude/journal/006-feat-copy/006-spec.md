# Spec — 006 feat/copy

Status: In progress

## Goal (the destination)

La biblioteca registra Copias (`Copy__c`): cada ejemplar físico de una edición
(`Edition__c`), siempre colocado en una balda (`Shelf__c`). Dos ejemplares iguales del
mismo libro son dos copias de la misma edición. Desde una copia se llega a su edición y,
a través de Libro-Edición (`Book_Edition__c`), a los libros que contiene.

## In scope

- Objeto nuevo `Copy__c`, etiqueta «Copia» / «Copias».
- Sus dos campos: edición y balda.
- Su entrada en el permission set `LibraryManager` (ya existe).
- Interfaz como los demás objetos (decisión del owner): pestaña «Copias» (y su entrada en
  `LibraryManager`), diseño de página de Copia y lista relacionada «Copias» en los diseños
  de Edición y Balda. Sin `On review` (excepción confirmada por el owner, ver Constraints):
  se da por bueno si el deploy pasa y el agente confirma en la org que la pestaña y los
  diseños existen y tienen el contenido del spec. La revisión visual la hará el owner más
  adelante, de una vez para toda la app.
- Bloqueo, con mensaje propio en español, del borrado de una edición o de una balda que
  tenga copias (decisión del owner: se sigue el patrón de los demás bloqueos de borrado
  del proyecto).
- Comprobación por el agente con deploy y consultas SOQL (sin pruebas manuales en la org).

## Out of scope

- Cualquier otro campo o validación en `Copy__c` (decisión del owner).
- Cambios en `Edition__c`, `Book_Edition__c`, `Book__c` y `Shelf__c` más allá de lo que
  implica que tengan copias.
- Pruebas manuales en la org, también de la parte visual: la revisión visual de la pestaña
  y los diseños la hará el owner más adelante, de una vez para toda la app (decisión del
  owner).
- App Lightning, página de registro Lightning y cualquier LWC.

## Requirements — observable behaviour

### Objeto Copia

- `Copy__c`, etiqueta «Copia», plural «Copias».
- Con búsqueda e informes activados (se puede buscar «C-00012» en la búsqueda global y
  hacer informes de copias); sin actividades ni historial.
- La edición y la balda de una copia se pueden cambiar después de crearla (mover un
  ejemplar de balda, corregir la edición). No hay ninguna comprobación al cambiarlas salvo
  que siguen siendo obligatorias.
- `Name`: numeración automática con formato `C-{00000}`, etiqueta «Número». La primera
  copia es `C-00001`.

### Campo Edición

- `Copy__c.Edition__c`, etiqueta «Edición». Lookup a `Edition__c`, obligatorio, «no
  permitir borrado»: no se puede borrar una edición que tenga copias.
- Relación `Copies` (desde la edición: `Copies__r`), etiqueta «Copias».

### Campo Balda

- `Copy__c.Shelf__c`, etiqueta «Balda». Lookup a `Shelf__c`, obligatorio, «no permitir
  borrado»: no se puede borrar una balda que tenga copias. Toda copia está siempre en una
  balda.
- Relación `Copies` (desde la balda: `Copies__r`), etiqueta «Copias».

### No se puede borrar una edición con copias

- Al intentar borrar una edición (desde la interfaz o por API/cargas de datos) que tiene al
  menos una copia (`Copy__c` con esa edición en `Edition__c`), el borrado se impide con
  «No se puede borrar esta edición porque tiene copias. Bórralas o asígnalas a otra
  edición antes de borrarla.», como error del registro (no de un campo). La edición no se
  borra y sus Libro-Edición tampoco.
- Una edición sin copias se borra con normalidad (y con ella sus Libro-Edición, como hoy).
- La restricción «no permitir borrado» del campo `Copy__c.Edition__c` queda como red de
  seguridad.

### No se puede borrar una balda con copias

- Al intentar borrar una balda (desde la interfaz o por API/cargas de datos) que tiene al
  menos una copia (`Copy__c` con esa balda en `Shelf__c`), el borrado se impide con «No se
  puede borrar esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de
  borrarla.», como error del registro (no de un campo).
- Una balda sin copias se borra con normalidad.
- La restricción «no permitir borrado» del campo `Copy__c.Shelf__c` queda como red de
  seguridad.

### Interfaz (la confirma el agente; sin revisión visual en esta rama)

- Pestaña «Copias» del objeto `Copy__c`, icono `Custom45: Ticket`, visible en
  `LibraryManager` (`Visible`, como las demás pestañas).
- Diseño de página de Copia: una sección «Información» con `Name` («Número», solo
  lectura), `Edition__c` («Edición», obligatorio) y `Shelf__c` («Balda», obligatorio), en
  ese orden.
- Diseño de Edición: lista relacionada «Copias» con columnas Número y Balda.
- Diseño de Balda: lista relacionada «Copias» con columnas Número y Edición.
- Orden de las filas en las listas relacionadas: el de la plataforma, sin ordenación propia.

### Comprobación

- Consulta SOQL (decisión del owner), que parte de una copia por su número y devuelve una
  fila por cada libro de la edición de esa copia:

  ```
  SELECT Edition__r.Name, Book__r.Name FROM Book_Edition__c
  WHERE Edition__c IN (SELECT Edition__c FROM Copy__c WHERE Name = '<número de la copia>')
  ORDER BY Book__r.Name
  ```

- Registros de prueba, creados en la org con aprobación del owner y borrados al terminar,
  todos con el prefijo «PRUEBA 006»:
  - Ubicación: una casa, una habitación, una estantería y una balda «PRUEBA 006 …».
  - Libros: «PRUEBA 006 Libro A», «PRUEBA 006 Libro B», «PRUEBA 006 Libro C».
  - Ediciones (100 páginas, tipo «Bolsillo» `Pocket`): «PRUEBA 006 Edición 1 libro» con el
    Libro A; «PRUEBA 006 Edición 2 libros» con los Libros B y C.
  - Copias, todas en la balda de prueba: una de «Edición 1 libro» y dos de «Edición 2
    libros» (dos ejemplares iguales = dos copias de la misma edición).
- Resultado esperado:

  | Consulta con la copia de…                        | Filas | Contenido (Edición – Libro)                            |
  | ------------------------------------------------ | ----- | ------------------------------------------------------ |
  | «Edición 1 libro»                                | 1     | Edición 1 libro – Libro A                              |
  | cada una de las dos copias de «Edición 2 libros» | 2     | Edición 2 libros – Libro B; Edición 2 libros – Libro C |

- Limpieza, en este orden: copias; ediciones (sus Libro-Edición se borran con ellas);
  libros; balda, estantería, habitación y casa. Al final, una consulta comprueba que no
  queda ningún registro «PRUEBA 006» en ninguno de esos objetos.
- Los bloqueos de borrado con mensaje propio los comprueban los tests Apex, no estos
  registros.

## Constraints

- API names en inglés, etiquetas en español.
- **Excepción solo para esta rama** (owner, 2026-12-12) a `CLAUDE.md` (Phase 3, paso 6, y
  Definition of done, «Owner verification»): ninguna tarea de esta rama pasa por
  `On review`. Lo visual (pestaña y diseños) se da por bueno cuando el deploy pasa y el
  agente lo confirma en la org en dos pasos: (1) una consulta en la org devuelve la pestaña
  de `Copy__c` y los diseños de Copia, Edición y Balda; (2) el agente recupera de la org,
  solo para leerlos y en una carpeta temporal fuera del proyecto, esos tres diseños y la
  pestaña, y comprueba que coinciden con el spec (campos y orden del diseño de Copia,
  lista «Copias» con sus columnas en Edición y en Balda, icono de la pestaña). Motivo: el
  owner hará la revisión visual más adelante, de una vez para toda la app. `CLAUDE.md` no
  cambia; las siguientes ramas vuelven a la regla normal.
- `LibraryManager`: entrada de objeto para `Copy__c` igual que las del resto de objetos
  (crear, leer, editar y borrar; sin «ver todo» ni «modificar todo»). Ninguna entrada de
  campo: `Edition__c` y `Shelf__c` son obligatorios (la plataforma no admite permisos de
  campo en campos obligatorios) y `Name` no la lleva, como en el resto de objetos
  (decisión del owner).

## Impact on existing behaviour

- `Edition__c` — «Al borrar la edición se borran sus Libro-Edición» dice hoy que «una
  edición se puede borrar siempre» → deja de ser cierto: una edición con copias no se puede
  borrar (mensaje propio) y sus Libro-Edición se quedan. `EditionTrigger` hoy solo tiene
  before insert/update (nombre e ISBN): esas reglas no cambian.
- `Shelf__c` — no documenta ninguna restricción de borrado propia → pasa a tener una: una
  balda con copias no se puede borrar (mensaje propio). `ShelfTrigger` hoy solo tiene
  before insert/update (nombre único en la estantería): esas reglas no cambian.
- `Bookcase__c` — «No se puede borrar si tiene baldas» → sin cambios; se respeta.
- `Book_Edition__c` — ninguno documentado que cambie; la consulta de comprobación lo recorre.
- `Book__c` — «No se puede borrar si tiene ediciones» → sin cambios; condiciona el orden de
  la limpieza (los libros se borran después de las ediciones).
- Este análisis parte de `docs/behaviour/` y de lo revisado en `force-app/`; no es un
  análisis de impacto completo.

## Acceptance (feature-level)

- Deploy a `biblioteca` sin errores, con `Copy__c`, sus campos, la pestaña, los diseños y
  `LibraryManager`.
- Tests Apex en verde (cobertura ≥ 90 % por clase): borrar una edición o una balda con
  copias falla con el mensaje propio exacto; sin copias, se borran con normalidad.
- La parte visual se confirma en la org en los dos pasos de Constraints (consulta de
  existencia y lectura de los diseños y la pestaña recuperados). Sin revisión visual del
  owner en esta rama.
- La consulta de comprobación devuelve el resultado esperado de la tabla para las tres
  copias de prueba, y la limpieza deja la org sin registros «PRUEBA 006».
- `docs/behaviour/` actualizado: `Copy__c.md` nuevo; `Edition__c.md` y `Shelf__c.md` con su
  bloqueo de borrado.

## Open questions

<!-- Ninguna. -->
