# Task 09 — Documentación

Branch: feat/new-edition-screen
Depends on: 08
Next: none

## Objective

Reflejar en `docs/behaviour/Edition__c.md` que el alta de ediciones también se dispara
desde la pantalla «Nueva edición».

## Context

- La pantalla no añade comportamiento al guardar o borrar registros: solo cambia el «Se
  dispara», el «Código» y el «Desde» de la entrada «Alta de ediciones
  (`BookService.createEdition`)». «Hace» no cambia.
- `Book__c.md` no cambia: su entrada «Alta de libros» no la usa esta pantalla.
- El ejecutor comprueba cada frase contra el código que cita y se para si no coincide.

## Files to read

- `docs/behaviour/Edition__c.md` — lo cambia.
- `.claude/templates/behaviour-template.md` — formato de las entradas.
- `force-app/main/default/classes/NewEditionController.cls` — comprobar que `saveEdition` llama a `BookService.createEdition`.
- `force-app/main/default/lwc/newEdition/newEdition.js` — comprobar que «Guardar» llama a `saveEdition`.

## Work order

En `docs/behaviour/Edition__c.md`, entrada «Alta de ediciones (`BookService.createEdition`)»:

- **Se dispara:** se añade, detrás de «Corregir la edición», «al pulsar «Guardar» en la
  pantalla «Nueva edición» (botón «Nueva edición» de la home), con los libros elegidos (a
  través de `NewEditionController.saveEdition` → `BookService.createEdition`),».
- **Código:** se añade `force-app/main/default/classes/NewEditionController.cls`.
- **Desde:** se añade «; cambia en 022-feat-new-edition-screen».

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] La entrada tiene los tres cambios y sigue `.claude/templates/behaviour-template.md`.
- [ ] Cada frase nueva coincide con `NewEditionController.cls` y `newEdition.js`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `force-app/`: no se toca (no hay deploy).
- Otros ficheros de `docs/behaviour/`.
