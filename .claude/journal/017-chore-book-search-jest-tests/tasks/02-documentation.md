# Task 02 — documentation

Branch: chore/book-search-jest-tests
Depends on: 01
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Dejar `docs/behaviour/` al día con lo que la rama cambia al guardar o borrar registros.
En esta rama no hay nada que documentar: la tarea lo comprueba y cierra en Gate B sin tocar
ficheros.

## Context (spec slice)

Copiado de `017-spec.md`. El ejecutor no necesita abrir la spec.

- Ningún objeto se crea, cambia ni borra: la feature solo añade tests del LWC. Ningún
  comportamiento documentado en `docs/behaviour/` se ve afectado (None documented).
- Si un test obliga a arreglar el componente, el cambio se limita a cumplir la spec.
- `docs/behaviour/<ObjectApiName>.md` documenta lo que pasa al guardar o borrar un registro
  y no se ve en el propio registro: automatizaciones, validaciones, restricciones de
  borrado, unicidad, fórmulas entre objetos.

## Work order

1. Comprobar en el diff de la rama (`git diff develop...HEAD -- force-app`) que solo
   cambian ficheros de `force-app/main/default/lwc/bookSearch/` (los tests y, si la tarea
   01 lo arregló, el componente) y nada de Apex, triggers, objetos, campos ni
   validaciones.
2. Si se cumple: no se toca ningún fichero de `docs/behaviour/` y la tarea cierra en
   Gate B.
3. Si no se cumple, parar y avisar al dueño con lo encontrado antes de escribir nada.
4. Es la última tarea: al cerrarla, hacer la limpieza de cierre de rama de
   `.claude/rules/journal.md`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de la rama en `force-app` solo toca `lwc/bookSearch/` (paso 1).
- [ ] `docs/behaviour/` sin cambios.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/`.
- Documentar el buscador fuera de `docs/behaviour/` (no lo pide la spec).
