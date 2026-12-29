# Task 03 — Script de portadas para las ediciones ya guardadas

Branch: feat/open-library-covers
Depends on: 01
Next: 04

## Objective

Un script que busca en Open Library la portada de las ediciones guardadas sin ella, y su
primera ejecución en la org.

## Context

- Toma las ediciones con `Cover_URL__c` vacío e `ISBN__c` relleno, pregunta a Open Library por
  cada ISBN y guarda la portada en `Cover_URL__c`. No llama a Google Books.
- No toca las ediciones con portada, salta las que no tienen ISBN y deja como estaba la que
  Open Library no tenga.
- Si una edición falla, al buscar o al guardar, las demás siguen y se guardan.
- No informa de nada al terminar. Nada lo lanza solo: se ejecuta a mano, cuando el propietario
  lo pide.
- Al guardar se ejecuta lo de siempre en una edición (nombre en formato título, nombre
  normalizado, validaciones).
- El 2026-12-29 había en la org 48 ediciones sin portada, 45 con ISBN.
- Decisión del plan: Salesforce permite 100 llamadas y 120 segundos de espera por ejecución, y
  45 peticiones de 5 segundos no caben en el peor caso. Antes de llegar al límite, el script
  deja de preguntar y guarda lo encontrado. Se puede relanzar: vuelve a tomar solo las que
  siguen sin portada.
- Sin tests de Apex: es un script fuera de `force-app/`. La búsqueda en Open Library ya está
  probada en `OpenLibraryServiceTest`.

## Files to read

- `scripts/apex/book-owned-initial-calculation.apex` — modelo de script.
- `force-app/main/default/classes/OpenLibraryService.cls` — la llama (creada en la tarea 01).

## Work order

- Script nuevo `scripts/apex/edition-open-library-covers.apex`.
- Ejecución en `biblioteca`, solo con el sí expreso del propietario, pedido aparte del Gate A
  porque escribe en los datos:
  `sf apex run --file scripts/apex/edition-open-library-covers.apex --target-org biblioteca`
- D1 y D2 los comprueba el agente con consultas de solo lectura antes y después.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] D1 — El número de ediciones con ISBN y sin portada baja en tantas como portadas nuevas
      de `covers.openlibrary.org` aparecen.
- [ ] D2 — Las ediciones que ya tenían portada conservan la misma URL, y las que no tienen
      ISBN siguen sin portada.
- [ ] D3 — En el Gate B se dice cuántas siguen sin portada y si la ejecución pudo quedarse
      corta por el límite; el propietario decide si se relanza.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `force-app/`.
- Programar el script o lanzarlo desde otro sitio.
