# Task 05 — documentation

Branch: feat/home-latest-additions
Depends on: 01, 03, 04
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Dejar `docs/behaviour/` al día con lo que la rama cambia al guardar o borrar: la regla de
que una edición nunca se queda sin libros (tarea 01). Lo demás de la rama no cambia nada al
guardar o borrar.

## Context (spec slice)

Copiado del spec (`018-spec.md`). El ejecutor no necesita abrir el spec.

- Borrar el último Libro-Edición de una edición, desde la interfaz o por API/cargas de
  datos, se impide con «Una edición siempre tiene al menos un libro: no se puede quitar el
  último.», como error del registro (no de un campo).
- Si en una misma operación se borran varios Libro-Edición de la misma edición y la
  dejarían sin libros, se rechazan todos los de esa edición en esa operación, cada uno con
  ese mensaje. Los de otras ediciones de la misma operación se borran con normalidad.
- Se sigue permitiendo el borrado de los Libro-Edición en cascada con su edición (al
  borrarla a mano o al borrarse sola al quedarse sin copias). Cambiar el libro de un
  Libro-Edición sigue permitido.
- Excepción aceptada: una edición creada con `Skip_Copy_Guard__c` se guarda antes que sus
  Libro-Edición, así que al guardarla no se exige que tenga libros; quien carga así es
  responsable de crear después sus Libro-Edición; si no lo hace, la edición queda sin libros
  hasta que se le añadan.
- `Book_Edition__c` — su documentación de comportamiento se actualiza.
- Lo demás de la rama (plantilla Aura, `Library_Home`, LWC `latestAdditions` y
  `addRecords`, `LatestAdditionsController` de solo lectura, `classAccesses` en
  `LibraryManager`) no cambia qué pasa al guardar o borrar un registro.
- `docs/behaviour/<ObjectApiName>.md` documenta lo que pasa al guardar o borrar un registro
  y no se ve en el propio registro. Una entrada que toca otro objeto se repite, resumida, en
  el fichero de ese objeto. Formato: `.claude/templates/behaviour-template.md`.

## Work order

1. Comprobar cada entrada de abajo contra el código y la metadata que cita
   (`BookEditionTrigger.trigger`, `BookEditionHandler.preventRemovingLastBook`, el mensaje
   exacto). Comprobar también en `git diff develop...HEAD -- force-app` que no hay otros
   triggers, handlers, validaciones, campos ni fórmulas nuevos o cambiados, y que
   `LatestAdditionsController` no hace DML. **Si algo no coincide, parar y avisar al
   propietario antes de escribir.**
2. `docs/behaviour/Book_Edition__c.md`: añadir esta sección justo después de «Un libro solo
   una vez en cada edición»:

   ```markdown
   ## Una edición siempre tiene al menos un libro

   - **Tipo:** restricción de borrado (trigger before delete)
   - **Se dispara:** al borrar un Libro-Edición, desde la interfaz o por API/cargas de datos.
   - **Hace:** si con el borrado su edición se quedaría sin ningún Libro-Edición, lo impide con «Una edición siempre tiene al menos un libro: no se puede quitar el último.», como error del registro (no de un campo). Si en una misma operación se borran varios Libro-Edición de la misma edición y entre todos la dejarían sin libros, se rechazan todos los de esa edición, cada uno con ese mensaje; los de otras ediciones de la misma operación se borran con normalidad. Borrar uno de una edición que conserva otros se permite. Cambiar el libro de un Libro-Edición sigue permitido. No afecta al borrado en cascada con su edición, a mano o cuando se borra sola al quedarse sin copias (ver [Se borra al borrar su edición (resumen)](#se-borra-al-borrar-su-edición-resumen)). Excepción aceptada: una edición creada con `Skip_Copy_Guard__c` («Saltar control de copia») se guarda antes que sus Libro-Edición, así que al crearla no se exige que tenga libros; quien carga así crea después sus Libro-Edición, y si no lo hace la edición queda sin libros hasta que se le añadan.
   - **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`)
   - **Desde:** 018-feat-home-latest-additions
   ```

3. `docs/behaviour/Edition__c.md`: añadir esta sección justo después de «Al borrar la
   edición se borran sus Libro-Edición»:

   ```markdown
   ## Siempre tiene al menos un libro (resumen)

   - **Tipo:** restricción de borrado (en `Book_Edition__c`)
   - **Se dispara:** al borrar un Libro-Edición de la edición.
   - **Hace:** no se puede borrar el último Libro-Edición de una edición, ni uno a uno ni en bloque. El borrado de la edición con sus Libro-Edición en cascada sigue funcionando. Una edición creada con `Skip_Copy_Guard__c` puede quedar sin libros hasta que se le añadan (excepción aceptada). Detalle en [Book_Edition__c — Una edición siempre tiene al menos un libro](Book_Edition__c.md#una-edición-siempre-tiene-al-menos-un-libro).
   - **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`)
   - **Desde:** 018-feat-home-latest-additions
   ```

4. Ningún otro fichero de `docs/behaviour/` cambia.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las dos entradas coinciden con el código y la metadata que citan (paso 1), y el diff de
      la rama en `force-app` no cambia nada más al guardar o borrar.
- [ ] `docs/behaviour/Book_Edition__c.md` y `docs/behaviour/Edition__c.md` con las secciones
      de arriba, en su sitio; ningún otro fichero de `docs/behaviour/` cambia.
- [ ] Los enlaces internos de las dos secciones apuntan a encabezados que existen.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio en `force-app/`.
- Documentar la home, la plantilla o los LWC fuera de `docs/behaviour/`.
