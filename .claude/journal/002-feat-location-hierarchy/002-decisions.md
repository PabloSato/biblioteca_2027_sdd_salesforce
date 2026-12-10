# Journal 002 — feat/location-hierarchy — Decisions

Branch: feat/location-hierarchy

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-10 — Spec: `Unique_Key__c` con trigger Apex + handler, no con Flow

Decisión: `Unique_Key__c` lo rellena un trigger Apex (before insert / before update), uno por
objeto, que delega en una única clase `LocationHandler`.
Motivo: la normalización de texto de los nombres llegará más adelante en Apex y tiene que
ejecutarse en el mismo handler, antes de calcular la clave; por eso no se hace con Flow.
Alternativas descartadas: Flow before-save para calcular la clave.
Ficheros tocados: ninguno (decisión de la spec, registrada en la Fase 2).

### 2026-12-10 — Plan: decisiones técnicas aprobadas por el propietario

Decisión: (1) `LocationHandler` expone `enforceUniqueNameInParent(newRecords, oldMap,
parentField, duplicateMessage)` y `blockDeleteWithChildren(oldRecords, childType,
childParentField, message)`. (2) `Unique_Key__c` con `caseSensitive` true. (3) Sin
`fieldPermissions` para los lookups obligatorios en `LibraryManager`; si el despliegue se
comporta distinto, se para y se avisa. (4) El mensaje de borrado en castellano se comprueba
con tests Apex (un único error, texto exacto) y en la interfaz por el propietario; si gana el
mensaje de Restrict, se para y se avisa. (5) Hijo sin padre por API: lo rechaza la
comprobación estándar de campo obligatorio, sin mensaje propio.
Motivo: dejar las tareas sin elecciones abiertas; cortes verticales por objeto, con el
bloqueo de borrado de cada contenedor en la tarea que crea a su hijo.
Alternativas descartadas: tareas por capas (metadata / Apex / tests).
Ficheros tocados: .claude/journal/002-feat-location-hierarchy/002-plan.md, tasks/01–05
