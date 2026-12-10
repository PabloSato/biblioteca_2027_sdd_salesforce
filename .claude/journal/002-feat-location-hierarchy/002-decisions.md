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

### 2026-12-10 — Tarea 01: `House__c` construido con las mismas convenciones que Universe

Decisión: (1) `House__c` copia los ajustes de `Universe__c` (sin `gender`, sin campos propios);
`startsWith` Consonant. (2) `HouseTrigger` (before insert / before update) solo llama a
`RecordNameUniqueness.enforce` con el mensaje «Ya existe una casa con ese nombre.»; no se
toca `RecordNameUniqueness`. (3) Layout solo con `Name` obligatorio y sin listas
relacionadas (llegarán con la tarea 02). (4) Pestaña con icono `Custom24: Building`.
(5) `LibraryManager` con Read/Create/Edit/Delete sobre `House__c`, sin View All / Modify All.
Motivo: reutilizar la lógica de unicidad ya probada en la rama 001 en lugar de duplicarla.
Observaciones: el test `nameIsStoredTrimmed` ya pasaba en rojo porque la plataforma recorta
los espacios al guardar; se mantiene como garantía. El dry-run marca como `Changed` objetos y
layouts existentes sin que se hayan tocado (ruido de normalización). Verificado por el
propietario en el org: pestaña «Casas» con icono, registro «Casa»/«Nombre» y mensaje de
duplicado en Nombre.
Alternativas descartadas: ninguna.
Ficheros tocados: objects/House__c/House__c.object-meta.xml, triggers/HouseTrigger.trigger,
classes/HouseTriggerTest.cls, layouts/House__c-House Layout.layout-meta.xml,
tabs/House__c.tab-meta.xml, permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-10 — Tarea 02: `Room__c`, `LocationHandler` y bloqueo de borrado de Casa

Decisión: (1) `Room__c` con lookup obligatorio `House__c` (Restrict) y `Unique_Key__c`
(texto 100, único, `caseSensitive` true) calculada siempre por `LocationHandler`:
Id de 18 caracteres + `|` + nombre recortado en minúsculas. (2) `LocationHandler` con las dos
firmas fijadas en el plan; `RoomTrigger` solo llama a `enforceUniqueNameInParent`.
(3) `HouseTrigger` gana `before delete` y llama a `blockDeleteWithChildren`; la rama de
insert/update no cambia. (4) `blockDeleteWithChildren` usa una única consulta en modo usuario
con `GROUP BY` sobre el lookup, que devuelve una fila por padre y no una por hijo; el resultado
es el mismo que listar los hijos. (5) Sin `fieldPermissions` para `Room__c.House__c` en
`LibraryManager`; el despliegue lo aceptó sin problemas. (6) Pestaña con icono
`Custom33: Desk`; el layout de Casa gana la lista relacionada «Habitaciones».
Motivo: un único manejador compartido para las tres entidades hijas, de modo que la
normalización futura de nombres viva en un solo sitio.
Observaciones: con el manejador vacío fallaban 14 de 71 tests (rojo), y en los de borrado salía
el mensaje de Restrict; con la lógica implementada pasan 71/71 y llega el mensaje en castellano,
con un único error, tanto en borrado individual como masivo (200). Prettier reformateó los
triggers generados por `sf`. Verificado por el propietario en el org: pestaña, layouts, lista
relacionada y ambos mensajes en la interfaz.
Alternativas descartadas: ninguna.
Ficheros tocados: objects/Room__c/ (objeto y campos `House__c`, `Unique_Key__c`),
classes/LocationHandler.cls, classes/LocationHandlerTest.cls, classes/RoomTriggerTest.cls,
classes/HouseTriggerTest.cls, triggers/RoomTrigger.trigger, triggers/HouseTrigger.trigger,
layouts/Room__c-Room Layout.layout-meta.xml, layouts/House__c-House Layout.layout-meta.xml,
tabs/Room__c.tab-meta.xml, permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-10 — Tarea 03: `Bookcase__c` y bloqueo de borrado de Habitación

Decisión: (1) `Bookcase__c` («Estantería») con lookup obligatorio `Room__c` (Restrict,
relación `Bookcases`) y `Unique_Key__c` (texto 100, único), copiando el patrón de `Room__c`.
(2) `BookcaseTrigger` (`before insert, before update`) solo llama a
`LocationHandler.enforceUniqueNameInParent`; `LocationHandler` y `RecordNameUniqueness` no se
han tocado. (3) `RoomTrigger` gana `before delete` y llama a `blockDeleteWithChildren` con el
mensaje de estanterías; la rama de insert/update no cambia. (4) Sin `fieldPermissions` para
`Bookcase__c.Room__c` en `LibraryManager`; el despliegue lo aceptó. (5) Pestaña con icono
`Custom57: Building Block`; el layout de Habitación gana la lista relacionada «Estanterías».
Motivo: reutilizar el manejador compartido para que la lógica de nombres únicos y de borrado
viva en un solo sitio.
Observaciones: no hubo fase roja real contra la org, porque cada ejecución del gate es un
dry-run de todo el proyecto y los tests de `Room` no compilan sin `Bookcase__c`; solo se vio el
verde (84/84 tests, cobertura ≥ 90 % por clase). En los tests de borrado llegó el mensaje en
castellano con un único error, tanto individual como masivo (200), sin el de Restrict. Lint sin
violaciones Critical ni High. Verificado por el propietario en el org: pestaña, layouts, lista
relacionada y ambos mensajes en la interfaz.
Alternativas descartadas: ninguna.
Ficheros tocados: objects/Bookcase__c/ (objeto y campos `Room__c`, `Unique_Key__c`),
classes/BookcaseTriggerTest.cls, classes/RoomTriggerTest.cls, triggers/BookcaseTrigger.trigger,
triggers/RoomTrigger.trigger, layouts/Bookcase__c-Bookcase Layout.layout-meta.xml,
layouts/Room__c-Room Layout.layout-meta.xml, tabs/Bookcase__c.tab-meta.xml,
permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-10 — Tarea 04: `Shelf__c` y bloqueo de borrado de Estantería

Decisión: (1) `Shelf__c` («Balda») con lookup obligatorio `Bookcase__c` (Restrict, relación
`Shelves`) y `Unique_Key__c` (texto 100, único), copiando el patrón de `Bookcase__c`.
(2) `ShelfTrigger` (`before insert, before update`) solo llama a
`LocationHandler.enforceUniqueNameInParent`; `LocationHandler` y `RecordNameUniqueness` no se
han tocado. Balda no tiene hijos en esta feature, así que no lleva `before delete`.
(3) `BookcaseTrigger` gana `before delete` y llama a `blockDeleteWithChildren` con el mensaje de
baldas; la rama de insert/update no cambia. (4) Sin `fieldPermissions` para
`Shelf__c.Bookcase__c` en `LibraryManager`; el despliegue lo aceptó. (5) Pestaña con icono
`Custom13: Box`; el layout de Estantería gana la lista relacionada «Baldas».
Motivo: reutilizar el manejador compartido para que la lógica de nombres únicos y de borrado
viva en un solo sitio.
Observaciones: no se ejecutó una fase roja real; los tests y los cuerpos de los triggers se
escribieron seguidos y solo se vio el verde (98/98 tests, cobertura ≥ 90 % por clase). En los
tests de borrado llegó el mensaje en castellano con un único error, tanto individual como
masivo (200), sin el de Restrict. Lint sin violaciones Critical ni High. Verificado por el
propietario en el org: pestaña, layouts, lista relacionada y ambos mensajes en la interfaz.
Alternativas descartadas: ninguna.
Ficheros tocados: objects/Shelf__c/ (objeto y campos `Bookcase__c`, `Unique_Key__c`),
classes/ShelfTriggerTest.cls, classes/BookcaseTriggerTest.cls, triggers/ShelfTrigger.trigger,
triggers/BookcaseTrigger.trigger, layouts/Shelf__c-Shelf Layout.layout-meta.xml,
layouts/Bookcase__c-Bookcase Layout.layout-meta.xml, tabs/Shelf__c.tab-meta.xml,
permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-10 — Tarea 05: documentación de comportamientos

Decisión: se crean `docs/behaviour/House__c.md`, `Room__c.md`, `Bookcase__c.md` y `Shelf__c.md`
con las entradas exactas de la tarea (nombre obligatorio y recortado, clave única calculada,
nombre único, bloqueo de borrado y los resúmenes cruzados). Se documenta la diferencia
conocida y aceptada: en Casa los acentos no cuentan y en Habitación, Estantería y Balda sí,
hasta que llegue la normalización de texto.
Motivo: dejar escrito lo que ocurre al guardar o borrar y no se ve en el registro.
Observaciones: antes de escribir se comprobó cada entrada contra los triggers,
`LocationHandler`, `RecordNameUniqueness` y los campos citados (eventos, mensajes carácter a
carácter, formato de clave, plegado `ñ`/`ç`, primero gana en lote, Restrict); no hubo
diferencias. Lint sin violaciones Critical ni High; 98/98 tests y cobertura ≥ 90 % por clase.
Despliegue no aplicable: no se tocó `force-app/`.
Alternativas descartadas: ninguna.
Ficheros tocados: docs/behaviour/House__c.md, docs/behaviour/Room__c.md,
docs/behaviour/Bookcase__c.md, docs/behaviour/Shelf__c.md
