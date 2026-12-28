# Task 02 — Etiqueta «Espacio» (ticket 41)

Branch: feat/new-book-tickets
Depends on: none
Next: 03

## Objective

«Espacio» es una etiqueta más de los libros.

## Context

- `Book__c.Tags__c` toma sus valores del global value set `Tag`, y «Nuevo libro» los lee de
  ahí en el orden de la metadata: no hay que tocar nada más para que se pueda elegir.
- Sin tests: que un valor de picklist exista y se pueda guardar es comportamiento de la
  plataforma («not tested — platform»).

## Files to read

- `force-app/main/default/globalValueSets/Tag.globalValueSet-meta.xml` — lo cambia.

## Work order

- Valor nuevo en `Tag`: nombre API `Space`, etiqueta «Espacio», no predeterminado, entre
  «Escalada» (`Climbing`) y «Fábulas» (`Fables`).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de `force-app/` solo añade ese valor, en esa posición.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Los demás valores de `Tag` y su orden.
