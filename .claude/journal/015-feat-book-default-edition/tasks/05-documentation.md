# Task 05 — documentation

Branch: feat/book-default-edition
Depends on: 01, 02, 03, 04
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Las fichas de `docs/behaviour/` describen cómo el sistema mantiene «Por defecto»
(`Book_Edition__c.Is_Default__c`), con su limitación conocida de la papelera.

## Context (spec slice)

Copiado del spec (`015-spec.md`) y de lo entregado en las tareas 01–04. El ejecutor no
necesita abrir el spec.

- Cada libro con ediciones tiene siempre exactamente un vínculo Libro-Edición marcado «Por
  defecto»: el que lo representa cuando una pantalla necesita enseñar una sola portada. Un
  libro sin ediciones no tiene ninguno. La marca va en el vínculo, no en la edición: una
  antología puede ser la marcada de un libro y no de otro.
- Reglas: el primer vínculo de un libro queda marcado solo (varios a la vez: el más antiguo);
  añadir vínculos sin marcar no cambia la marca; marcar otro a mano (o crearlo marcado)
  desmarca el anterior; desmarcar el marcado pasa la marca al más antiguo de los demás (si es
  el único, se vuelve a marcar); borrar el marcado la pasa al más antiguo de los que quedan,
  también cuando se borra en cascada con su edición (a mano, sin copias, o sola al perder su
  última copia).
- Dos o más marcados a mano del mismo libro en una operación: gana el más antiguo de ellos.
- Cambio de libro: el destino conserva su marcado y el que llega queda desmarcado, salvo que
  en el mismo guardado `Is_Default__c` pase de false a true; si el destino no tenía
  vínculos, el que llega queda marcado; el origen pasa la marca al más antiguo que le queda.
- «El más antiguo»: `CreatedDate` del propio vínculo; a igual fecha, el Id menor.
- Al crear, editar (aunque solo cambie otro campo) o borrar un vínculo, su libro (y el de
  origen si cambia de libro) queda cumpliendo la regla aunque antes no la cumpliera.
- Si el mantenimiento falla, falla la operación entera con el mensaje de la plataforma.
- Limitación conocida: restaurar desde la papelera vínculos o ediciones no corrige la marca;
  un libro puede quedar con dos marcados o con ninguno; se corrige al crear, editar o borrar
  cualquier vínculo de ese libro, o relanzando el script de datos existentes.
- `LibraryManager` lee y edita el campo; `LibraryReader` lo lee. El campo no está en ningún
  layout, lista relacionada, página Lightning ni list view: el dueño lo edita con «Show all
  data» de Salesforce Inspector.
- Los datos que ya existían se marcaron una vez con
  `scripts/apex/book-default-edition-initial-marking.apex`, que se puede relanzar sin efectos
  secundarios.

## Work order

Sin cambios en `force-app/`, sin tests. Antes de escribir, comprobar cada entrada contra el
código y la metadata que cita (`BookEditionTrigger`, `BookEditionHandler`,
`BookDefaultEdition`, `EditionTrigger`, `EditionHandler`, `Is_Default__c`, `LibraryManager`,
el script). Si algo no coincide, parar y avisar al owner.

### `docs/behaviour/Book_Edition__c.md`

1. Nueva sección, justo después de «Recalcula «Lo tengo» de su libro (resumen)»:

```markdown
## Edición por defecto de su libro

- **Tipo:** trigger (after insert, after update, after delete; también after delete en `Edition__c`)
- **Se dispara:** al crear, editar (aunque solo cambie otro campo) o borrar un Libro-Edición, desde la interfaz o por API/cargas de datos, y al borrarse su edición (a mano o sola al quedarse sin copias).
- **Hace:** `Is_Default__c` («Por defecto») marca el vínculo cuya edición representa al libro cuando hay que enseñar una sola portada. Todo libro con ediciones tiene exactamente un vínculo marcado, y un libro sin ediciones ninguno; la marca va en el vínculo, así que una antología puede ser la marcada de un libro y no de otro. El primer vínculo de un libro queda marcado solo; si se crean a la vez varios de un libro que no tenía ninguno, queda marcado el más antiguo. Añadir vínculos sin marcar (como hace el alta con `BookService`) no cambia la marca. Marcar otro a mano, o crearlo ya marcado, desmarca solo el anterior. Desmarcar el marcado pasa la marca al más antiguo de los demás; si es el único, se vuelve a marcar. Borrar el marcado, también en cascada con su edición, pasa la marca al más antiguo de los que quedan. Si en una misma operación se marcan a mano varios del mismo libro, gana el más antiguo de ellos y los demás quedan desmarcados, sin error. Al cambiar el libro de un vínculo: el libro de destino conserva su marcado y el que llega queda desmarcado, salvo que en el mismo guardado se marque a mano; si el destino no tenía vínculos, el que llega queda marcado; el libro de origen pasa la marca al más antiguo que le queda. «El más antiguo» es el vínculo con la fecha de creación (`CreatedDate`) más antigua del propio vínculo, no de su edición; a igual fecha, el de Id menor. Cada vez, el libro afectado (y el de origen si cambia de libro) queda cumpliendo la regla aunque antes no la cumpliera. Solo se guardan los vínculos cuyo valor cambia. Si el mantenimiento falla, la operación entera falla con el mensaje de la plataforma. Lo editan los usuarios con `LibraryManager`; no está en ningún layout, lista relacionada, página Lightning ni list view. Limitación conocida: restaurar desde la papelera vínculos o ediciones no corrige la marca, y un libro puede quedar con dos marcados o con ninguno; se corrige al crear, editar o borrar cualquier vínculo de ese libro, o relanzando `scripts/apex/book-default-edition-initial-marking.apex`, con el que se marcaron una vez los datos que ya existían y que se puede relanzar sin efectos secundarios.
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookDefaultEdition`); `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`); `force-app/main/default/objects/Book_Edition__c/fields/Is_Default__c.field-meta.xml`
- **Desde:** 015-feat-book-default-edition
```

2. En «Se borra al borrar su edición (resumen)», al final de **Hace:** añadir « Cada libro que pierde así su vínculo marcado pasa la marca al más antiguo de los que le quedan (ver [Edición por defecto de su libro](#edición-por-defecto-de-su-libro)).»; y en **Desde:** añadir «; cambia en 015-feat-book-default-edition».

3. En «Limitación conocida: restaurar un Libro-Edición desde la papelera», al final de **Hace:** añadir « Restaurar tampoco corrige «Por defecto» (ver [Edición por defecto de su libro](#edición-por-defecto-de-su-libro)).»; y en **Desde:** añadir «; cambia en 015-feat-book-default-edition».

### `docs/behaviour/Book__c.md`

Nueva sección, justo después de «Lo tengo» se calcula solo»:

```markdown
## Siempre tiene una edición por defecto (resumen)

- **Tipo:** trigger (en `Book_Edition__c` y en `Edition__c`)
- **Se dispara:** al crear, editar o borrar un Libro-Edición del libro, y al borrarse una de sus ediciones.
- **Hace:** si el libro tiene ediciones, exactamente uno de sus Libro-Edición está marcado «Por defecto» (`Is_Default__c`): la edición que lo representa cuando hay que enseñar una sola portada. Sin ediciones, ninguno. Detalle en [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookDefaultEdition`); `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`)
- **Desde:** 015-feat-book-default-edition
```

### `docs/behaviour/Edition__c.md`

1. Nueva sección, justo después de «Al borrar la edición se borran sus Libro-Edición»:

```markdown
## Al borrarla, sus libros conservan una edición por defecto (resumen)

- **Tipo:** trigger (before delete, after delete)
- **Se dispara:** al borrar una edición, a mano (si no tiene copias) o sola al quedarse sin copias.
- **Hace:** sus Libro-Edición se borran en cascada sin lanzar su trigger; antes de borrarlos, el sistema anota sus libros y, después, cada libro cuyo vínculo marcado «Por defecto» era el de esta edición pasa la marca al más antiguo de los que le quedan. Un libro que se queda sin vínculos no tiene marca. Si falla, el borrado de la edición (y la operación de la copia que lo provocó) falla con el mensaje de la plataforma. Detalle en [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`, `BookDefaultEdition`)
- **Desde:** 015-feat-book-default-edition
```

2. En «Se borra sola al quedarse sin copias (resumen)», al final de **Hace:** añadir « Sus libros conservan una edición por defecto (ver [Al borrarla, sus libros conservan una edición por defecto (resumen)](#al-borrarla-sus-libros-conservan-una-edición-por-defecto-resumen)).»; y en **Desde:** añadir «; cambia en 015-feat-book-default-edition».

3. En «Limitación conocida: restaurar una edición desde la papelera», al final de **Hace:** añadir « Restaurar tampoco corrige «Por defecto» de sus libros (ver [Book_Edition__c — Edición por defecto de su libro](Book_Edition__c.md#edición-por-defecto-de-su-libro)).»; y en **Desde:** añadir «; cambia en 015-feat-book-default-edition».

### `docs/behaviour/Copy__c.md`

En «Al borrar o mover la última copia se borra su edición», después de la frase «los libros no se borran, y su «Lo tengo» se recalcula (ver [...]).» añadir « Cada libro cuyo vínculo marcado «Por defecto» era el de esa edición pasa la marca al más antiguo de los que le quedan (ver [Edition__c — Al borrarla, sus libros conservan una edición por defecto (resumen)](Edition__c.md#al-borrarla-sus-libros-conservan-una-edición-por-defecto-resumen)).»; y en **Desde:** añadir «; cambia en 015-feat-book-default-edition».

### Comprobaciones

- Cada enlace interno nuevo apunta a un encabezado que existe (anclas en minúsculas, con
  tildes, sin ««», «»», comas ni paréntesis, espacios como `-`).
- Ninguna otra ficha cambia.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las entradas de arriba están en las cuatro fichas, en su sitio, y coinciden con el
      código y la metadata que citan.
- [ ] Todos los enlaces internos nuevos resuelven.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio bajo `force-app/` o en `scripts/`.
- Otras fichas de `docs/behaviour/` y otros documentos.
