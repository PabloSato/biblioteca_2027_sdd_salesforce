# Journal 011 — feat/book-edition-service — Decisions

Branch: feat/book-edition-service

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-18 — Tarea 01: `Author__c.Code__c` y datos de ejemplo limpiados

Decision: Se limpiaron los datos de ejemplo con `node scripts/sample-data.js clean` (41 registros borrados) antes de cualquier deploy de la rama. Se creó `Author__c.Code__c` («Código», texto de 20, External ID, único sin distinguir mayúsculas, opcional) con su permiso en `LibraryManager`, y no está en el layout. VV.AA. (`a07fj00001SqnN4AAJ`) tiene `Code__c` = `VVAA` en el seed y en la org (`sf data update record`, con aprobación del owner). Deploy a `biblioteca` correcto; gates en verde (393/393 tests, lint sin Critical ni High).
Why: Que `BookService` y los handlers encuentren VV.AA. por `Code__c` = `VVAA` y nunca por un Id escrito en el código.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `data/seed/Author__c.json`

### 2026-12-18 — Tarea 01: Prettier reformatea la etiqueta `description` larga

Decision: `prettier --write` partió `<description>` de `Code__c.field-meta.xml` en dos líneas (`<description` / `>Código…</description>`). Es XML válido y el texto no cambia; se dejó así para que el pre-commit pase.
Why: La línea larga hacía que Prettier marcara el archivo, y el pre-commit ejecuta Prettier sobre los archivos en staging.
Alternatives rejected: Acortar la descripción (no se cambia un texto que la tarea fija literalmente).
Files touched: `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`
