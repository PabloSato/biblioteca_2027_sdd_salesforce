# Journal 012 — feat/name-normalization — Decisions

Branch: feat/name-normalization

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-22 — Nombre de la utilidad de texto

Decision: la clase se llama `TextNormalizer`, con `titleCase`, `normalize` y
`normalizeSearch`; su test, `TextNormalizerTest`.
Why: el spec no le daba nombre y la tarea 01 tiene que fijarlo para `test-writer`.
Alternatives rejected: `NameFormatter`, `SpanishText`.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Campo `Spelling_Exception__mdt.Spelling__c`

Decision: Text de 80, obligatorio.
Why: ninguna excepción puede ser más larga que un nombre (80).
Alternatives rejected: Text de 255; Text de 80 opcional.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Primera palabra con signos delante

Decision: la primera palabra del texto cuenta como «primera» aunque lleve signos delante:
«(el regreso)» como texto entero → «(El Regreso)». El ejemplo del spec «(el regreso)» →
«(el Regreso)» era un trozo dentro de un título, no el título entero («Dune (el regreso)»
→ «Dune (el Regreso)»).
Why: el spec se contradecía entre la regla de «primera» y ese ejemplo.
Alternatives rejected: que un signo de apertura impida la mayúscula de la primera palabra.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-22 — Quién escribe el Custom Metadata Type

Decision: el XML de `Spelling_Exception__mdt`, su campo y sus 5 registros los escribe el
ejecutor a mano, con el formato estándar de Salesforce, y los valida el deploy.
Why: ni `sf-admin` ni la skill `custom-object-metadata` cubren los `__mdt`.
Alternatives rejected: asignárselo a `sf-admin`.
Files touched: `.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-23 — Tarea 01 retomada de una sesión interrumpida

Decision: la sesión anterior dejó sin commit la metadata, la implementación de
`TextNormalizer` y su test, sin red registrado. Con el visto bueno del owner, se guardó la
implementación en el scratchpad, se repuso el stub, `test-writer` revisó el test (sin
cambios) y pasó el red (2 pasan, T14 y N6; 21 en rojo en la aserción), y se restauró la
implementación.
Why: la tarea exige el orden metadata → stub → tests → red → implementación.
Alternatives rejected: aceptar la implementación sin red; borrarlo todo y empezar de cero.
Files touched: `force-app/main/default/classes/TextNormalizer.cls`

### 2026-12-23 — Signos pegados en excepciones de varias palabras (T10)

Decision: en un tramo de varias palabras se quitan signos del texto, uno a uno por delante
y por detrás, hasta que casa con la excepción tal como está escrita, incluidos sus propios
puntos: «ee. uu., hoy» con `EE. UU.` → «EE. UU., Hoy» (la coma queda fuera).
Why: la regla «primero con signos y, si no casa, sin ellos», aplicada al pie de la letra,
no casa `ee. uu.,` (con signos le sobra la coma, sin signos le falta el punto) y T10
espera que case.
Alternatives rejected: quitar los signos también de la excepción y comparar los núcleos.
Files touched: `force-app/main/default/classes/TextNormalizer.cls`,
`.claude/journal/012-feat-name-normalization/tasks/01-text-utility.md`

### 2026-12-23 — `run-deploy.sh` despliega solo los ficheros de la tarea

Decision: el owner cambió `scripts/gates/run-deploy.sh` para desplegar solo los ficheros de
`force-app` creados o cambiados, y pasar las clases de test cambiadas más el `<Clase>Test`
de cada clase cambiada. Documentado en `docs/quality-gates.md` (sección nueva del 23 de
diciembre).
Why: el primer deploy real de la tarea 01 dio 23/23 en verde y `Status: Failed`: con todo
`force-app` en el paquete y `RunSpecifiedTests`, Salesforce exige un 75 % de cobertura de
cada clase con los tests ejecutados, y las 32 clases de otras tareas estaban al 0 %.
Alternatives rejected: `RunLocalTests` en cada deploy (vuelve a la espera larga).
Files touched: `scripts/gates/run-deploy.sh`, `docs/quality-gates.md`
