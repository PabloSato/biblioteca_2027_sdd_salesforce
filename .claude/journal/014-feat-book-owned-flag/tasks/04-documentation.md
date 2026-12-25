# Task 04 — documentation

Branch: feat/book-owned-flag
Depends on: 01, 02, 03
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`docs/behaviour/` describe cómo se calcula solo «Lo tengo» (`Book__c.Is_Owned__c`) en las
cuatro fichas afectadas: `Book__c`, `Copy__c`, `Book_Edition__c` y `Edition__c`.

## Context (spec slice)

Copiado del spec (`014-spec.md`). El ejecutor no necesita abrir el spec.

- `Book__c.Is_Owned__c` («Lo tengo») vale true si existe al menos una copia de alguna
  edición vinculada al libro por un Libro-Edición; false en caso contrario. Solo lo escribe
  el sistema; en `LibraryManager` y `LibraryReader` es de lectura sin edición.
- Se recalcula, en la misma transacción, en los libros afectados al crear una copia (los
  libros de su edición), cambiarla de edición (los de la antigua y los de la nueva) o
  borrarla (los de su edición), y al crear o borrar un Libro-Edición (su libro) o cambiarle
  el libro (el antiguo y el nuevo).
- Cuando la edición de origen se queda sin copias y se borra sola, con sus Libro-Edición en
  cascada, sus libros también se recalculan.
- Perder una copia no implica pasar a false si el libro conserva copias por la misma u otra
  edición. En una antología se recalculan todos sus libros. Solo se guardan los libros cuyo
  valor cambia.
- Al terminar un alta con `BookService` (edición, vínculos y copia), el campo queda en true
  en todos los libros vinculados.
- Si el recálculo falla, falla la operación entera con el mensaje de la plataforma.
- Restaurar desde la papelera no recalcula el campo.
- Cálculo inicial: `scripts/apex/book-owned-initial-calculation.apex`, que reutiliza la
  misma clase y se puede relanzar sin efectos secundarios.

## Work order

Formato de `.claude/templates/behaviour-template.md`, en castellano; API names y rutas tal
cual. **Antes de escribir, comprobar cada entrada contra el código y la metadata que cita**
(`CopyTrigger`, `CopyHandler`, `BookEditionTrigger`, `BookEditionHandler`, `BookOwnership`,
`Is_Owned__c.field-meta.xml`, `LibraryManager`, `LibraryReader`, el script). Si algo no
coincide, parar y avisar al owner. Las anclas de los enlaces se comprueban contra el título
real de cada sección (minúsculas, con tildes, espacios como `-`, sin «», `:` ni paréntesis).

### `docs/behaviour/Book__c.md`

1. Sección nueva, justo después de «Universo efectivo»:

```markdown
## «Lo tengo» se calcula solo

- **Tipo:** trigger (after insert, after update, after delete, en `Copy__c` y en `Book_Edition__c`)
- **Se dispara:** al crear o borrar una copia de alguna edición del libro, o al pasarla a otra edición, y al crear o borrar un Libro-Edición del libro o cambiarle el libro, desde la interfaz o por API/cargas de datos.
- **Hace:** `Is_Owned__c` («Lo tengo») vale true si hay al menos una copia de alguna edición vinculada al libro por un Libro-Edición, y false si no. Nadie lo rellena a mano: es de solo lectura en `LibraryManager` y `LibraryReader`, y el sistema lo guarda aunque el usuario no pueda editarlo. Se recalcula en la misma operación en todos los libros afectados: los de la edición de la copia (los de la edición antigua y los de la nueva si la copia cambia de edición; todos, si es una antología) o el libro del Libro-Edición (el antiguo y el nuevo si cambia el libro). Perder una copia no lo pasa a false si al libro le quedan copias por esa u otra edición. Cuando una edición se borra sola al quedarse sin copias, sus libros también se recalculan. Solo se guardan los libros cuyo valor cambia. Si el recálculo falla, la operación entera falla con el mensaje de la plataforma. Restaurar desde la papelera no lo recalcula. Los libros que ya existían se calcularon una vez con `scripts/apex/book-owned-initial-calculation.apex`, que se puede relanzar sin efectos secundarios: corrige los que estén mal y no toca los demás.
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`, `BookOwnership`); `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookOwnership`); `force-app/main/default/objects/Book__c/fields/Is_Owned__c.field-meta.xml`
- **Desde:** 014-feat-book-owned-flag
```

2. En «Alta de libros (`BookService.createBook`)», añadir al final del **Hace:** «Si se crea
   la edición, el libro queda con «Lo tengo» en true (ver [«Lo tengo» se calcula
   solo](#lo-tengo-se-calcula-solo)).», y «; cambia en 014-feat-book-owned-flag» al final de
   **Desde:**.

### `docs/behaviour/Copy__c.md`

1. Sección nueva, justo antes de «Al borrar o mover la última copia se borra su edición»:

```markdown
## Recalcula «Lo tengo» de sus libros (resumen)

- **Tipo:** trigger (after insert, after update, after delete)
- **Se dispara:** al crear o borrar una copia, o al cambiarle la edición (`Edition__c`). Cambiar solo la balda no recalcula nada.
- **Hace:** el sistema recalcula «Lo tengo» (`Is_Owned__c`) de los libros vinculados a la edición de la copia (a la antigua y a la nueva si cambia de edición), también si la edición se borra sola en la misma operación. Si el recálculo falla, la operación de la copia falla con el mensaje de la plataforma. Detalle en [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo).
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`, `BookOwnership`)
- **Desde:** 014-feat-book-owned-flag
```

2. En «Al borrar o mover la última copia se borra su edición»: cambiar «y con ella sus
   Libro-Edición; los libros no cambian.» por «y con ella sus Libro-Edición; los libros no
   se borran, y su «Lo tengo» se recalcula (ver [Recalcula «Lo tengo» de sus libros
   (resumen)](#recalcula-lo-tengo-de-sus-libros-resumen)).», y añadir «; cambia en
   014-feat-book-owned-flag» al final de **Desde:**.

### `docs/behaviour/Book_Edition__c.md`

1. Sección nueva, justo después de «Un libro solo una vez en cada edición»:

```markdown
## Recalcula «Lo tengo» de su libro (resumen)

- **Tipo:** trigger (after insert, after update, after delete)
- **Se dispara:** al crear o borrar un Libro-Edición, o al cambiarle el libro (`Book__c`), desde la interfaz o por API/cargas de datos.
- **Hace:** el sistema recalcula «Lo tengo» (`Is_Owned__c`) del libro (del antiguo y del nuevo si cambia el libro). Si el recálculo falla, la operación del Libro-Edición falla con el mensaje de la plataforma. Los Libro-Edición que se borran en cascada con su edición no lanzan este trigger; cuando la edición se borra sola al quedarse sin copias, el recálculo lo hace la copia (ver [Copy__c — Recalcula «Lo tengo» de sus libros (resumen)](Copy__c.md#recalcula-lo-tengo-de-sus-libros-resumen)). Detalle en [Book__c — «Lo tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo).
- **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→ `BookEditionHandler`, `BookOwnership`)
- **Desde:** 014-feat-book-owned-flag
```

2. En «Se borra al borrar su edición (resumen)»: cambiar «los libros no cambian.» por «los
   libros no se borran.», añadir al final del **Hace:** «Cuando la edición se borra sola,
   «Lo tengo» de sus libros se recalcula (ver [Copy__c — Recalcula «Lo tengo» de sus libros
   (resumen)](Copy__c.md#recalcula-lo-tengo-de-sus-libros-resumen)).», y «; cambia en
   014-feat-book-owned-flag» al final de **Desde:**.

### `docs/behaviour/Edition__c.md`

1. En «Alta de ediciones (`BookService.createEdition`)», añadir al final del **Hace:** «Al
   terminar, todos los libros indicados quedan con «Lo tengo» en true (ver [Book__c — «Lo
   tengo» se calcula solo](Book__c.md#lo-tengo-se-calcula-solo)).», y «; cambia en
   014-feat-book-owned-flag» al final de **Desde:**.
2. En «Se borra sola al quedarse sin copias (resumen)», añadir al final del **Hace:** «Sus
   libros recalculan «Lo tengo» (ver [Book__c — «Lo tengo» se calcula
   solo](Book__c.md#lo-tengo-se-calcula-solo)).», y «; cambia en 014-feat-book-owned-flag»
   al final de **Desde:**.

«Al borrar la edición se borran sus Libro-Edición» no cambia: una edición solo se puede
borrar a mano sin copias, y entonces ningún libro cambia de valor.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las cuatro fichas tienen las entradas de arriba, y cada una coincide con el código y
      la metadata que cita (eventos de `CopyTrigger` y `BookEditionTrigger`, métodos y
      clases con esos nombres, permisos de `LibraryManager` y `LibraryReader`, ruta del
      script).
- [ ] Todos los enlaces internos apuntan a un título que existe.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

Esta es la última tarea: al cerrarla se hace el «Branch close cleanup» de
`.claude/rules/journal.md` antes del commit.

## Out of scope for this task

- Cualquier cambio bajo `force-app/` o `scripts/`.
- Fichas de otros objetos.
- Reescribir entradas que ya existen, salvo los cambios indicados.
