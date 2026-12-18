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
