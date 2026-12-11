# Journal 004 — feat/book-saga-universe — Decisions

Branch: feat/book-saga-universe

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-11 — Tarea 01: redondeo de «Nº en la saga» en el handler

Decision: `BookHandler.enforceSagaRules` redondea `Saga_Number__c` a 2 decimales (HALF_UP) antes de aplicar las reglas y calcular `Unique_Key__c` (2.555 → 2.56, clave `…|2.56`).
Why: al guardar desde Apex, la plataforma NO redondea el número a la escala del campo (se guardaba 2.555), así que el número guardado y la clave no coincidían; la tarea mandaba parar en ese caso. Aprobado por el propietario.
Alternatives rejected: confiar en el redondeo de la plataforma (falso para Apex).
Files touched: force-app/main/default/classes/BookHandler.cls, .claude/journal/004-feat-book-saga-universe/tasks/01-book-saga-rules.md

### 2026-12-11 — Tarea 01: un solo error por campo

Decision: si un libro incumple varias reglas sobre el mismo campo, solo se lanza el error que el usuario debe corregir primero: sin saga, solo «El número en la saga solo se puede indicar si el libro pertenece a una saga.» (la regla de negativo solo aplica con saga); un número negativo no se comprueba como repetido. Los errores en campos distintos siguen mostrándose todos juntos. `test-writer` cambió el caso (b) de `severalBrokenRulesShowAllErrors` y añadió `negativeNumberIsNotCheckedForDuplicates`.
Why: Salesforce solo conserva un error por campo (el último `addError` sobrescribe al anterior), probado con `field.addError` y con `record.addError(SObjectField, String)`. La regla original («todos los errores juntos», dos errores en `Saga_Number__c`) era imposible. Aprobado por el propietario.
Alternatives rejected: juntar los dos mensajes en un solo texto (peor lectura); error a nivel de registro (sin campo).
Files touched: force-app/main/default/classes/BookHandler.cls, force-app/main/default/classes/BookTriggerTest.cls, .claude/journal/004-feat-book-saga-universe/tasks/01-book-saga-rules.md

### 2026-12-11 — Tarea 01 completada

Decision: campos `Book__c.Saga__c`, `Saga_Number__c`, `Universe__c`, `Unique_Key__c` (creados por `sf-admin`, sin diferencias con el encargo), permisos en `LibraryManager`, reglas y unicidad en `BookHandler.enforceSagaRules` llamado desde `BookTrigger`. Gates verdes (157/157 tests, cobertura ≥ 90 % por clase; lint sin Critical/High) y desplegado en `biblioteca` (Deploy ID `0Affj00000dQOWUCA4`). Gate B aprobada por el propietario.
Why: cumplimiento de la tarea 01.
Alternatives rejected: —
Files touched: force-app/main/default/objects/Book__c/fields/{Saga__c,Saga_Number__c,Universe__c,Unique_Key__c}.field-meta.xml, force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml, force-app/main/default/classes/BookHandler.cls, force-app/main/default/classes/BookTriggerTest.cls, force-app/main/default/triggers/BookTrigger.trigger
