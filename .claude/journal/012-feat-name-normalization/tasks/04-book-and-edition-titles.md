# Task 04 — book-and-edition-titles

Branch: feat/name-normalization
Depends on: 01
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Al guardar un libro, su título (`Book__c.Name`) queda en title case y en
`Book__c.Normalized_Name__c` («Título normalizado»), y su subtítulo solo en title case; al
guardar una edición, su `Name` queda en title case y en `Edition__c.Normalized_Name__c`
(«Nombre normalizado»). Sin unicidad nueva en ninguno de los dos.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las decisiones del owner del 2026-12-22. El
ejecutor no necesita abrir el spec. Las reglas de title case y normalizado ya están
implementadas en `TextNormalizer` (tarea 01): esta tarea solo las conecta a los dos
objetos.

### Campos afectados

- Visible (title case) + normalizado: `Name` (Título) de `Book__c` y `Name` de
  `Edition__c`.
- Solo title case, sin normalizado: `Book__c.Subtitle__c`.
- Estado actual (force-app): los dos `Name` son Text estándar de 80 caracteres;
  `Subtitle__c` es Text de 255. Mover el artículo alarga el texto como mucho 1 carácter
  («unas x» → «x, unas»).

### Cuándo se calcula

- El visible y el normalizado se recalculan en cada insert y update, aunque el nombre no
  cambie, para que volver a guardar un registro le aplique las excepciones nuevas.
- `Normalized_Name__c` lo calcula siempre el sistema: cualquier valor escrito a mano o
  cargado por API se sobrescribe.

### Espacios y vacíos

- Se quitan los espacios del principio y del final; todo tramo interior de espacios,
  tabuladores o saltos de línea queda en un solo espacio.
- Un nombre que solo tiene espacios es vacío y se rechaza con el mensaje de obligatorio que
  ya existe: «El título es obligatorio.» en `Book__c.Name`; «El nombre es obligatorio.» en
  `Edition__c.Name`.
- Subtítulo vacío o solo con espacios se guarda vacío (no es obligatorio).

### Ejemplo de las reglas (detalle completo en la tarea 01)

- «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla del tesoro, la».

### Unicidad y duplicados

- `Book__c`: hoy dos libros pueden llamarse igual → sigue siendo así. La regla de libros
  duplicados por autor es de la tarea 05, no de esta.
- El nombre de `Edition__c` sigue sin ser único (fuera de alcance del spec).

### Nombres, longitudes y permisos (aprobados por el owner)

- `Book__c.Normalized_Name__c`, etiqueta «Título normalizado», Text de 81.
- `Edition__c.Normalized_Name__c`, etiqueta «Nombre normalizado», Text de 81.
- Fuera de los formatos de página; en el permission set `LibraryManager`, lectura sí y
  edición no (como hoy `Unique_Key__c`).

### Restaurar desde la papelera

- Fuera de alcance (owner, 2026-12-22): restaurar no recalcula los campos; el registro
  conserva lo que tenía y se corrige al volver a guardarlo. Se documenta en la tarea 07.

## Work order

Orden obligatorio: metadata → tests (`test-writer`) → red → implementación. No hace falta
stub: los tests prueban por DML y no llaman a ninguna clase nueva.

### 1. Metadata — `sf-admin`

Delegar en `sf-admin` (sigue la skill `custom-object-metadata`):

- `Book__c.Normalized_Name__c`: `label` «Título normalizado», Text, `length` 81,
  `required` false, `unique` false, `externalId` false, sin valor por defecto.
- `Edition__c.Normalized_Name__c`: `label` «Nombre normalizado», mismo resto de
  atributos.
- `LibraryManager`: una `fieldPermissions` por cada uno de los 2 campos, con `readable`
  true y `editable` false, en su orden alfabético dentro del fichero.
- Ningún layout, list view ni FlexiPage se toca. `Book__c.Subtitle__c` no cambia.

### 2. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`BookTriggerTest`** (existente): B1–B4. Los libros se crean como hoy en ese test (con
  `Skip_Author_Guard__c` o el camino que ya use; no cambia).
- **`EditionTriggerTest`** (existente): E1–E4. Las ediciones se crean como hoy en ese test
  (con `Skip_Copy_Guard__c` o el camino que ya use).
- Obligatorio (B4 / E3): si el test ya tiene un caso de título / nombre vacío, se ajusta
  ese para que use « \t » en vez de añadir otro.
- El test de 200 registros de cada trigger ya debe existir; si alguno no lo tiene, se
  añade. No se le añaden aserciones de title case (es solo guarda de límites).
- **Localizar y ajustar los tests existentes afectados.** El hook `guard-bash.py` impide
  al agente principal buscar en los tests por shell, así que esta búsqueda la hace
  `test-writer`. Candidatos, por crear libros o ediciones: `BookTriggerTest`,
  `EditionTriggerTest`, `BookServiceTest`, `BookEditionTriggerTest`, `CopyTriggerTest`,
  `BookAuthorTriggerTest`, `BookListItemTriggerTest`, `BookListItemLinkTriggerTest`,
  `BookListThreadItemTriggerTest` y `TestDataFactory`. `test-writer` busca los que:
  - comprueban el `Name` de `Book__c` o de `Edition__c`, o el `Subtitle__c`, guardado con
    un valor que el title case o el recorte de espacios interiores cambia (p. ej. «test
    book» → se guarda «Test Book»). Ya visto: `BookServiceTest` usa `Name = 'Libro'` y
    `Subtitle__c = 'Subtítulo'`, que no cambian;
  - dependen de que el título o el nombre se guarde con espacios interiores repetidos.

  Solo ajusta valores esperados o datos al comportamiento nuevo, sin debilitar aserciones
  ni borrar casos. Devuelve la lista de clases y métodos tocados, y el ejecutor la apunta
  en `012-decisions.md`.

### 3. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)            | Esperado en red     | Por qué                                                                                                                                  |
| -------------------------- | ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| B1                         | Rojo en la aserción | Hoy solo se recorta `Name`: sin title case ni `Normalized_Name__c`.                                                                      |
| B2                         | Rojo en la aserción | Hoy nadie escribe `Normalized_Name__c`: queda el valor puesto a mano.                                                                    |
| B3                         | Rojo en la aserción | Hoy `Subtitle__c` se guarda tal cual.                                                                                                    |
| B4                         | Pasa                | Comportamiento que se conserva; guarda contra perder el rechazo de vacíos al pasar el título por `TextNormalizer` (que devuelve `null`). |
| E1                         | Rojo en la aserción | Hoy solo se recorta `Name`: sin title case ni `Normalized_Name__c`.                                                                      |
| E2                         | Rojo en la aserción | Igual que B2.                                                                                                                            |
| E3                         | Pasa                | Igual que B4.                                                                                                                            |
| E4                         | Pasa                | Hoy el nombre de edición no es único; guarda contra conectar `RecordNameUniqueness` a `Edition__c`.                                      |
| Tests existentes ajustados | Rojo en la aserción | Esperan ya el valor en title case.                                                                                                       |

Si B3 (subtítulo solo con espacios) pasa en red porque la plataforma ya lo guarda vacío,
se acepta como guarda y se apunta en `012-decisions.md` como comportamiento de plataforma.

No probado — plataforma: longitudes de los campos (las impone la plataforma); permisos de
`LibraryManager` (los valida el deploy).

### 4. Implementación

- `BookHandler.trimAndRequireTitle` (llamado ya desde `BookTrigger` en before insert y
  before update): para cada registro, `Name` = `TextNormalizer.titleCase(Name)`; si queda
  `null`, «El título es obligatorio.» en `Name` (como hoy); `Normalized_Name__c` =
  `TextNormalizer.normalize(Name)` siempre (también `null` si está vacío, sobrescribiendo
  lo que hubiera); `Subtitle__c` = `TextNormalizer.titleCase(Subtitle__c)` (vacío o solo
  espacios → `null`). Se actualiza su comentario de documentación.
- `EditionHandler.trimAndRequireName` (llamado ya desde `EditionTrigger` en before insert
  y before update): igual con `Name` y `Normalized_Name__c`, mensaje «El nombre es
  obligatorio.». Se actualiza su comentario y el de la clase.
- No cambian `BookTrigger` ni `EditionTrigger`, ni el orden de sus llamadas.
- `Book__c.Unique_Key__c` (clave de saga + número) no se toca.

## Definition of done

**Automatic checks (agent verifies, in order):**

Libro (`BookTriggerTest`):

- [ ] B1 — Insert: `Name` « lA iSla\tDeL tEsOrO » → `Name` «La Isla del Tesoro»,
      `Normalized_Name__c` «isla del tesoro, la».
- [ ] B2 — Update sin cambiar el título: un libro guardado, se le pone a mano
      `Normalized_Name__c` = «basura» y se actualiza → `Normalized_Name__c` vuelve a «isla del
      tesoro, la» y `Name` sigue «La Isla del Tesoro».
- [ ] B3 — Subtítulo: `Subtitle__c` «el regreso del rey» → «El Regreso del Rey»;
      `Subtitle__c` « \t » → vacío (`null`). `Subtitle__c` no tiene normalizado.
- [ ] B4 — Título solo con espacios (« \t ») → rechazado con «El título es obligatorio.»
      en `Name`.

Edición (`EditionTriggerTest`):

- [ ] E1 — Insert: `Name` «edición de BOLSILLO» → `Name` «Edición de Bolsillo»,
      `Normalized_Name__c` «edicion de bolsillo».
- [ ] E2 — Update sin cambiar el nombre: `Normalized_Name__c` puesto a mano a «basura» →
      vuelve a «edicion de bolsillo».
- [ ] E3 — Nombre solo con espacios (« \t ») → rechazado con «El nombre es
      obligatorio.» en `Name`.
- [ ] E4 — Sin unicidad: dos ediciones «La Edición» y «la edicion» se guardan las dos (con
      el mismo `Normalized_Name__c` «edicion, la»).

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors (incluidos los 2 campos y `LibraryManager`).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- Libros duplicados por autor, `Book_Author__c` y `BookService.createBook` (tarea 05).
- Unicidad del nombre de `Edition__c`: sigue sin ser único.
- `Synopsis__c`, `ISBN__c` y demás campos de texto de libro y edición.
- Los objetos de las tareas 02 y 03, `RecordNameUniqueness` y `LocationHandler`.
- `TextNormalizer`: no se cambia; si un test de esta tarea revela un fallo suyo, se para y
  se avisa al owner.
- Layouts, list views y FlexiPages.
- Datos de ejemplo, recálculo en la org (tarea 06) y `docs/behaviour/` (tarea 07).
