# Task 02 — app-wide-names

Branch: feat/name-normalization
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

En `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `House__c` y `Book_List__c`,
guardar el `Name` en title case y su `Normalized_Name__c` en cada insert y update, y
comparar la unicidad en toda la app por el normalizado. En `Author__c`, además, `Alias__c`
en title case y `Normalized_Alias__c`, y `Alias__c` baja de 255 a 254.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las decisiones del owner del 2026-12-22. El
ejecutor no necesita abrir el spec. Las reglas de title case y normalizado ya están
implementadas en `TextNormalizer` (tarea 01): esta tarea solo las usa.

### Campos y cuándo se calculan

- Visible (title case) + normalizado: `Name` de `Author__c`, `Saga__c`, `Universe__c`,
  `Collection__c`, `House__c` y `Book_List__c`; y `Author__c.Alias__c`.
- Estado actual: esos `Name` son Text estándar de 80; `Alias__c` es Text de 255. Mover el
  artículo alarga el texto como mucho 1 carácter («unas x» → «x, unas»).
- El visible y el normalizado se recalculan en cada insert y update, aunque el nombre no
  cambie, para que volver a guardar un registro le aplique las excepciones nuevas.
- `Normalized_Name__c` y `Normalized_Alias__c` los calcula siempre el sistema: cualquier
  valor escrito a mano o cargado por API se sobrescribe.
- Alias vacío o solo con espacios se guarda vacío (y su normalizado también).
- Ejemplo: «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla del
  tesoro, la».

### Unicidad de nombres

- Los nombres que hoy son únicos pasan a compararse por el normalizado: «Fundación» y
  «fundacion» no pueden ser dos sagas. En toda la app: `Author__c`, `Saga__c`,
  `Universe__c`, `Collection__c`, `House__c`, `Book_List__c`.
- Mensajes y campo sin cambios (owner, 2026-12-22): siguen los de hoy, en el campo Nombre.
  Solo cambia con qué se compara: el normalizado. Se mantiene también «el primero de la
  carga gana» y el mensaje de obligatorio («El nombre es obligatorio.»).
- Impacto respecto a hoy: hoy se compara ignorando mayúsculas, acentos (ñ distinta de n;
  ç equivale a c) y espacios de los extremos, y los espacios interiores cuentan. Con el
  normalizado: se mantiene ç = c y ñ ≠ n; los tramos de espacios interiores pasan a contar
  como uno; el artículo inicial se mueve («La Fundación» ≠ «Fundación», como hoy).
- La unicidad del alias no existe ni se crea.

### Nombres, longitudes y permisos (aprobados por el owner, 2026-12-22)

- `Normalized_Name__c`, etiqueta «Nombre normalizado», Text de 81, en los 6 objetos.
- `Author__c.Normalized_Alias__c`, etiqueta «Alias normalizado», Text de 255.
- `Author__c.Alias__c` baja de 255 a 254, así el normalizado siempre cabe y la plataforma
  impide un alias más largo sin mensaje propio. Antes de bajarlo se comprueba en la org
  que ningún alias pasa de 254 caracteres; si alguno pasa, se para y se pregunta al owner.
- Los campos normalizados quedan fuera de los formatos de página. En `LibraryManager`:
  lectura sí, edición no (como hoy `Unique_Key__c`).

### Decisiones de esta sesión (owner, 2026-12-22)

- Se **amplía `RecordNameUniqueness`** (no se crea un mecanismo nuevo): `enforce` mantiene
  su firma, así que los 6 triggers no cambian su llamada.
- El alias de `Author__c` va en una clase nueva, **`AuthorHandler`**, llamada desde
  `AuthorTrigger` en before insert y before update.
- Los tests existentes afectados los localiza y ajusta `test-writer` en el paso de tests,
  con los criterios del punto 4 (el hook impide buscarlos desde el agente principal).

## Work order

Orden obligatorio: comprobación en la org → metadata → stub → tests (`test-writer`) → red →
implementación.

### 1. Comprobación de alias en la org (solo lectura)

Anunciar y lanzar (tras leer `.claude/instructions/sf-cli.md`):

`sf data query --query "SELECT Id, Name, Alias__c FROM Author__c WHERE Alias__c != null" --target-org biblioteca`

Contar en la salida completa la longitud de cada `Alias__c`. Si alguno pasa de 254, parar y
enseñárselo al owner; no seguir con el punto 2.

### 2. Metadata — `sf-admin`

Delegar en `sf-admin` (sigue la skill `custom-object-metadata`):

- `Normalized_Name__c` en `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`,
  `House__c` y `Book_List__c`: `label` «Nombre normalizado», Text, `length` 81,
  `required` false, `unique` false, `externalId` false, sin valor por defecto.
- `Author__c.Normalized_Alias__c`: `label` «Alias normalizado», Text, `length` 255, mismo
  resto de atributos.
- `Author__c.Alias__c`: `length` de 255 a 254; nada más cambia.
- `LibraryManager`: una `fieldPermissions` por cada uno de los 7 campos nuevos, con
  `readable` true y `editable` false, en su orden alfabético dentro del fichero.
- Ningún layout, list view ni FlexiPage se toca: los campos nuevos no se añaden a ninguno.

### 3. Stub (antes de los tests)

- `AuthorHandler`: generar con
  `sf apex generate class --name AuthorHandler --output-dir force-app/main/default/classes`
  (anunciarlo; `apiVersion` del `-meta.xml` = 68.0) y dejarlo con esta firma exacta, cuerpo
  vacío:

  ```apex
  public inherited sharing class AuthorHandler {
    // Title case de Alias__c y cálculo de Normalized_Alias__c (before insert / update).
    public static void normalizeAliases(List<Author__c> records) {
    }
  }
  ```

- `AuthorTrigger`: en la rama de insert/update, llamar a
  `AuthorHandler.normalizeAliases(Trigger.new);` antes de `RecordNameUniqueness.enforce`.
  La rama de delete no cambia.
- `RecordNameUniqueness` no necesita stub: los tests lo prueban por DML.

### 4. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **Mecanismo, en profundidad, en `RecordNameUniquenessTest`** (existente): U1–U7. Usa el
  objeto que ya use esa clase.
- **Wiring en el test existente de cada uno de los 6 objetos** (el que hoy prueba su
  trigger): W1–W3, uno por comportamiento heredado, sin repetir casos del mecanismo. Si un
  objeto ya tiene un test de duplicado o de obligatorio, se ajusta ese en vez de añadir
  otro. El de 200 registros por trigger ya debe existir; si alguno no lo tiene, se añade.
- **`AuthorHandlerTest`** (nueva): A1–A2, por DML sobre `Author__c`.
- **Localizar y ajustar los tests existentes afectados.** `test-writer` busca en todas las
  clases de test (incluida `TestDataFactory`) las que:
  - comprueban el `Name` o el `Alias__c` guardado de alguno de los 6 objetos con un valor
    que el title case cambia (p. ej. «test author» → se guarda «Test Author»);
  - dependen de que los espacios interiores cuenten en la unicidad, o de la tabla `FOLDING`
    / la búsqueda `LIKE` de `RecordNameUniqueness`;
  - insertan dos registros de estos objetos cuyos nombres, distintos hoy, pasan a tener el
    mismo normalizado.

  Solo ajusta valores esperados o datos al comportamiento nuevo, sin debilitar
  aserciones ni borrar casos; un test que deje de tener sentido se reemplaza por el
  criterio equivalente de esta lista. Devuelve la lista de clases y métodos tocados, y el
  ejecutor la apunta en `012-decisions.md`.

### 5. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)            | Esperado en red     | Por qué                                                                                                          |
| -------------------------- | ------------------- | ---------------------------------------------------------------------------------------------------------------- |
| U1                         | Rojo en la aserción | Hoy solo se recorta `Name`: no hay title case ni `Normalized_Name__c`.                                           |
| U2                         | Rojo en la aserción | Hoy nadie escribe `Normalized_Name__c`: queda el valor puesto a mano.                                            |
| U3                         | Rojo en la aserción | Hoy los espacios interiores cuentan: «la fundacion» no choca con «La Fundación».                                 |
| U4                         | Rojo en la aserción | Mismo motivo que U3, dentro de la carga.                                                                         |
| U5                         | Rojo en la aserción | Mismo motivo que U3, en el update.                                                                               |
| U6                         | Pasa                | Comportamiento que se conserva; guarda contra perder el rechazo de vacíos al recalcular.                         |
| U7                         | Pasa                | Hoy un registro no choca consigo mismo; guarda contra quitar la exclusión por Id al comparar por el normalizado. |
| W1 (×6)                    | Rojo en la aserción | Sin title case ni normalizado.                                                                                   |
| W2 (×6)                    | Rojo en la aserción | Mismo motivo que U3.                                                                                             |
| W3 (×6)                    | Pasa                | Comportamiento que se conserva.                                                                                  |
| A1                         | Rojo en la aserción | El stub no hace nada.                                                                                            |
| A2                         | Rojo en la aserción | El stub no borra el `Normalized_Alias__c` puesto a mano.                                                         |
| Tests existentes ajustados | Rojo en la aserción | Esperan ya el valor en title case o el choque por normalizado.                                                   |

No probado — plataforma: longitudes de los campos y que un alias de más de 254 se rechace
(los impone la plataforma); permisos de `LibraryManager` (los valida el deploy).

### 6. Implementación

`RecordNameUniqueness.enforce(newRecords, oldMap, duplicateMessage)`, misma firma:

- Para cada registro: `Name` = `TextNormalizer.titleCase(Name)` y `Normalized_Name__c` =
  `TextNormalizer.normalize(Name)`, siempre, en insert y en update, sobrescribiendo lo que
  traiga `Normalized_Name__c`.
- Si `titleCase` devuelve `null` (vacío o solo espacios): error «El nombre es
  obligatorio.» en `Name`, y ese registro no se compara.
- Se comparan los registros de insert, y los de update cuyo `Normalized_Name__c` nuevo no
  es igual (`equals`) al guardado (`oldMap`).
- Dentro de la carga: el primero con un normalizado gana; los siguientes reciben
  `duplicateMessage` en `Name`.
- Contra la base de datos: una sola consulta en `AccessLevel.USER_MODE` por
  `Normalized_Name__c IN :normalizados AND Id NOT IN :idsComprobados`; cada coincidencia
  pone `duplicateMessage` en `Name` del registro de la carga con ese normalizado.
- Se eliminan `FOLDING`, `LIKE_ESCAPED`, `key` y `likePattern`. El comentario de la clase
  se actualiza a la regla nueva.
- Limitación conocida, aceptada hasta la tarea 06: los registros que ya están en la org
  sin `Normalized_Name__c` no cuentan para la unicidad hasta que se vuelvan a guardar.

`AuthorHandler.normalizeAliases(records)`:

- Para cada autor: `Alias__c` = `TextNormalizer.titleCase(Alias__c)` y
  `Normalized_Alias__c` = `TextNormalizer.normalize(Alias__c)`, siempre; vacío o solo
  espacios → ambos `null`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Ningún `Alias__c` de la org pasa de 254 caracteres (consulta del punto 1).

Mecanismo (`RecordNameUniquenessTest`):

- [ ] U1 — Insert: con `Name` « la fundación » y `Normalized_Name__c` «x», se guarda
      `Name` «La Fundación» y `Normalized_Name__c` «fundacion, la».
- [ ] U2 — Update sin cambiar el nombre: con `Normalized_Name__c` cambiado a mano a «x», se
      guarda otra vez «fundacion, la».
- [ ] U3 — Duplicado contra la base de datos por el normalizado: con «La Fundación»
      guardado, insertar «la fundacion» se rechaza con el mensaje de duplicado en `Name`.
- [ ] U4 — En la misma carga gana el primero: insertar juntos «La Fundación» y «la
      fundacion» guarda el primero y rechaza el segundo con el mensaje de duplicado en `Name`.
- [ ] U5 — Update a un nombre ya usado: con «La Fundación» y «Trantor» guardados, renombrar
      «Trantor» a «la fundacion» se rechaza con el mensaje de duplicado en `Name`.
- [ ] U6 — Vacío: `Name` `''` y « \t » se rechazan con «El nombre es obligatorio.» en
      `Name`.
- [ ] U7 — Volver a guardar un registro sin cambiar su nombre no lo rechaza (no choca
      consigo mismo).

Wiring (test existente de cada uno de `Author__c`, `Saga__c`, `Universe__c`,
`Collection__c`, `House__c`, `Book_List__c`):

- [ ] W1 — Insert « la fundación » → `Name` «La Fundación», `Normalized_Name__c`
      «fundacion, la».
- [ ] W2 — Con «La Fundación» guardado, insertar «la fundacion» se rechaza con el mensaje
      propio del objeto en `Name` («Ya existe un autor con ese nombre.», «Ya existe una saga
      con ese nombre.», «Ya existe un universo con ese nombre.», «Ya existe una colección con
      ese nombre.», «Ya existe una casa con ese nombre.», «Ya existe una lista con ese
      nombre.»).
- [ ] W3 — `Name` solo con espacios se rechaza con «El nombre es obligatorio.».
- [ ] Un test de 200 registros por trigger, en verde.

Alias (`AuthorHandlerTest`):

- [ ] A1 — Con `Alias__c` « el manco de lepanto » y `Normalized_Alias__c` «x», se guarda
      `Alias__c` «El Manco de Lepanto» y `Normalized_Alias__c` «manco de lepanto, el».
- [ ] A2 — Con `Alias__c` « » y `Normalized_Alias__c` «x», se guardan ambos vacíos.

Tests existentes:

- [ ] Los ajustados por `test-writer` están en verde y apuntados en `012-decisions.md`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- Objetos con unicidad dentro de su padre (`Room__c`, `Bookcase__c`, `Shelf__c`,
  `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`) y `LocationHandler`:
  tarea 03.
- `Book__c`, `Edition__c`, `Subtitle__c`: tarea 04. Libros duplicados por autor y
  `BookService`: tarea 05.
- Datos de ejemplo, recálculo de los registros de la org y VV.AA.: tarea 06.
- `docs/behaviour/`: tarea 07.
- `TextNormalizer` y `Spelling_Exception__mdt`: no se tocan.
- Unicidad del alias; la pantalla de búsqueda.
- Layouts, list views y FlexiPages.
