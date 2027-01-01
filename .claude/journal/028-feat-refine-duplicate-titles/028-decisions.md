# Journal 028 — feat/refine-duplicate-titles — Decisions

Branch: feat/refine-duplicate-titles

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2027-01-01 — Tarea 01: regla de título duplicado

- La clave de la combinación y los textos de los mensajes viven en `BookAuthorHandler`
  (`combinationKey`, `titleKey`, `displayTitle`, `duplicateTitleMessage`,
  `duplicateTitlesMessage`) y `BookHandler` los usa, para que no puedan divergir. No se crea
  una clase nueva.
- La clave se serializa con `JSON.serialize`, para que un `|` dentro de un título no confunda
  dos combinaciones.
- No hay campo de subtítulo normalizado: las consultas siguen filtrando por
  `Normalized_Name__c` y el subtítulo y la casilla se comparan en Apex.
- Con varios choques, el primero en orden alfabético se elige por el texto que se muestra
  («Título» o «Título: Subtítulo»).
