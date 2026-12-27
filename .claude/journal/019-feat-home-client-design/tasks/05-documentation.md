# Task 05 — documentation

Branch: feat/home-client-design
Depends on: 01, 02, 03, 04
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Confirmar que la rama no cambia nada de lo que pasa al guardar o borrar un registro, así que
`docs/behaviour/` no cambia.

## Context (spec slice)

Copiado del spec (`019-spec.md`). El ejecutor no necesita abrir el spec.

- La feature es solo de aspecto: no crea, cambia ni borra objetos, campos ni Apex, así que
  no aplica ningún `docs/behaviour/<Object>.md`.
- `docs/behaviour/<ObjectApiName>.md` documenta lo que pasa al guardar o borrar un registro
  y no se ve en el propio registro.

## Files to read

none

## Work order

1. Comprobar en `git diff develop...HEAD --stat -- force-app` que solo cambian la plantilla
   `appHomeHeaderTwoColumnsRightSidebar`, los LWC `bookSearch`, `latestAdditions` y
   `addRecords` (con sus tests) y el nuevo `libraryTheme`, y que no hay ningún `.cls`,
   `.trigger`, objeto, campo, validación ni flow. **Si aparece otra cosa, parar y avisar al propietario.**
2. No hay nada que documentar: ningún fichero de `docs/behaviour/` cambia. Se cierra en
   Gate B sin tocar ficheros.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de la rama en `force-app` solo contiene lo del paso 1.
- [ ] Ningún fichero de `docs/behaviour/` cambia.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/` o en `docs/`.
