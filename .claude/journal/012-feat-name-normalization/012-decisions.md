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
