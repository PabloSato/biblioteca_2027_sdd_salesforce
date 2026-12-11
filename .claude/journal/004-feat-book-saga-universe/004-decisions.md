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

### 2026-12-11 — Tarea 02: valor de `Reading_Status__c` en el script de comprobación

Decision: el script anónimo de comprobación de `Effective_Universe__c` crea los libros con `Reading_Status__c = 'Pending'`, valor existente del Global Value Set `ReadingStatus`.
Why: `Reading_Status__c` es obligatorio a nivel de campo y la tarea no indicaba valor; es solo para datos de prueba que se deshacen con rollback. Comunicado al propietario en la Gate A, que la aprobó.
Alternatives rejected: —
Files touched: — (script en el scratchpad, fuera del repositorio)

### 2026-12-11 — Tarea 02: la caché de Lightning ocultaba los cambios

Decision: tras desplegar cambios de layout o etiquetas, el propietario recarga la página forzando la recarga (Cmd + Shift + R) antes de verificar.
Why: en la primera verificación la página de detalle de un Libro mostraba el layout y la etiqueta antiguos («Es cómic», sin la sección «Saga y universo») aunque la org ya tenía los cambios; tras la recarga forzada se veía todo bien.
Alternatives rejected: —
Files touched: .claude/journal/004-feat-book-saga-universe/tasks/02-book-page-effective-universe.md

### 2026-12-11 — Tarea 02: comandos tal cual se anuncian

Decision: el propietario añadió a `CLAUDE.md` que cada comando se lanza exactamente como se anuncia, solo en su llamada (sin `cd`, `&&`, `;`, pipes ni redirecciones), y que un despliegue `--dry-run` también necesita anuncio y aprobación.
Why: en esta tarea el agente añadió `| tail`, `| grep` y `2>&1` a comandos aprobados y lanzó un `--dry-run` de los dos campos sin anunciarlo. No cambió nada en la org, pero los comandos no eran los aprobados.
Alternatives rejected: —
Files touched: CLAUDE.md

### 2026-12-11 — Tarea 02 completada

Decision: fórmula `Book__c.Effective_Universe__c` («Universo efectivo», HYPERLINK con `_self`) y etiqueta de `Is_Comic__c` cambiada a «Cómic», creadas por `sf-admin` sin diferencias con el encargo; sección «Saga y universo» en `Book__c-Book Layout`; lectura sin edición en `LibraryManager`. Desplegado en `biblioteca`; comprobación anónima 6/6 correcta y sin datos residuales; gates verdes (157/157 tests, cobertura ≥ 90 % por clase; lint sin Critical/High). Gate B aprobada y verificación en la org confirmada por el propietario.
Why: cumplimiento de la tarea 02. El propietario no está convencido de mostrar a la vez «Universo» y «Universo efectivo» y lo replanteará en otra sesión antes de seguir.
Alternatives rejected: —
Files touched: force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml, force-app/main/default/objects/Book__c/fields/Is_Comic__c.field-meta.xml, force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml, force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-11 — Replanificación: etiquetas «Universo propio» y «Universo»

Decision: se mantienen los dos campos; `Book__c.Universe__c` pasa a «Universo propio» con el texto de ayuda «Solo para libros sin saga: un libro de una saga toma el universo de su saga» (sin punto final) y `Book__c.Effective_Universe__c` pasa a «Universo», sin texto de ayuda. El orden de la sección «Saga y universo» no cambia. Nueva tarea 03 (`book-universe-labels`); la de bloqueos de borrado pasa a 04 y la de documentación a 05. En la spec se recogen además las dos enmiendas ya aprobadas en la tarea 01 (un error por campo; redondeo en `BookHandler`), y la tarea 05 las documenta.
Why: tener «Universo» y «Universo efectivo» a la vez en la página no convencía al propietario. La fórmula ya hacía lo que quería (universo de la saga, si no el del libro, si no vacío); el problema era solo de presentación, y quitar `Universe__c` del diseño impediría asignar el universo propio desde la interfaz.
Alternatives rejected: página Lightning con campos condicionales (se hará más adelante, junto con las páginas de los demás objetos); mostrar solo la fórmula (el universo propio no se podría editar desde la interfaz).
Files touched: .claude/journal/004-feat-book-saga-universe/004-spec.md, 004-plan.md, tasks/03-book-universe-labels.md, tasks/04-saga-universe-delete-block.md, tasks/05-documentation.md, .claude/status.md

### 2026-12-11 — Tarea 03 completada

Decision: `Book__c.Universe__c` pasa a «Universo propio» con `inlineHelpText` «Solo para libros sin saga: un libro de una saga toma el universo de su saga» (sin punto final, colocado entre `deleteConstraint` y `label`) y `Book__c.Effective_Universe__c` pasa a «Universo», sin ayuda y con la fórmula intacta. Cambios hechos por `sf-admin` sin diferencias con el encargo (los dos diffs coinciden elemento a elemento). Desplegado en `biblioteca` sin errores; el despliegue no rechazó la etiqueta «Universo» en el campo de fórmula. Gates verdes: lint sin Critical/High; 157/157 tests y cobertura ≥ 90 % por clase. Gate B aprobada y verificación en la org confirmada por el propietario (sin Apex nuevo, sin tests nuevos).
Why: cumplimiento de la tarea 03, a raíz de la replanificación: «Universo» y «Universo efectivo» juntos confundían.
Alternatives rejected: —
Files touched: force-app/main/default/objects/Book__c/fields/Universe__c.field-meta.xml, force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml

### 2026-12-11 — Tarea 04 completada

Decision: `SagaTrigger` añade `before delete` y reutiliza `LocationHandler.blockDeleteWithChildren` sin cambios (mensaje de saga con libros). `UniverseTrigger`, en su rama de borrado, consulta además `Book__c.Universe__c` (`WITH USER_MODE`) y lanza como máximo un `addError` por universo: sagas y libros → mensaje combinado; solo sagas → mensaje anterior; solo libros → mensaje de libros. Un libro que llega al universo por su saga no cuenta aparte (lo cubre el bloqueo por sagas). Listas relacionadas «Libros» en `Saga__c-Saga Layout` (Nº en la saga, Título, Estado de lectura; orden por Nº en la saga asc.) y en `Universe__c-Universe Layout` (Título, Estado de lectura; orden por Título asc.), tras «Sagas». Tests nuevos escritos por `test-writer` (4 en `SagaTriggerTest`, 5 en `UniverseTriggerTest`); rojo previo: 5 fallos en aserciones (4 con `DELETE_FAILED`, 1 con el mensaje de sagas en vez del combinado). Ningún test ve `DELETE_FAILED` tras la implementación. `LocationHandler` y `RecordNameUniqueness` sin cambios. Gates verdes: lint sin Critical/High; 166/166 tests y cobertura ≥ 90 % por clase. Desplegado en `biblioteca` (Deploy ID `0Affj00000dTugHCAS`). Gate B aprobada y verificación en la org confirmada por el propietario.
Why: cumplimiento de la tarea 04.
Alternatives rejected: —
Files touched: force-app/main/default/triggers/SagaTrigger.trigger, force-app/main/default/triggers/UniverseTrigger.trigger, force-app/main/default/classes/SagaTriggerTest.cls, force-app/main/default/classes/UniverseTriggerTest.cls, force-app/main/default/layouts/Saga__c-Saga Layout.layout-meta.xml, force-app/main/default/layouts/Universe__c-Universe Layout.layout-meta.xml

### 2026-12-11 — Tarea 05 completada: la rama queda `Complete`

Decision: documentados en `docs/behaviour/Book__c.md`, `Saga__c.md` y `Universe__c.md` los comportamientos de esta rama (reglas de saga, número y universo; unicidad del número con `Unique_Key__c`; universo efectivo; bloqueos de borrado de saga y universo) y la limitación conocida de la restauración desde la papelera. En `Universe__c.md` la sección «No se puede borrar si tiene sagas» pasa a «…sagas o libros»; en `Saga__c.md` se actualiza el enlace del resumen del universo. Antes de escribir se comprobó cada entrada contra el código y la metadata citados (eventos de los triggers, mensajes carácter a carácter, campos de error, un error por campo, formato de la clave, redondeo HALF_UP, primero gana en una carga, fórmula, etiquetas, Restrict y ausencia de `after undelete`) sin ninguna diferencia. Gates verdes: lint sin Critical/High; 166/166 tests y cobertura ≥ 90 % por clase. Sin cambios en `force-app/`, por lo que no hubo despliegue. Gate B aprobada; sin parte verificable por el propietario.
Why: cumplimiento de la tarea 05.
Alternatives rejected: —
Files touched: docs/behaviour/Book__c.md, docs/behaviour/Saga__c.md, docs/behaviour/Universe__c.md
