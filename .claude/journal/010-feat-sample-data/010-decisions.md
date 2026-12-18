# Journal 010 — feat/sample-data — Decisions

Branch: feat/sample-data

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-14 — Tarea 01: la org tenía pruebas viejas y se limpió antes de verificar

- El paso 1 de la verificación (Baseline) no se cumplía: la org tenía 12 registros de
  pruebas antiguas (`Casa 1`, `Room 1`/`Room 2`, `Estante1` ×2, `autor1`, `Universo 1`/`Universo 2`,
  `Saga 1`, `demo1`/`Demo2`/`Demo 2`, `LA-0000`) además de «VV.AA.».
- Decisión del dueño: borrarlos todos salvo «VV.AA.». Se borraron uno a uno con
  `sf data delete record` (borrado normal, a la papelera), con aprobación de cada comando, y
  el recuento volvió a Baseline.

### 2026-12-14 — Tarea 01: el mensaje de error de la carga es el `message` del JSON de `sf`

- Cuando una carga falla, `sf data import tree` devuelve `message` = «Data Import failed»
  (sin el motivo de la validación). El script lo muestra tal cual, como define la tarea. El
  dueño aprobó el Gate B sin pedir cambios. Si se quiere el detalle real, hay que leer otro
  campo del JSON de error: sería un cambio de la tarea, no se hizo.

### 2026-12-14 — Tarea 01: observaciones de entorno (sin cambios de código)

- `clean` con 41 registros tarda más de 2 minutos (una llamada a `sf` por registro): hay que
  lanzarlo en segundo plano y esperar a que termine, sin lanzar una segunda copia.
- La `main` local no tiene el PR #16, así que `git diff main -- force-app` no sale vacío. La
  comprobación válida es `git diff HEAD --stat -- force-app` (vacío).
- `npm run prettier:verify` avisa de 5 ficheros anteriores a la rama (tarea 04 del journal
  008, `eslint.config.js`, `jest.config.js`, `package.json`, `README.md`): fuera de alcance,
  no se tocaron.
- La rama termina con los 41 registros de ejemplo cargados en `biblioteca`; el fichero de Ids
  `data/sample/loaded-ids.json` está fuera de git.

### 2026-12-14 — Tarea 02: la rama de referencia es `develop`, no `main`

- El dueño aclara que la rama de referencia del proyecto es `develop`. La comprobación
  «la rama no cambia nada en `force-app/`» se hace con `git diff develop --stat -- force-app`
  (vacío). No hay nada que documentar en `docs/behaviour/`; no se tocó ningún fichero de
  `docs/`. Gates: lint sin Critical/High; Apex 393/393 en el org, cobertura ≥ 90 % por clase.

### 2026-12-18 — Fase 2 (ampliación): las list views `All` no fijan orden de filas

Decision: se quita de la spec el requisito «orden de las filas por nombre (en `Copy__c`,
por número), ascendente». Las filas salen en el orden por defecto de la plataforma y la
verificación del dueño no lo comprueba.
Why: el tipo de metadata `ListView` no tiene campo de orden; el orden solo se fija pulsando
la cabecera de una columna en Lightning (por usuario), es decir, a mano. Decisión del dueño.
Alternatives rejected: que el dueño fije el orden a mano en el navegador y se registre como
excepción.
Files touched: `.claude/journal/010-feat-sample-data/010-spec.md`, `010-plan.md`,
`tasks/03-all-list-views.md`, `tasks/04-documentation.md`.

### 2026-12-18 — Tarea 03: list views `All` en los 12 objetos con pestaña

Decision: se crean a mano las 12 list views `All` («Todos los registros», `filterScope`
`Everything`, sin filtros ni `sharedTo`) con las columnas de la tabla de la tarea. Se
desplegaron a `biblioteca` sin errores y el dueño verificó en el navegador (recarga fuerte)
que las 12 aparecen en el selector y muestran todos los registros de ejemplo.
Why: ningún generador `sf` crea list views; se escriben en su ruta estándar y se validan con
el despliegue (regla del dueño). Antes del despliegue, el org no tenía ninguna list view de
objetos `__c`, así que no se sobrescribió nada.
Alternatives rejected: ninguna; no hubo desviaciones de la tarea.
Files touched: `force-app/main/default/objects/<Objeto>/listViews/All.listView-meta.xml`
(12 ficheros nuevos), `010-plan.md`, `.claude/status.md`.
Checks: lint sin Critical/High; Apex 393/393 en el org, cobertura ≥ 90 % por clase; retrieve
de las 12 vistas idéntico a la tabla. `prettier:verify` solo avisa de los 5 ficheros
anteriores a la rama.

### 2026-12-18 — Fase 2 (ampliación 2): ruta de ubicación «Ubicación»

Decision: se amplía la rama con el campo fórmula `Location_Path__c` («Ubicación») en
`Room__c`, `Bookcase__c`, `Shelf__c` y `Copy__c`, compact layouts `Location_Path`
(«Ubicación») por defecto, search layouts de `Room__c`, `Bookcase__c` y `Shelf__c`, y la
columna «Ubicación» en lugar del padre en la lista de copias de Edición y en las cuatro list
views `All`. En las fichas se mantienen los lookups al padre (son los campos que se editan) y
«Ubicación» no se añade al cuerpo. Sin `On review`: deploy, retrieve y consultas. La tarea
de documentación pendiente (antigua 04) se sustituye por la 05, que cubre las dos
ampliaciones.
Why: decisiones del dueño, una a una, en el replanteo. La documentación de Salesforce sobre
qué search layout usa el lookup de Lightning no se pudo leer (help.salesforce.com sale vacío,
developer.salesforce.com da 403 por el proxy): se pone «Ubicación» en «Search Results» y en
«Lookup Dialogs» y queda anotado como no comprobado.
Alternatives rejected: sustituir también el lookup en las fichas (la fórmula no se puede
editar); verificación del dueño en el navegador (el dueño no quiere pruebas manuales).
Files touched: `010-spec.md`, `010-plan.md`, `tasks/04-location-path.md`,
`tasks/05-documentation.md`, `tasks/04-documentation.md` (borrado), `.claude/status.md`.

### 2026-12-18 — Tarea 04 (location-path): ejecutada

Decision: se entrega la tarea tal como estaba escrita: 4 campos fórmula `Location_Path__c`
(«Ubicación») con permiso de solo lectura en `LibraryManager`, 4 compact layouts
`Location_Path` asignados por defecto, `searchLayouts` en `Room__c`, `Bookcase__c` y
`Shelf__c` (no en `Copy__c`), la lista de copias del layout de Edición con `NAME` y
`Location_Path__c`, y las 4 list views `All` con «Ubicación» en lugar del padre directo.
Why: decisiones del dueño en el replanteo. Único ajuste: `prettier --write` sobre los 7
ficheros nuevos o editados que Prettier marcaba (3 `.object-meta.xml` y 4 campos): solo
cambia el estilo (el `>` del `searchLayouts` queda con 4 espacios y se parte la línea de la
`description`), no el contenido. Si una tarea futura escribe a mano XML con líneas largas
o `searchLayouts`, debe dejarlo ya con ese formato.
Alternatives rejected: ninguna; no hubo desviaciones de contenido.
Files touched: 4 `fields/Location_Path__c.field-meta.xml`, 4
`compactLayouts/Location_Path.compactLayout-meta.xml`, 4 `.object-meta.xml`, 4
`listViews/All.listView-meta.xml`, `Edition__c-Edition Layout.layout-meta.xml`,
`LibraryManager.permissionset-meta.xml`, `010-plan.md`, `.claude/status.md`.
Checks: lint sin Critical/High; dry-run `Succeeded` con 393/393 tests y cobertura ≥ 90 % por
clase; deploy `Succeeded` (207/207); retrieve igual a la tarea; las 4 consultas devuelven
los caminos esperados (3 copias, 2 baldas, 1 estantería, 1 habitación). Sin comprobar a
ojo (aceptado por el dueño): cabecera, desplegable de lookups, columnas y search layouts
frente a la documentación. `docs/command-sheet.md` tenía cambios ajenos a la tarea y se
dejó fuera del commit.

### 2026-12-18 — Tarea 05 (documentation): ejecutada

Decision: se documenta «Ubicación» (`Location_Path__c`) en `docs/behaviour/` tal como decía la
tarea: `Room__c` y `Bookcase__c` y `Shelf__c` con su sección «Ruta de ubicación» más un
resumen de lo que forman hacia abajo (`Copy__c` solo la sección propia, `House__c` solo el
resumen). Las list views `All`, compact layouts, search layouts y columnas de layout no
llevan entrada: son solo interfaz.
Why: las fórmulas entre objetos se documentan como «Universo efectivo»; las 4 fórmulas se
comprobaron contra el XML antes de escribir y coinciden.
Alternatives rejected: ninguna; no hubo desviaciones.
Files touched: `docs/behaviour/House__c.md`, `Room__c.md`, `Bookcase__c.md`, `Shelf__c.md`,
`Copy__c.md`, `010-plan.md`, `.claude/status.md`, `docs/command-sheet.md` (cambio del dueño,
incluido en el commit con su aprobación).
Checks: `git diff develop --stat -- force-app` con los 26 ficheros esperados; Prettier sin
avisos en los 5 ficheros (avisos ajenos: `command-sheet.md` y otros); lint sin
Critical/High; dry-run con 393/393 tests y cobertura ≥ 90 % por clase; nada que desplegar.
