# Task 01 — text-utility

Branch: feat/name-normalization
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Crear la utilidad Apex `TextNormalizer` (title case español, normalizado para guardar y
normalizado del texto buscado) y el Custom Metadata Type `Spelling_Exception__mdt` con sus
5 registros iniciales. Ningún trigger la usa todavía.

## Context (spec slice)

Copiado del spec (`012-spec.md`) y de las decisiones del owner del 2026-12-22. El
ejecutor no necesita abrir el spec.

### Espacios (visible y normalizado)

- Se quitan los espacios del principio y del final.
- Todo tramo interior de espacios, tabuladores o saltos de línea queda en un solo espacio:
  «La isla del tesoro» → «La Isla del Tesoro».
- Un nombre que solo tiene espacios es vacío. (El rechazo con «El nombre es obligatorio.»
  es de las tareas 02–04, no de esta.)
- Consecuencia aceptada: «Isla del Tesoro» e «Isla del Tesoro» son el mismo nombre;
  «J.R.R. Tolkien» y «J. R. R. Tolkien» siguen siendo distintos.

### Normalizado (para guardar)

- Todo en minúsculas.
- Si empieza por un artículo español (el, la, los, las, lo, un, una, unos, unas), este pasa
  al final, tras coma y espacio: «La Isla del Tesoro» → «isla del tesoro, la»; «Lo
  razonable» → «razonable, lo». Los artículos de otros idiomas no: «The Hobbit» → «the
  hobbit».
- El artículo se detecta antes de quitar las tildes: «Él» no es el artículo «El».
- Solo es artículo la primera palabra entera seguida de espacio: «La-La Land» → «la-la
  land» (no se mueve nada). El guion se conserva en el normalizado.
- Los signos se conservan tal cual en el normalizado. El artículo solo se mueve si la
  primera palabra es exactamente el artículo, sin signos pegados: «¿La isla?» → «¿la
  isla?».
- Un nombre que es solo un artículo no mueve nada: «El» → «el».
- Se quitan tildes y diéresis, también las extranjeras (Brontë → bronte). La ñ se conserva.
  Tabla exacta (la misma que hoy tiene `RecordNameUniqueness.FOLDING`): á à â ä ã å → a;
  é è ê ë → e; í ì î ï → i; ó ò ô ö õ → o; ú ù û ü → u; ý ÿ → y; ç → c. Cualquier otra
  letra (ñ, ø, æ, œ, ß, ł…) solo pasa a minúsculas.

### Normalizado del texto buscado

- Mismas reglas, salvo que el artículo inicial se quita en vez de moverse: «la isla» →
  «isla», que encuentra «isla del tesoro, la».
- Si el texto buscado es solo un artículo, no se quita: «la» → «la».

### Title case (visible)

- Cada palabra empieza en mayúscula y sigue en minúscula, salvo estas, que van en
  minúscula: el, la, los, las, lo, un, una, unos, unas, al, del, a, ante, bajo, con,
  contra, de, desde, en, entre, hacia, hasta, para, por, según, sin, sobre, tras, y, e, o,
  u, ni, que.
- Esas palabras van en mayúscula si son la primera o si siguen a un punto, dos puntos, «¿»
  o «¡»: «dune: el mesías» → «Dune: El Mesías».
- Las tildes se dejan como se escriban; no se añaden.
- Números romanos del I al XXXIX, en mayúsculas: palabras no vacías que cumplen
  `^X{0,3}(IX|IV|V?I{0,3})$` sin distinguir mayúsculas. «Lo que vi» sale «Lo que VI»:
  aceptado por el owner.
- Excepciones (Custom Metadata Type, registros en git): cada registro dice cómo se escribe
  una palabra (fbi → FBI). Mandan sobre las demás reglas. La comparación no distingue
  mayúsculas pero sí tildes: «tía» no es «TIA». Registros iniciales: FBI, CIA, TIA, MIT y
  VV.AA.
- Las excepciones mandan también sobre la mayúscula de la primera palabra y de la forzada
  por «.», «:», «¿» o «¡»: con una excepción «iPhone», «iphone: manual» → «iPhone: Manual».
  En el normalizado no cambian nada (todo va en minúsculas).
- Guiones: el guion separa partes y cada parte sigue las reglas de una palabra (mayúscula
  inicial, lista de minúsculas, romanos, excepciones). Una parte tras guion nunca cuenta
  como «primera»: «spider-man» → «Spider-Man»; «cara-a-cara» → «Cara-a-Cara»; «guerra
  fbi-cia» → «Guerra FBI-CIA»; «luis-xiv» → «Luis-XIV».
- Signos pegados: palabra = lo que va entre espacios o guiones. Los signos del principio y
  del final (comillas `"` `'`, paréntesis, corchetes, « », ¿ ¡, coma, punto, dos puntos,
  punto y coma, ! ?, puntos suspensivos) se apartan, el resto se trata con las reglas de
  palabra y se devuelven: «Dune (el regreso)» → «Dune (el Regreso)»; «fbi,» → «FBI,»;
  «"dune"» → «"Dune"».
- Mayúscula forzada: una palabra de la lista de minúsculas va en mayúscula si es la
  primera, si la palabra anterior termina en «.» o «:», o si ella misma empieza por «¿» o
  «¡»: «¿quién es el asesino?» → «¿Quién Es el Asesino?». El paréntesis y el resto de
  signos no fuerzan mayúscula: «Dune (el mesías)» → «Dune (el Mesías)».
- **Owner, 2026-12-22 (esta sesión):** la primera palabra del texto es «primera» aunque
  lleve signos delante: «(el regreso)» como texto entero → «(El Regreso)». El ejemplo del
  spec «(el regreso)» → «(el Regreso)» era un trozo dentro de un título, no el título
  entero.
- Excepciones: se compara primero la palabra con sus signos pegados y, si no casa, sin
  ellos: «vv.aa.» casa entera con «VV.AA.»; «fbi,» casa como «fbi».
- Excepciones de varias palabras: `Spelling__c` puede tener espacios («EE. UU.»). Casa con
  esas mismas palabras seguidas en el texto (ya con los espacios reducidos a uno), sin
  distinguir mayúsculas y sí tildes. Si varias casan en el mismo sitio, gana la más larga.
  El tramo que casa se escribe exactamente como la excepción y sus palabras no pasan por
  ninguna otra regla. Los signos pegados al principio y al final del tramo siguen el mismo
  criterio que en una palabra: «ee. uu.,» → «EE. UU.,». Los registros iniciales son solo
  los cinco dados (sin «EE. UU.»).
- **Owner, 2026-12-23:** en el tramo de varias palabras, los signos del texto se quitan uno
  a uno por delante y por detrás hasta que casa con la excepción tal como está escrita,
  incluidos sus propios puntos: «ee. uu.,» casa con «EE. UU.» y la coma queda fuera.
- Dentro de una palabra, la letra que sigue a un punto o a un apóstrofo va en mayúscula:
  «j.r.r. tolkien» → «J.R.R. Tolkien»; «e.t.» → «E.T.»; «o'brien» → «O'Brien»;
  «d'artagnan» → «D'Artagnan».
- Una palabra que empieza por un número no tiene letra que poner en mayúscula y el resto
  va en minúscula: «2001: una odisea» → «2001: Una Odisea»; «3ER asalto» → «3er Asalto».
- Las mayúsculas interiores se pierden salvo excepción: «McDonald» → «Mcdonald».
- Subtítulo y alias vacíos o solo con espacios se guardan vacíos.
- Ejemplo completo: «lA iSla DeL tEsOrO» → visible «La Isla del Tesoro», normalizado «isla
  del tesoro, la».

### Custom Metadata Type (nombres aprobados por el owner)

- `Spelling_Exception__mdt`, etiqueta «Excepción de escritura», plural «Excepciones de
  escritura». Un solo campo, `Spelling__c` («Escritura»): la palabra tal como se escribe
  (`FBI`, `VV.AA.`); se compara con la palabra escrita en minúsculas. `DeveloperName` de
  cada registro = la palabra sin signos (`FBI`, `CIA`, `TIA`, `MIT`, `VVAA`).
- **Owner, 2026-12-22 (esta sesión):** `Spelling__c` es Text de 80, obligatorio.
- **Owner, 2026-12-22 (esta sesión):** el XML del CMDT, su campo y sus registros los
  escribe el ejecutor a mano (no `sf-admin`, cuya definición no cubre los `__mdt`).
- **Owner, 2026-12-22 (esta sesión):** la clase se llama `TextNormalizer`; su test,
  `TextNormalizerTest`.

## Work order

Orden obligatorio: metadata → stub → tests (`test-writer`) → red → implementación.

### 1. Custom Metadata Type (a mano, por el ejecutor)

No existe ningún `__mdt` en `force-app/`: se escribe el XML estándar de Salesforce.

- `force-app/main/default/objects/Spelling_Exception__mdt/Spelling_Exception__mdt.object-meta.xml`:
  `label` «Excepción de escritura», `pluralLabel` «Excepciones de escritura»,
  `visibility` `Public`.
- `force-app/main/default/objects/Spelling_Exception__mdt/fields/Spelling__c.field-meta.xml`:
  `label` «Escritura», `type` Text, `length` 80, `required` true, `unique` false,
  `fieldManageability` `DeveloperControlled`.
- Cinco registros en `force-app/main/default/customMetadata/`, uno por fichero
  `Spelling_Exception.<DeveloperName>.md-meta.xml`, con `label` = la escritura,
  `protected` false y el valor de `Spelling__c` (`xsi:type="xsd:string"`):

  | Fichero                               | label / `Spelling__c` |
  | ------------------------------------- | --------------------- |
  | `Spelling_Exception.FBI.md-meta.xml`  | `FBI`                 |
  | `Spelling_Exception.CIA.md-meta.xml`  | `CIA`                 |
  | `Spelling_Exception.TIA.md-meta.xml`  | `TIA`                 |
  | `Spelling_Exception.MIT.md-meta.xml`  | `MIT`                 |
  | `Spelling_Exception.VVAA.md-meta.xml` | `VV.AA.`              |

- Sin cambios en `LibraryManager`: el CMDT lo lee Apex, no el usuario, y el spec no pide
  permisos sobre él.

### 2. Stub (antes de los tests)

Generar con `sf apex generate class --name TextNormalizer --output-dir force-app/main/default/classes`
(anunciarlo antes; `apiVersion` del `-meta.xml` = 68.0, como las demás clases) y dejarlo
con esta firma exacta, cuerpos devolviendo `null`:

```apex
public inherited sharing class TextNormalizer {
  // null = se cargan de Spelling_Exception__mdt.getAll() (valores de Spelling__c) la
  // primera vez que hagan falta. Los tests la asignan para usar excepciones propias.
  @TestVisible
  private static List<String> spellings;

  public static String titleCase(String text) {
    return null;
  }
  public static String normalize(String text) {
    return null;
  }
  public static String normalizeSearch(String text) {
    return null;
  }
}
```

### 3. Tests — `test-writer`

Delegar en `test-writer` la clase `TextNormalizerTest` (nueva), una prueba por criterio de
la «Definition of done». Datos que necesita:

- Clase y firmas: las del stub. Las excepciones de prueba se ponen asignando
  `TextNormalizer.spellings` antes de llamar; sin asignarla se usan los 5 registros
  desplegados.
- No hay DML ni trigger: no hace falta `TestDataFactory` ni prueba de 200 registros.
- Ningún test existente se ve afectado (la clase es nueva y nadie la llama).

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)                  | Esperado en red     | Por qué                                                                            |
| -------------------------------- | ------------------- | ---------------------------------------------------------------------------------- |
| T1–T13 (title case)              | Rojo en la aserción | El stub devuelve `null`.                                                           |
| T14 (title case de vacío / null) | Pasa                | El stub ya devuelve `null`; se acepta como guarda contra devolver `''` o espacios. |
| T15 (registros desplegados)      | Rojo en la aserción | El stub devuelve `null`.                                                           |
| N1–N5 (normalizado)              | Rojo en la aserción | El stub devuelve `null`.                                                           |
| N6 (normalizado de vacío / null) | Pasa                | Igual que T14.                                                                     |
| S1–S2 (texto buscado)            | Rojo en la aserción | El stub devuelve `null`.                                                           |

No probado — plataforma: que `Spelling__c` sea obligatorio y de 80 (lo valida el deploy).

### 5. Implementación

Implementar `TextNormalizer` hasta que todos los tests pasen, con estas reglas de
contrato (además del Context):

- `null` o texto solo con espacios → los tres métodos devuelven `null`.
- Los tres métodos aplican primero «Espacios» (recorte y tramos a un espacio).
- `normalize` / `normalizeSearch`: minúsculas → detección del artículo (con tildes aún
  puestas) → mover / quitar el artículo → quitar tildes con la tabla exacta. No usan las
  excepciones ni el title case.
- `titleCase`, precedencia por palabra o tramo: excepción de varias palabras (la más larga)
  → excepción de la palabra con signos → excepción de la palabra sin signos → romano →
  número inicial → lista de minúsculas (con mayúscula forzada) → mayúscula inicial y resto
  en minúscula, con la letra tras «.» o «'» interiores en mayúscula.
- Una parte tras guion nunca es «primera» ni forzada.
- Las excepciones se leen una sola vez por transacción (`Spelling_Exception__mdt.getAll()`,
  sin SOQL).

## Definition of done

**Automatic checks (agent verifies, in order):**

Title case (`TextNormalizer.titleCase`):

- [ ] T1 — Espacios: « la isla\tdel\ntesoro » → «La Isla del Tesoro».
- [ ] T2 — Mayúscula inicial, resto en minúscula y lista de minúsculas: «lA iSla DeL
      tEsOrO» → «La Isla del Tesoro»; «McDonald» → «Mcdonald».
- [ ] T3 — Forzada tras «.» y «:»: «dune: el mesías» → «Dune: El Mesías».
- [ ] T4 — Forzada por «¿» / «¡»: «¿quién es el asesino?» → «¿Quién Es el Asesino?».
- [ ] T5 — Signos pegados, que no fuerzan salvo en la primera palabra: «Dune (el mesías)» →
      «Dune (el Mesías)»; «"dune"» → «"Dune"»; «(el regreso)» → «(El Regreso)».
- [ ] T6 — Romanos: «lo que vi» → «Lo que VI»; «luis xxxix» → «Luis XXXIX»; «luis xl» →
      «Luis Xl».
- [ ] T7 — Excepción de una palabra, sin distinguir mayúsculas y sí tildes (con
      `spellings` = `FBI`, `TIA`): «guerra fbi» → «Guerra FBI»; «mi tía» → «Mi Tía».
- [ ] T8 — Excepción sobre la primera y sobre la forzada (con `spellings` = `iPhone`):
      «iphone: manual» → «iPhone: Manual»; «guía: iphone» → «Guía: iPhone».
- [ ] T9 — Excepción con signos y luego sin ellos (con `spellings` = `VV.AA.`, `FBI`):
      «vv.aa.» → «VV.AA.»; «fbi, cia» → «FBI, Cia».
- [ ] T10 — Excepción de varias palabras, la más larga gana y signos pegados (con
      `spellings` = `EE.`, `EE. UU.`): «ee. uu., hoy» → «EE. UU., Hoy».
- [ ] T11 — Guiones (con `spellings` = `FBI`, `CIA`): «spider-man» → «Spider-Man»;
      «cara-a-cara» → «Cara-a-Cara»; «guerra fbi-cia» → «Guerra FBI-CIA»; «luis-xiv» →
      «Luis-XIV».
- [ ] T12 — Letra tras «.» o «'» interior: «j.r.r. tolkien» → «J.R.R. Tolkien»; «o'brien» →
      «O'Brien».
- [ ] T13 — Palabra que empieza por número: «2001: una odisea» → «2001: Una Odisea»; «3ER
      asalto» → «3er Asalto».
- [ ] T14 — Vacío: `null`, `''` y « \t » → `null`.
- [ ] T15 — Registros desplegados (sin asignar `spellings`): «fbi cia tia mit vv.aa.» →
      «FBI CIA TIA MIT VV.AA.». En red: rojo en la aserción (el stub devuelve `null`).

Normalizado (`TextNormalizer.normalize`):

- [ ] N1 — Espacios, minúsculas y artículo al final: « La\tIsla del Tesoro » → «isla del
      tesoro, la»; «Lo razonable» → «razonable, lo»; «The Hobbit» → «the hobbit».
- [ ] N2 — Artículo detectado antes de quitar tildes: «Él y yo» → «el y yo».
- [ ] N3 — Solo la primera palabra entera, sin signos, seguida de espacio: «La-La Land» →
      «la-la land»; «¿La isla?» → «¿la isla?».
- [ ] N4 — Solo un artículo: «El» → «el».
- [ ] N5 — Tabla de tildes: «ÁÀÂÄÃÅ ÉÈÊË ÍÌÎÏ ÓÒÔÖÕ ÚÙÛÜ ÝŸ Ç Ñ Ø Æ Œ Ł» → «aaaaaa eeee
      iiii ooooo uuuu yy c ñ ø æ œ ł».
- [ ] N6 — Vacío: `null`, `''` y « \t » → `null`.

Texto buscado (`TextNormalizer.normalizeSearch`):

- [ ] S1 — Artículo quitado, resto de reglas iguales: « La Ísla » → «isla».
- [ ] S2 — Solo un artículo: «la» → «la».

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing (incluidos el CMDT, su campo y los 5 registros).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna: todo se comprueba con tests de Apex y deploy.

## Out of scope for this task

- Triggers y handlers: ningún objeto llama aún a `TextNormalizer` (tareas 02–04).
- `RecordNameUniqueness` y `LocationHandler`: no se tocan, aunque `RecordNameUniqueness`
  tenga su propia tabla `FOLDING` (la sustitución es de las tareas 02 y 03).
- Campos `Normalized_Name__c` / `Normalized_Alias__c`, `Alias__c`, `LibraryManager`.
- Tests existentes, datos de ejemplo y `docs/behaviour/`.
- La pantalla de búsqueda: solo el método `normalizeSearch`.
