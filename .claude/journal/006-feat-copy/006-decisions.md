# Journal 006 — feat/copy — Decisions

Branch: feat/copy

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-12 — Fase 2: las copias de prueba consumen C-00001…C-00003

Decision: se acepta que las tres copias de prueba «PRUEBA 006» que crea el agente en la org
(tarea 01) se queden con `C-00001`, `C-00002` y `C-00003`. Al borrarlas el contador no
vuelve atrás: la primera copia real del dueño será `C-00004` o posterior. La tarea 01
comprueba que las copias de prueba salen como `C-00001`…`C-00003`. Si los tests Apex
(tareas 02 y 03) también consumen números del contador de la org, se informa al dueño sin
tocar nada.
Why: la spec pide a la vez «la primera copia es `C-00001`» y crear copias de prueba en la
org; el dueño eligió aceptar el salto.
Alternatives rejected: reiniciar el contador con un nuevo deploy de `startingNumber` (no
está comprobado que funcione); reabrir la spec para cambiar la comprobación.
Files touched: `.claude/journal/006-feat-copy/tasks/01-copy-object.md`.

### 2026-12-13 — Tarea 01: `description` en objeto y campos, y formato del tab generado

Decision: `sf-admin` añadió un `<description>` en español a `Copy__c` y a sus campos
`Edition__c` y `Shelf__c`, porque la skill `custom-object-metadata` lo exige en todo objeto
y campo nuevo; el encargo de la tarea no lo mencionaba. Se acepta tal cual (aprobado por el
dueño en el Gate B). Además, `sf schema generate tab` escribe `Copy__c.tab-meta.xml` sin
espacio en `?>` y sin salto de línea final, distinto de `Edition__c.tab-meta.xml`; los
elementos son idénticos (`customObject` true, `motif` `Custom45: Ticket`), así que solo es
formato. Al desplegar, la org añade a cada layout una sección `CustomLinks` vacía: la pone la
plataforma, no es una desviación.
Result: deploy correcto (114/114), `startingNumber` 1 aceptado; las copias de prueba salieron
`C-00001`…`C-00003`; la consulta de la spec dio lo esperado y no queda ningún registro
«PRUEBA 006». El contador de `Copy__c` queda en 3: la primera copia real será `C-00004` o
posterior.
Why: cumplir la regla de la skill sin reabrir la tarea; el formato del tab no afecta al
despliegue.
Alternatives rejected: quitar las `description` (incumple la skill); reescribir a mano el
tab (la regla pide usar el generador).
Files touched: `force-app/main/default/objects/Copy__c/`, `tabs/Copy__c.tab-meta.xml`,
`layouts/Copy__c-Copy Layout.layout-meta.xml`, `layouts/Edition__c-Edition Layout.layout-meta.xml`,
`layouts/Shelf__c-Shelf Layout.layout-meta.xml`, `permissionsets/LibraryManager.permissionset-meta.xml`.

### 2026-12-13 — Tarea 02: bloqueo de borrado de ediciones con copias

Decision: `EditionTrigger` gana `before delete` y, al borrar, llama a
`LocationHandler.blockDeleteWithChildren` (sin cambios) con `Copy__c` / `Copy__c.Edition__c` y
el mensaje exacto de la spec. En insert y update se mantienen las dos llamadas a
`EditionHandler`, en el mismo orden. No hay clases ni triggers nuevos.
Result: el rojo coincidió con la tabla (2 rojos por aserción con `DELETE_FAILED`, 3 ya en
verde). Después: 216/216 tests en verde, cobertura ≥ 90 % por clase, lint sin Critical ni
High, deploy correcto (114/114). `LocationHandler` y `EditionHandler` sin cambios. Los tests
consumieron números del contador `C-` de `Copy__c` (se vio `C-100004`); no se tocó nada, como
se decidió en la Fase 2.
Why: mismo patrón que el resto de bloqueos de borrado del proyecto; Restrict queda como red de
seguridad y el mensaje en castellano sale a nivel de registro.
Alternatives rejected: ninguna.
Files touched: `force-app/main/default/triggers/EditionTrigger.trigger`,
`force-app/main/default/classes/EditionTriggerTest.cls`.

### 2026-12-13 — Tarea 03: bloqueo de borrado de baldas con copias

Decision: `ShelfTrigger` gana `before delete` y, al borrar, llama a
`LocationHandler.blockDeleteWithChildren` (sin cambios) con `Copy__c` / `Copy__c.Shelf__c` y
el mensaje exacto de la spec. En insert y update se mantiene la llamada a
`LocationHandler.enforceUniqueNameInParent`. Misma forma `if (Trigger.isDelete) … else …` que
`BookcaseTrigger`. No hay clases ni triggers nuevos.
Result: el rojo coincidió con la tabla (2 rojos por aserción con `DELETE_FAILED`, 2 ya en
verde; 218 de 220 en verde en rojo). Después: 220/220 tests en verde, cobertura ≥ 90 % por
clase, lint sin Critical ni High (317 hallazgos Moderate, Low e Info), deploy correcto
(114/114). `LocationHandler` sin cambios. Los tests consumieron números del contador `C-` de
`Copy__c`; no se tocó nada, como se decidió en la Fase 2.
Why: mismo patrón que el resto de bloqueos de borrado del proyecto; Restrict queda como red de
seguridad y el mensaje en castellano sale a nivel de registro.
Alternatives rejected: ninguna.
Files touched: `force-app/main/default/triggers/ShelfTrigger.trigger`,
`force-app/main/default/classes/ShelfTriggerTest.cls`.

### 2026-12-13 — Tarea 04: documentación de comportamientos

Decision: se crea `docs/behaviour/Copy__c.md` (dos resúmenes: la edición y la balda de una
copia no se pueden borrar) y se actualizan `docs/behaviour/Edition__c.md` (la entrada de
borrado en cascada deja de decir «se puede borrar siempre»; sección nueva «No se puede borrar
si tiene copias») y `docs/behaviour/Shelf__c.md` (misma sección nueva). Texto exacto de la
tarea.
Result: cada entrada se comprobó contra `EditionTrigger`, `ShelfTrigger`,
`LocationHandler.blockDeleteWithChildren` y los campos `Copy__c.Edition__c` y
`Copy__c.Shelf__c`: mensajes idénticos, error a nivel de registro, Restrict y obligatorios.
Sin diferencias. Prettier no marca los archivos tocados (avisa de `eslint.config.js`,
`jest.config.js`, `package.json` y `README.md`, que ya estaban así y no se tocaron). Lint sin
Critical ni High; 220/220 tests en verde, cobertura ≥ 90 % por clase. Sin deploy: no cambia
nada en `force-app/`.
Why: documentar lo que pasa al borrar y no se ve en el registro, como pide la regla del
proyecto.
Alternatives rejected: ninguna.
Files touched: `docs/behaviour/Copy__c.md`, `docs/behaviour/Edition__c.md`,
`docs/behaviour/Shelf__c.md`.
