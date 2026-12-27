# Task 03 — documentation

Branch: feat/google-books-isbn-lookup
Depends on: 02
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Dejar `docs/behaviour/` al día con lo que la rama cambia al guardar o borrar registros. En
esta rama no hay nada que documentar: la tarea lo comprueba y cierra en Gate B sin tocar
ficheros.

## Context (spec slice)

Copiado del spec (`020-spec.md`). El ejecutor no necesita abrir el spec.

- No se crea, cambia ni borra ningún objeto: no aplica ningún fichero de `docs/behaviour/`.
- No se guarda nada: el servicio no tiene pantalla ni crea o actualiza registros.
- `docs/behaviour/<ObjectApiName>.md` documenta lo que pasa al guardar o borrar un registro
  y no se ve en el propio registro: automatizaciones, validaciones, restricciones de
  borrado, unicidad, fórmulas entre objetos.

Lo que añade la rama (tareas 01–02): la External Credential `GoogleBooksApi`, la Named
Credential `GoogleBooks`, la clase `GoogleBooksService` (sin SOQL ni DML), su test y
permisos en `LibraryManager`. Ninguno cambia qué pasa al guardar o borrar un registro.

## Files to read

none

## Work order

1. Comprobar en el diff de la rama (`git diff develop...HEAD -- force-app`) que no hay
   triggers, handlers, validaciones, objetos, campos ni fórmulas nuevos o cambiados, y que
   `GoogleBooksService` no hace DML.
2. Si todo se cumple: no se toca ningún fichero de `docs/behaviour/` y la tarea cierra en
   Gate B.
3. Si algo no se cumple, parar y avisar al dueño con lo encontrado antes de escribir nada.
4. Es la última tarea: cierre de rama según `.claude/rules/journal.md` § Branch close
   cleanup.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de la rama en `force-app` no cambia nada de lo que pasa al guardar o borrar
      (paso 1).
- [ ] `docs/behaviour/` sin cambios.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/`.
- Documentar el servicio fuera de `docs/behaviour/` (no lo pide el spec).
