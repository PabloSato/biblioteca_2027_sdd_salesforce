# Task 06 — Documentación

Branch: feat/new-book-tickets
Depends on: 05
Next: none

## Objective

Cerrar la documentación de la rama: no hay nada que documentar.

## Context

- `docs/behaviour/` recoge lo que pasa al guardar o borrar un registro y no se ve en él. Esta
  rama solo cambia pantallas y añade un valor de picklist: no añade ni cambia ninguna
  automatización, validación, restricción de borrado, unicidad ni fórmula.
- «Alta de libros» (`Book__c.md`) y «Alta de ediciones» (`Edition__c.md`) siguen siendo
  ciertas: las pantallas guardan por el mismo camino.

## Files to read

none

## Work order

- Ningún archivo. Se cierra en el Gate B sin tocar nada. Si un arreglo de la tarea 05 cambia
  lo que pasa al guardar o borrar, la tarea 05 corrige antes este archivo.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El propietario confirma en el Gate B que no hay nada que documentar.

## Out of scope for this task

- `force-app/` y `docs/`.
