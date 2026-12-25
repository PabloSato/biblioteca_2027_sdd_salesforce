# Journal 016 — feat/home-book-search — Decisions

Branch: feat/home-book-search

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-25 — Plan aprobado: cuatro tareas y tres decisiones de diseño

Decision: el plan se divide en 01 home-page (página, pestaña, app, permisos, LWC con controles y `getFilterOptions`), 02 text-search (búsqueda por texto, portada, orden, tope de 50, galería y `CspTrustedSite`), 03 filters (Etiqueta e Idioma) y 04 documentation (nada que documentar: todo es de solo lectura). El dueño aprueba además: (1) primer intento de plantilla `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar`, nombre deducido y sin confirmar, que se comprueba en el dry-run del red de la tarea 01; si no existe, se para y se pregunta; el lado de la columna estrecha solo se ve en la revisión final; (2) `TextNormalizer` gana `stripSigns(word)` público, sin cambiar lo que ya hace; (3) el LWC calcula en el cliente si hay criterio activo con `countSearchWords`, espejo de la regla de Apex, sin test (Jest fuera del alcance). Detalles fijados en el plan: antes de la primera respuesta solo se ven el spinner y «Borrar búsqueda»; contador sin separador de miles; centinela `__all__` para «Todas» / «Todos»; portada por defecto `/resource/Default_Cover`, como la fórmula `Cover__c`.
Why: cortes verticales que pasan los gates por separado; el nombre de la plantilla no se puede confirmar sin un viaje a la org y el spec pide no añadir viajes.
Alternatives rejected: copiar la lista de signos en `BookSearchController`; que el servidor decida si hay criterio activo (la zona aparecería y desaparecería con «a»); probar primero `…LeftSidebar` o `…EqualWidth`, que no tienen la columna estrecha a la derecha.
Files touched: `016-plan.md`, `tasks/01-home-page.md`, `tasks/02-text-search.md`, `tasks/03-filters.md`, `tasks/04-documentation.md`, `.claude/status.md`.
