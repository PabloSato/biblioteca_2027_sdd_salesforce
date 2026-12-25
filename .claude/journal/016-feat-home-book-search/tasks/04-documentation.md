# Task 04 — documentation

Branch: feat/home-book-search
Depends on: 03
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Dejar `docs/behaviour/` al día con lo que la rama cambia al guardar o borrar registros.
En esta rama no hay nada que documentar: la tarea lo comprueba y cierra en Gate B sin tocar
ficheros.

## Context (spec slice)

Copiado del spec (`016-spec.md`). El ejecutor no necesita abrir el spec.

- Todo el acceso del buscador es de solo lectura: no dispara ningún trigger ni regla de
  guardado documentados en `docs/behaviour/`.
- Fuera del alcance: cualquier cambio en los objetos, campos o en cómo se calculan los
  normalizados; convertir `http://` en `https://` en las URLs de portada.
- `docs/behaviour/<ObjectApiName>.md` documenta lo que pasa al guardar o borrar un registro
  y no se ve en el propio registro: automatizaciones, validaciones, restricciones de
  borrado, unicidad, fórmulas entre objetos.

Lo que añade la rama (tareas 01–03): una App Page `Library_Home` con su pestaña, cambios
en la app `Library`, el `CspTrustedSite` `Google_Books`, el LWC `bookSearch`, la clase de
solo lectura `BookSearchController`, el método `TextNormalizer.stripSigns` (no lo usa
ningún guardado) y permisos en `LibraryManager` (`LibraryReader` no cambia: su licencia no admite acceso a
clases). Ninguno cambia qué pasa
al guardar o borrar un registro.

## Work order

1. Comprobar en el diff de la rama (`git diff develop...HEAD -- force-app`) que no hay
   triggers, handlers llamados desde triggers, validaciones, campos ni fórmulas nuevos o
   cambiados; que `TextNormalizer` solo gana `stripSigns`, sin cambios en `normalize`,
   `normalizeSearch` ni `titleCase`; y que `BookSearchController` no hace DML.
2. Si todo se cumple: no se toca ningún fichero de `docs/behaviour/` y la tarea cierra en
   Gate B.
3. Si algo no se cumple (por ejemplo, un cambio en un trigger o en cómo se normaliza), parar
   y avisar al dueño con lo encontrado antes de escribir nada.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de la rama en `force-app` no cambia nada de lo que pasa al guardar o borrar
      (paso 1).
- [ ] `docs/behaviour/` sin cambios.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/`.
- Documentar el buscador o la página fuera de `docs/behaviour/` (no lo pide el spec).
