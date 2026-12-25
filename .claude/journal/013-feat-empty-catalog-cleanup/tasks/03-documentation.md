# Task 03 — documentation

Branch: feat/empty-catalog-cleanup
Depends on: 01, 02
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`docs/behaviour/` describe el borrado automático de sagas, universos y colecciones vacíos
en los seis objetos afectados: `Saga__c`, `Universe__c`, `Collection__c`, `Book__c`,
`Edition__c` y `Copy__c`.

## Context (spec slice)

Copiado del spec (`013-spec.md`). El ejecutor no necesita abrir el spec.

- Owner: siempre se documenta todo. En `Saga__c`, `Universe__c` y `Collection__c`, una
  entrada «Se borra sola al quedarse vacía» (en `Universe__c`, «Se borra solo al quedarse
  vacío»), con su limitación al restaurar desde la papelera. En `Book__c`, `Edition__c` y
  `Copy__c`, un resumen enlazado, porque disparan el borrado. La entrada de `Copy__c` sobre
  la edición menciona que encadena con la colección.
- Comportamiento (entregado en las tareas 01 y 02):
  - Saga vacía = ningún libro la tiene en `Book__c.Saga__c`. Universo vacío = ninguna saga
    lo tiene en `Saga__c.Universe__c` y ningún libro en `Book__c.Universe__c`. Colección
    vacía = ninguna edición la tiene en `Edition__c.Collection__c`.
  - Se comprueba el padre anterior cuando el hijo se borra (desde la interfaz, por API o por
    el propio borrado automático) o cambia o vacía su lookup. Cuenta cómo queda al final de
    la operación. Una saga, un universo o una colección que se crean o se editan sin
    contenido no se borran.
  - Encadenado: libro → saga → universo; libro (universo propio) → universo; saga →
    universo; copia → edición → colección; edición → colección.
  - Silencioso, sin mensaje. Va a la papelera.
  - Todo o nada: si el padre vacío no se puede borrar, la operación del hijo falla entera
    con el mensaje de la plataforma, también en cargas de varios registros.
  - Restaurar: sin lógica nueva. Para recuperar un hijo cuyo padre se borró solo, primero el
    padre y después el hijo. Restaurar solo el padre lo deja vacío y no se vuelve a borrar
    solo. Qué hace la plataforma al restaurar un hijo cuyo padre sigue borrado no se ha
    comprobado: se documenta como no comprobado.

## Work order

Formato de `.claude/templates/behaviour-template.md`, en castellano; API names y rutas tal
cual. **Antes de escribir, comprobar cada entrada contra el código y la metadata que cita**
(`BookTrigger`, `BookHandler`, `SagaTrigger`, `SagaHandler`, `UniverseHandler`,
`EditionTrigger`, `EditionHandler`, `CopyHandler`). Si algo no coincide, parar y avisar al
owner. Las anclas de los enlaces se comprueban contra el título real de cada sección.

### `docs/behaviour/Saga__c.md`

1. Sección nueva, después de «No se puede borrar si tiene libros»:

```markdown
## Se borra sola al quedarse vacía

- **Tipo:** trigger (after update, after delete, en `Book__c`)
- **Se dispara:** al borrar un libro de la saga (desde la interfaz o por API/cargas de datos) o al cambiarle o vaciarle la saga (`Saga__c`).
- **Hace:** si la saga de la que sale el libro se queda sin libros al final de la operación, el sistema la borra, sin ningún aviso (queda en la papelera). Si en la misma operación la saga pierde un libro y gana otro, no se borra. Una saga que se crea o se edita sin libros no se borra: solo cuenta quedarse vacía. Al borrarse, se comprueba su universo (ver [Al borrarla o cambiarle el universo se comprueba su universo (resumen)](#al-borrarla-o-cambiarle-el-universo-se-comprueba-su-universo-resumen)). Si la saga no se puede borrar, el borrado o el cambio del libro falla con el mensaje de la plataforma y no se guarda nada de la operación, también en una carga de varios libros. Limitación conocida: restaurar desde la papelera no tiene lógica propia. Para recuperar un libro cuya saga se borró sola, hay que restaurar primero la saga y después el libro. Restaurar solo la saga la deja vacía, y no se vuelve a borrar sola. Qué ocurre al restaurar el libro mientras la saga sigue borrada no se ha comprobado.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup
```

2. Sección nueva, justo después de la anterior:

```markdown
## Al borrarla o cambiarle el universo se comprueba su universo (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una saga (a mano o porque se borró sola) o al cambiarle o vaciarle el universo (`Universe__c`).
- **Hace:** si el universo anterior se queda sin sagas ni libros, el sistema lo borra. Editar una saga sin cambiarle el universo no comprueba nada. Detalle en [Universe__c — Se borra solo al quedarse vacío](Universe__c.md#se-borra-solo-al-quedarse-vacío).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `SagaHandler`, `UniverseHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup
```

### `docs/behaviour/Universe__c.md`

Sección nueva, después de «No se puede borrar si tiene sagas o libros»:

```markdown
## Se borra solo al quedarse vacío

- **Tipo:** trigger (after update, after delete, en `Saga__c` y en `Book__c`)
- **Se dispara:** al borrar una saga del universo (a mano o porque se borró sola al perder su último libro) o al cambiarle o vaciarle el universo (`Saga__c.Universe__c`), y al borrar un libro que tiene el universo como universo propio o al cambiarle o vaciarle ese campo (`Book__c.Universe__c`). Desde la interfaz o por API/cargas de datos.
- **Hace:** si el universo anterior se queda sin sagas y sin libros propios al final de la operación, el sistema lo borra, sin ningún aviso (queda en la papelera). Así, al borrar el último libro de una saga se borra la saga y, si con eso el universo queda vacío, también el universo. Un universo que solo tenía sagas también se borra al perder la última. Si en la misma operación el universo pierde un hijo y gana otro, no se borra (por ejemplo, un libro que pasa de una saga del universo a tenerlo como universo propio). Un universo que se crea o se edita sin contenido no se borra: solo cuenta quedarse vacío. Las sagas vacías que no han perdido nada en la operación no se borran, aunque su universo se compruebe. Si el universo no se puede borrar, la operación que lo provocó falla con el mensaje de la plataforma y no se guarda nada de ella, también en una carga de varios registros. Limitación conocida: restaurar desde la papelera no tiene lógica propia. Para recuperar una saga o un libro cuyo universo se borró solo, hay que restaurar primero el universo. Restaurar solo el universo lo deja vacío, y no se vuelve a borrar solo. Qué ocurre al restaurar el hijo mientras el universo sigue borrado no se ha comprobado.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `SagaHandler`); `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/classes/UniverseHandler.cls`
- **Desde:** 013-feat-empty-catalog-cleanup
```

### `docs/behaviour/Collection__c.md`

Sección nueva, después de «No se puede borrar si tiene ediciones»:

```markdown
## Se borra sola al quedarse vacía

- **Tipo:** trigger (after update, after delete, en `Edition__c`)
- **Se dispara:** al borrar una edición de la colección (a mano, por API/cargas de datos, o porque se borró sola al perder su última copia) o al cambiarle o vaciarle la colección (`Edition__c.Collection__c`).
- **Hace:** si la colección anterior se queda sin ediciones al final de la operación, el sistema la borra, sin ningún aviso (queda en la papelera). Así, al borrar la última copia de la última edición de una colección, se borran la edición y la colección. Si en la misma operación la colección pierde una edición y gana otra, no se borra. Una colección que se crea o se edita sin ediciones no se borra: solo cuenta quedarse vacía. Si la colección no se puede borrar, la operación que lo provocó (borrar o mover la copia, o borrar la edición o cambiarle la colección) falla con el mensaje de la plataforma y no se guarda nada de ella, también en una carga de varios registros. Limitación conocida: restaurar desde la papelera no tiene lógica propia. Para recuperar una edición cuya colección se borró sola, hay que restaurar primero la colección y después la edición (y después su copia). Restaurar solo la colección la deja vacía, y no se vuelve a borrar sola. Qué ocurre al restaurar la edición mientras la colección sigue borrada no se ha comprobado.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup
```

### `docs/behaviour/Book__c.md`

1. Sección nueva, después de «Su saga y su universo no se pueden borrar (resumen)»:

```markdown
## Al borrarlo o cambiarle la saga o el universo se borran los que quedan vacíos (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar un libro o al cambiarle o vaciarle la saga (`Saga__c`) o el universo propio (`Universe__c`).
- **Hace:** si la saga o el universo propio anteriores se quedan vacíos, el sistema los borra, sin aviso, y si con la saga su universo queda vacío, también el universo. Si alguno no se puede borrar, el borrado o el cambio del libro falla con el mensaje de la plataforma. Detalle en [Saga__c — Se borra sola al quedarse vacía](Saga__c.md#se-borra-sola-al-quedarse-vacía) y [Universe__c — Se borra solo al quedarse vacío](Universe__c.md#se-borra-solo-al-quedarse-vacío).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`, `UniverseHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup
```

2. En «Limitación conocida: restaurar un libro desde la papelera», añadir al final del
   **Hace:** esta frase, y añadir «; cambia en 013-feat-empty-catalog-cleanup» al final de
   **Desde:**

> Como la saga o el universo se borran solos al perder su último libro, es más frecuente que
> al restaurar un libro su saga o su universo ya no existan: hay que restaurarlos primero
> (ver [Saga__c — Se borra sola al quedarse vacía](Saga__c.md#se-borra-sola-al-quedarse-vacía)).

### `docs/behaviour/Edition__c.md`

1. Sección nueva, después de «Su colección no se puede borrar (resumen)»:

```markdown
## Al borrarla o cambiarle la colección se borra la colección si queda vacía (resumen)

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una edición (a mano o porque se borró sola al quedarse sin copias) o al cambiarle o vaciarle la colección (`Collection__c`).
- **Hace:** si la colección anterior se queda sin ediciones, el sistema la borra, sin aviso. Si no se puede borrar, el borrado o el cambio de la edición falla con el mensaje de la plataforma. Detalle en [Collection__c — Se borra sola al quedarse vacía](Collection__c.md#se-borra-sola-al-quedarse-vacía).
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`)
- **Desde:** 013-feat-empty-catalog-cleanup
```

2. En «Se borra sola al quedarse sin copias (resumen)», añadir al final del **Hace:**
   «Si con eso su colección se queda sin ediciones, también se borra la colección (ver
   [Al borrarla o cambiarle la colección se borra la colección si queda vacía
   (resumen)](#al-borrarla-o-cambiarle-la-colección-se-borra-la-colección-si-queda-vacía-resumen)).»,
   y «; cambia en 013-feat-empty-catalog-cleanup» al final de **Desde:**.

### `docs/behaviour/Copy__c.md`

En «Al borrar o mover la última copia se borra su edición»:

- En **Hace:**, después de «…los libros no cambian.», añadir: «Si con eso la colección de la
  edición se queda sin ediciones, también se borra la colección (ver [Collection__c — Se
  borra sola al quedarse vacía](Collection__c.md#se-borra-sola-al-quedarse-vacía)).».
- Cambiar «Si la edición no se puede borrar, el borrado o el cambio de la copia falla con el
  mensaje de la plataforma.» por «Si la edición o su colección no se pueden borrar, el
  borrado o el cambio de la copia falla con el mensaje de la plataforma.».
- Añadir «; cambia en 013-feat-empty-catalog-cleanup» al final de **Desde:**.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las seis fichas tienen las entradas de arriba, y cada una coincide con el código y la
      metadata que cita (triggers con `after update`/`after delete`, métodos y clases con
      esos nombres).
- [ ] Todos los enlaces internos apuntan a un título que existe (ancla en minúsculas, con
      tildes, espacios como `-` y sin paréntesis).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- Ninguna.

Esta es la última tarea: al cerrarla se hace el «Branch close cleanup» de
`.claude/rules/journal.md` antes del commit.

## Out of scope for this task

- Cualquier cambio bajo `force-app/`.
- Fichas de otros objetos (autores, ubicaciones, listas).
- Reescribir entradas que ya existen, salvo los añadidos indicados.
