# Journal 016 — feat/home-book-search — Decisions

Branch: feat/home-book-search

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-25 — Plan aprobado: cuatro tareas y tres decisiones de diseño

Decision: el plan se divide en 01 home-page (página, pestaña, app, permisos, LWC con controles y `getFilterOptions`), 02 text-search (búsqueda por texto, portada, orden, tope de 50, galería y `CspTrustedSite`), 03 filters (Etiqueta e Idioma) y 04 documentation (nada que documentar: todo es de solo lectura). El dueño aprueba además: (1) primer intento de plantilla `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar`, nombre deducido y sin confirmar, que se comprueba en el dry-run del red de la tarea 01; si no existe, se para y se pregunta; el lado de la columna estrecha solo se ve en la revisión final; (2) `TextNormalizer` gana `stripSigns(word)` público, sin cambiar lo que ya hace; (3) el LWC calcula en el cliente si hay criterio activo con `countSearchWords`, espejo de la regla de Apex, sin test (Jest fuera del alcance). Detalles fijados en el plan: antes de la primera respuesta solo se ven el spinner y «Borrar búsqueda»; contador sin separador de miles; centinela `__all__` para «Todas» / «Todos»; portada por defecto `/resource/Default_Cover`, como la fórmula `Cover__c`.
Why: cortes verticales que pasan los gates por separado; el nombre de la plantilla no se puede confirmar sin un viaje a la org y el spec pide no añadir viajes.
Alternatives rejected: copiar la lista de signos en `BookSearchController`; que el servidor decida si hay criterio activo (la zona aparecería y desaparecería con «a»); probar primero `…LeftSidebar` o `…EqualWidth`, que no tienen la columna estrecha a la derecha.
Files touched: `016-plan.md`, `tasks/01-home-page.md`, `tasks/02-text-search.md`, `tasks/03-filters.md`, `tasks/04-documentation.md`, `.claude/status.md`.

### 2026-12-25 — Plantilla de `Library_Home`: `LeftSidebar`

Decision: el dry-run de la tarea 01 rechazó `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar` (`Template ... doesn't exist.`; Deploy ID `0Affj00000etounCAA`). Las otras cuatro fallos (pestaña, app y los dos permission sets) eran consecuencia de la página inexistente. El dueño elige `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar`: la columna estrecha queda a la izquierda, no a la derecha como pedía el spec. Como `region2` y `region3` van vacías, el efecto visible es nulo por ahora.
Why: no existe una plantilla de cabecera con la columna estrecha a la derecha; `LeftSidebar` es la más cercana y su nombre es el conocido.
Alternatives rejected: `flexipage:appHomeTemplateHeaderTwoColumnsEqualWidth` (dos columnas iguales).
Files touched: `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`.

### 2026-12-25 — `LibraryReader` no recibe acceso a la clase ni a la pestaña

Decision: con la plantilla corregida, el dry-run (Deploy ID `0Affj00000etpMDCAY`) solo rechazó `PermissionSet LibraryReader`: `The permission set license doesn't allow Apex Class Access`. Su licencia `SalesforceAPIIntegrationPsl` no admite `classAccesses`. El dueño elige no darle a `LibraryReader` ni `classAccesses` ni `tabSettings` de `Library_Home`: se revierte `LibraryReader.permissionset-meta.xml` a su estado original. Solo `LibraryManager` recibe la clase y la pestaña. Es una desviación del spec, que decía que ambos permission sets tenían acceso.
Why: sin acceso a la clase, `LibraryReader` solo vería el aviso de error en una página que no puede usar; el buscador es de uso, no de diagnóstico.
Alternatives rejected: dejar solo la pestaña visible en `LibraryReader` (vería el aviso de error); cambiar la licencia de `LibraryReader` (afecta a todo el permission set y se sale de la tarea).
Files touched: `force-app/main/default/permissionsets/LibraryReader.permissionset-meta.xml`, `tasks/01-home-page.md`, `tasks/04-documentation.md`.

### 2026-12-25 — Lint: Code Analyzer necesita la versión de Jest en `eslint.config.js`

Decision: el primer `run-lint.sh` de la tarea 01 falló con `eslint:UnexpectedEngineError` (`Unable to detect Jest version`) al analizar `lwc/bookSearch/bookSearch.js`, el primer JS de LWC del proyecto. Causa, reproducida por el dueño: Code Analyzer sustituye el `eslint-plugin-jest` del proyecto (28.14.0) por el suyo, más nuevo y fuera del proyecto, que no encuentra `jest` (29.7.0). El dueño añade a `eslint.config.js` un bloque `settings.jest.version` leído de `jest/package.json`, y lo documenta en `docs/quality-gates.md`. Lo hace él, no el agente (`Edit(/eslint.config.js)` está en `deny`). Con ello el lint pasa en verde. El deploy de la tarea 01 también: `Status: Succeeded`, Deploy ID `0Affj00000ets2LCAQ`, 1 test de 1.
Why: sin la versión, ningún LWC con JS puede pasar el gate.
Alternatives rejected: desactivar la regla `jest/no-deprecated-functions` (no se toca ninguna regla del gate).
Files touched: `eslint.config.js` y `docs/quality-gates.md` (por el dueño).
