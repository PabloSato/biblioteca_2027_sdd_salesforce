# Task 03 — parent-scoped-names

Branch: feat/name-normalization
Depends on: 01
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

En los seis hijos con nombre único dentro de su padre (`Room__c`, `Bookcase__c`,
`Shelf__c`, `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`), guardar el
`Name` en title case, calcular `Normalized_Name__c` y pasar `Unique_Key__c` a Id del padre

- `|` + normalizado, en cada insert y update.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las decisiones del owner del 2026-12-22. El
ejecutor no necesita abrir el spec.

### Campos afectados

- Visible (title case) + normalizado: `Name` de `Room__c`, `Bookcase__c`, `Shelf__c`,
  `Book_List_Phase__c`, `Book_List_Lane__c` y `Book_List_Thread__c` (estos seis son los de
  esta tarea; el resto de objetos van en las tareas 02 y 04).
- Estado actual (force-app): esos `Name` son Text estándar de 80 caracteres. Mover el
  artículo alarga el texto como mucho 1 carácter («unas x» → «x, unas»).

### Cuándo se calcula

- El visible y el normalizado se recalculan en cada insert y update, aunque el nombre no
  cambie, para que volver a guardar un registro le aplique las excepciones nuevas.

### Reglas de texto

- Title case, normalizado y espacios: los implementa `TextNormalizer` (tarea 01).
  `TextNormalizer.titleCase(String)` da el visible y `TextNormalizer.normalize(String)` da
  el normalizado. Ambos devuelven `null` con `null` o con texto solo de espacios. Esta
  tarea no reimplementa ninguna regla de texto.
- Un nombre que solo tiene espacios es vacío y se rechaza con «El nombre es obligatorio.»
  (como hoy).
- Ejemplo: «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla del
  tesoro, la».

### Unicidad de nombres

- Los nombres que hoy son únicos pasan a compararse por el normalizado. Hoy son únicos
  dentro de su padre (`Unique_Key__c`): `Room__c`, `Bookcase__c`, `Shelf__c`,
  `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`.
- Los mensajes y el campo no cambian (owner, 2026-12-22): siguen los de hoy, en el campo
  Nombre («Ya existe una fase con ese nombre en esta lista.», etc.). Solo cambia con qué se
  compara: el normalizado. Se mantienen también «el primero de la carga gana» y el mensaje
  de obligatorio.
- En los hijos, `Unique_Key__c` = Id del padre (18) + `|` + normalizado.
- `Normalized_Name__c` y `Unique_Key__c` los calcula siempre el sistema: cualquier valor
  escrito a mano o cargado por API se sobrescribe.

### Impacto (del spec)

- Hoy `Unique_Key__c` = Id del padre + `|` + nombre en minúsculas, sin quitar acentos.
  Pasa a usar el normalizado, así que nombres de hermanos que hoy solo difieren en acentos
  pasan a chocar. Eso se revisa en los datos de ejemplo en la tarea 06, no aquí.
  18 + 1 + 81 = 100, que es la longitud actual de `Unique_Key__c`.
- Restaurar desde la papelera no recalcula nada (limitación conocida, se documenta en la
  tarea 07).

### Nombres, longitudes y permisos (owner, 2026-12-22)

- `Normalized_Name__c`, etiqueta «Nombre normalizado», Text de 81.
- Fuera de los formatos de página. En el permission set `LibraryManager`: lectura sí,
  edición no (igual que hoy `Unique_Key__c`).

## Work order

Orden obligatorio: metadata → tests (`test-writer`) → red → implementación. No hace falta
stub: la firma pública de `LocationHandler` no cambia.

### 1. Metadata — `sf-admin`

Delegar en `sf-admin` (sigue la skill `custom-object-metadata`):

- Campo nuevo `Normalized_Name__c` en cada uno de los seis objetos
  (`force-app/main/default/objects/<Objeto>/fields/Normalized_Name__c.field-meta.xml`):
  `label` «Nombre normalizado», `type` Text, `length` 81, `required` false, `unique`
  false, `externalId` false. La `description` sigue el idioma y el estilo de la del
  `Unique_Key__c` del mismo objeto y dice que lo calcula el sistema (nombre normalizado
  para buscar, ordenar y comparar) y que no se edita a mano.
- No se añade a ningún formato de página.
- `LibraryManager.permissionset-meta.xml`: una entrada `fieldPermissions` por objeto,
  `<Objeto>.Normalized_Name__c`, con `editable` false y `readable` true, en su sitio dentro
  del orden alfabético del fichero (junto a la de `<Objeto>.Unique_Key__c`, que ya existe
  con esos mismos valores).
- `Unique_Key__c` no se toca: ya es Text de 100, único y `caseSensitive`, en los seis.

Estado comprobado al escribir la tarea: ninguno de los seis tiene ya un `Normalized*`.
Los padres son Lookup obligatorio con Restrict (`Room__c.House__c`,
`Bookcase__c.Room__c`, `Shelf__c.Bookcase__c`) o MasterDetail (`Book_List__c` en fase,
carril e hilo).

### 2. Tests — `test-writer`

Mecanismo compartido: los seis triggers ya llaman a
`LocationHandler.enforceUniqueNameInParent(newRecords, oldMap, parentField,
duplicateMessage)` en before insert/update. La lógica nueva va solo ahí, así que se prueba
a fondo solo en `LocationHandlerTest` (ver `.claude/rules/testing.md`).

Delegar en `test-writer`:

- **`LocationHandlerTest`**: una prueba nueva por criterio L1–L4 de la «Definition of
  done». Se usa el mismo objeto hijo y padre que ya use esa clase. Los nombres de prueba
  no deben casar con ninguna excepción de `Spelling_Exception__mdt` (FBI, CIA, TIA, MIT,
  VV.AA.).
- **Sin pruebas de cableado nuevas en los seis `*TriggerTest`**: el cableado ya existe y no
  cambia. Si a un objeto le faltara `Normalized_Name__c`, el `put` del mecanismo fallaría
  y romperían sus pruebas de cableado actuales (duplicado y nombre vacío). La prueba de
  200 registros de cada trigger se queda como está: el mecanismo no añade SOQL, porque
  `TextNormalizer` lee las excepciones con `getAll()`.
- **Revisar los tests existentes afectados** y ajustarlos solo donde la regla nueva los
  contradiga:
  - aserciones de `Unique_Key__c` = padre + `|` + nombre en minúsculas tal como se
    escribió (ahora es el normalizado);
  - aserciones de `Name` que no esté ya en title case (ahora se guarda en title case);
  - consultas `WHERE Name = '…'` con un valor que cambia al pasar a title case;
  - datos con hermanos bajo el mismo padre que solo difieren en acentos, en tramos de
    espacios interiores o en mayúsculas de un artículo, y que esperan guardarse los dos
    (ahora chocan).

  Clases que crean o consultan estos seis objetos, según la búsqueda en
  `force-app/main/default/classes` al escribir la tarea: `LocationHandlerTest`,
  `RoomTriggerTest`, `BookcaseTriggerTest`, `ShelfTriggerTest`,
  `BookListPhaseTriggerTest`, `BookListLaneTriggerTest`, `BookListThreadTriggerTest`,
  `BookListItemTriggerTest`, `BookListThreadItemTriggerTest`, `BookListNumberingTest`,
  `BookListTriggerTest`, `CopyTriggerTest`, `EditionTriggerTest`, `HouseTriggerTest`,
  `BookServiceTest`, y `TestDataFactory` si crea alguno de ellos. El hook
  `guard-bash.py` impidió buscar dentro de ellas desde el shell al planear, así que
  `test-writer` localiza con Grep las líneas concretas y dice cuáles cambió y por qué. Si
  un test existente parece contradecir el spec en algo que no esté en esta lista, para y
  se avisa al owner.

### 3. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)                          | Esperado en red     | Por qué                                                                                                                        |
| ---------------------------------------- | ------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| L1 — visible en title case               | Rojo en la aserción | Hoy solo se recorta: «el salón\tgrande» se guarda tal cual, sin title case y sin reducir los espacios.                         |
| L2 — normalizado y clave                 | Rojo en la aserción | Hoy `Normalized_Name__c` queda vacío y la clave es `padre                                                                      | la sala azul`. |
| L3 — recalculado en update y sobrescrito | Rojo en la aserción | Hoy el `Normalized_Name__c` escrito a mano («x») se conserva.                                                                  |
| L4 — choque por el normalizado           | Rojo en la aserción | Hoy las claves `…                                                                                                              | salón azul`y`… | salon azul` son distintas y el segundo se guarda. |
| L5 — artículo distinto no choca          | Pasa                | Guarda negativa: hoy las claves ya son distintas. Atrapa una implementación que use `normalizeSearch` (que quita el artículo). |
| Tests existentes ajustados               | Según cada ajuste   | `test-writer` indica, para cada uno, si queda rojo o verde en red y por qué.                                                   |

No probado — plataforma: el tipo y la longitud de `Normalized_Name__c`, el padre
obligatorio (Lookup required o MasterDetail) y que `Unique_Key__c` sea único en la base de
datos.

No probado — ya cubierto: el nombre solo de espacios rechazado con «El nombre es
obligatorio.» (lo cubren los tests actuales, y `TextNormalizer` devuelve `null` en ese
caso), «el primero de la carga gana», el cambio de nombre a uno ya usado, el mismo nombre
bajo otro padre, y las reglas de texto (en `TextNormalizerTest`).

### 4. Implementación

Solo en `LocationHandler.cls`. Los seis triggers no se tocan. En el método privado que hoy
recorta el nombre y calcula la clave (`prepareAndSelect`), para cada registro:

1. `Name` = `TextNormalizer.titleCase(Name)`. Si da `null`, se escribe `null` en `Name` y
   en `Normalized_Name__c`, se añade «El nombre es obligatorio.» en `Name` (como hoy) y se
   pasa al siguiente.
2. `Normalized_Name__c` = `TextNormalizer.normalize(Name)`, siempre, aunque el nombre no
   haya cambiado y aunque ya traiga un valor.
3. Si el padre es `null`, se sigue como hoy: sin clave y sin comprobación (la plataforma
   rechaza el registro).
4. `Unique_Key__c` = `String.valueOf(parentId) + '|' + Normalized_Name__c`, siempre.
5. La selección de qué registros se comprueban (clave nueva distinta de la anterior), el
   rechazo dentro de la carga y el rechazo contra la base de datos se quedan como están.

- Se sustituye el `name.toLowerCase()` actual; no queda ninguna otra normalización propia
  en la clase.
- Constante nueva para el nombre de campo `Normalized_Name__c`, junto a `NAME_FIELD` y
  `KEY_FIELD`.
- Se actualiza el comentario de la clase y el del método público. Deben nombrar los seis
  objetos (hoy dice «Room, Bookcase, Shelf») y la clave nueva (padre + `|` + nombre
  normalizado), y decir que el `Name` se guarda en title case.
- `blockDeleteWithChildren` no se toca.

Nota para la tarea 06, no para esta: los registros que ya están en la org conservan su
`Unique_Key__c` antiguo hasta que se vuelven a guardar. La tarea 06 los recalcula todos
con clean + load.

## Definition of done

**Automatic checks (agent verifies, in order):**

`LocationHandlerTest` (por DML sobre el objeto hijo que ya use la clase):

- [ ] L1 — Visible en title case: insertar un hijo con `Name` « el salón\tgrande » →
      guardado «El Salón Grande».
- [ ] L2 — Normalizado y clave: insertar un hijo con `Name` «La Sala Azul» → guardado
      `Normalized_Name__c` «sala azul, la» y `Unique_Key__c` = Id del padre (18) + «|sala
      azul, la».
- [ ] L3 — Recalculado en cada update y sobrescrito: sobre un hijo ya guardado («Sala
      Azul»), un update que no cambia `Name` y escribe `Normalized_Name__c` = «x» y
      `Unique_Key__c` = «y» → guardados «sala azul» e Id del padre + «|sala azul».
- [ ] L4 — Choque por el normalizado: con un hermano «Salón Azul» ya guardado, insertar
      «salon azul» bajo el mismo padre → rechazado con el mensaje de duplicado que se pasa al
      método, en el campo `Name`.
- [ ] L5 — El artículo cuenta: con un hermano «Sala» ya guardado, insertar «La Sala» bajo
      el mismo padre → se guarda.
- [ ] Los tests existentes ajustados por `test-writer` pasan, y cada ajuste está explicado.
- [ ] Deployados `Normalized_Name__c` en los seis objetos y sus seis entradas de
      `LibraryManager` (lectura sí, edición no).

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- `RecordNameUniqueness` y los objetos con nombre único en toda la app (`Author__c`,
  `Saga__c`, `Universe__c`, `Collection__c`, `House__c`, `Book_List__c`): tarea 02.
- `Book__c`, `Edition__c`, subtítulo y duplicados por autor: tareas 04 y 05.
- `TextNormalizer` y `Spelling_Exception__mdt`: ya existen (tarea 01), no se cambian.
- Los seis triggers, `blockDeleteWithChildren`, `BookListNumbering` y los mensajes.
- Los formatos de página: el campo nuevo no se añade.
- `data/sample/`, `data/seed/` y el recálculo de la org: tarea 06.
- `docs/behaviour/`: tarea 07.
