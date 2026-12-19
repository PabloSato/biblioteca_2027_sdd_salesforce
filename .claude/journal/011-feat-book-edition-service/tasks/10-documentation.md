# Task 10 — Documentation

Branch: feat/book-edition-service
Depends on: 01–09
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Update `docs/behaviour/` for `Book__c`, `Edition__c`, `Book_Author__c`, `Copy__c`,
`Author__c` and `Book_Edition__c` with what this branch made happen on save/delete.

## Context (spec slice)

- `docs/behaviour/<ObjectApiName>.md` lists what happens on save/delete that is not visible
  in the record (automations, validations, delete constraints, uniqueness, cross-object
  formulas). Structure: `.claude/templates/behaviour-template.md` (one `##` section per
  behaviour with `Tipo`, `Se dispara`, `Hace`, `Código`, `Desde`). Written in Spanish; API
  names and paths as they are. An entry that touches another object is repeated,
  summarised, in that object's file with a link to the full entry.
- Branch id for `Desde`: `011-feat-book-edition-service`.
- **Before writing each entry, check it against the code and metadata it cites** (trigger
  events, handler methods, messages, field labels). If anything differs, STOP and report
  to the owner; do not adapt the text on your own.

## Work order

No Apex, no tests. Write the entries below exactly; new sections go at the end of each
file unless stated. Link anchors follow the existing style (GitHub anchors of the `##`
title, lowercase, accents kept, spaces → `-`).

### `docs/behaviour/Book__c.md`

1. New section:

```markdown
## Solo se crea con el alta de libros

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide crear el libro con «Los libros solo se pueden crear con el alta de libros, no directamente.», como error del registro (no de un campo), salvo que lo cree el alta de libros (`BookService`) o que el registro traiga `Skip_Author_Guard__c` («Saltar control de autor») a verdadero. Ese checkbox es para cargas de datos y tests: el sistema lo vuelve a poner a falso al crear y al editar, así que nunca queda a verdadero. El botón «Nuevo» sigue visible y, si se usa, el guardado se rechaza con ese mensaje. Editar, borrar o restaurar libros sigue igual.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/objects/Book__c/fields/Skip_Author_Guard__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service
```

2. New section:

```markdown
## VV.AA. como autor al crear con «Saltar control de autor»

- **Tipo:** trigger (after insert)
- **Se dispara:** al crear un libro con `Skip_Author_Guard__c` a verdadero (cargas de datos, tests).
- **Hace:** crea un Libro-Autor que une el libro con VV.AA. (el autor con `Code__c` = `VVAA`) con rol «Autor» (`Author`). El libro y ese vínculo van juntos: si no existe ningún autor con código `VVAA` o el vínculo no se puede guardar, el libro no se crea, con «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.» como error del registro. Para dejar al libro solo con sus autores reales, sus Libro-Autor se crean con «Sustituir VV.AA.» (ver [Book_Author__c — Sustituir VV.AA. al crear un Libro-Autor](Book_Author__c.md#sustituir-vvaa-al-crear-un-libro-autor)).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service
```

3. New section:

```markdown
## Alta de libros (`BookService.createBook`)

- **Tipo:** servicio Apex
- **Se dispara:** cuando código Apex llama a `BookService.createBook` (en esta versión no hay pantalla que lo llame).
- **Hace:** crea un libro, sus Libro-Autor (cada uno con su rol; sin rol, «Autor») y, si se pide, una edición con el libro y una copia en la balda indicada. Nunca lanza una excepción: devuelve el Id del libro o los mensajes de por qué no se creó; los autores que fallaron, con su mensaje; si se vinculó VV.AA.; y, si se pidió edición, los Id de la edición y la copia o los mensajes de por qué no se crearon. Si el libro no se puede guardar, no se crea nada. Cada Libro-Autor se guarda por separado: si uno falla, los demás se quedan. Si no se guarda ningún autor, vincula VV.AA. con rol «Autor»; si VV.AA. no existe o ese vínculo falla, el libro no se crea («No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.»). Si falla la edición, el libro y sus autores se quedan y de la edición no queda nada (ver [Edition__c — Alta de ediciones](Edition__c.md#alta-de-ediciones-bookservicecreateedition)). Solo recibe Ids de sagas, universos, colecciones, autores y baldas que ya existen.
- **Código:** `force-app/main/default/classes/BookService.cls`
- **Desde:** 011-feat-book-edition-service
```

4. New section:

```markdown
## Siempre tiene al menos un autor (resumen)

- **Tipo:** trigger (en `Book_Author__c`)
- **Se dispara:** al borrar Libro-Autor del libro.
- **Hace:** si se borra el último autor real del libro, el sistema le pone VV.AA.; quitar VV.AA. cuando es su único autor está impedido. Detalle en [Book_Author__c — Borrar el último autor de un libro](Book_Author__c.md#borrar-el-último-autor-de-un-libro).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service
```

5. Existing section «Al borrar el libro se borran sus Libro-Autor»: append to the end of its
   `Hace` line the sentence « Este borrado en cascada no aplica las reglas del último autor
   de un libro.» and add «; ampliado en 011-feat-book-edition-service» to the end of its
   `Desde` line.

### `docs/behaviour/Edition__c.md`

1. New section:

```markdown
## Solo se crea con el alta de ediciones

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear una edición, desde la interfaz o por API/cargas de datos.
- **Hace:** impide crear la edición con «Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.», como error del registro (no de un campo), salvo que la cree el alta de ediciones o de libros (`BookService`) o que el registro traiga `Skip_Copy_Guard__c` («Saltar control de copia») a verdadero. Ese checkbox es para cargas de datos y tests: el sistema lo vuelve a poner a falso al crear y al editar. Una edición creada con él cuya copia falla después se queda sin copia (excepción aceptada). El botón «Nuevo» sigue visible y, si se usa, el guardado se rechaza con ese mensaje. Editar, borrar o restaurar ediciones sigue igual.
- **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`); `force-app/main/default/objects/Edition__c/fields/Skip_Copy_Guard__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service
```

2. New section:

```markdown
## Alta de ediciones (`BookService.createEdition`)

- **Tipo:** servicio Apex
- **Se dispara:** cuando código Apex llama a `BookService.createEdition`, o a `BookService.createBook` con edición (en esta versión no hay pantalla que lo llame).
- **Hace:** crea, todo o nada, la edición, un Libro-Edición por cada libro indicado (libros que ya existen) y una copia en la balda indicada. Si falla cualquier parte, no queda nada y devuelve los mensajes de por qué. Sin libros: «Indica al menos un libro para la edición.»; sin balda: «Indica la balda donde está la copia.»; el mismo libro dos veces: «Este libro ya está en esta edición.». Un Id que no existe devuelve el mensaje de la plataforma. Nunca lanza una excepción.
- **Código:** `force-app/main/default/classes/BookService.cls`
- **Desde:** 011-feat-book-edition-service
```

3. New section:

```markdown
## Se borra sola al quedarse sin copias (resumen)

- **Tipo:** trigger (en `Copy__c`)
- **Se dispara:** al borrar la última copia de la edición o al pasarla a otra edición.
- **Hace:** la edición se borra, y con ella sus Libro-Edición. Detalle en [Copy__c — Al borrar o mover la última copia se borra su edición](Copy__c.md#al-borrar-o-mover-la-última-copia-se-borra-su-edición).
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`)
- **Desde:** 011-feat-book-edition-service
```

4. Existing section «No se puede borrar si tiene copias»: append to the end of its `Hace`
   line « Como la edición se borra sola al quedarse sin copias, ya no se puede quitar las
   copias y después borrar la edición en dos pasos.» and add «; ampliado en
   011-feat-book-edition-service» to its `Desde` line.

### `docs/behaviour/Book_Author__c.md`

1. New section:

```markdown
## Sustituir VV.AA. al crear un Libro-Autor

- **Tipo:** trigger (before insert/update, after insert)
- **Se dispara:** al crear un Libro-Autor con `Replace_Default_Author__c` («Sustituir VV.AA.») a verdadero, desde la interfaz o por API/cargas de datos.
- **Hace:** borra el Libro-Autor de VV.AA. de ese libro, y el nuevo queda en su lugar. Sin el checkbox, el nuevo autor se suma a VV.AA. (caso antología). Si el libro no tiene VV.AA., o el nuevo autor es el propio VV.AA., no hace nada y se guarda sin error. Si el nuevo Libro-Autor no se guarda (autor repetido, rol no válido…), VV.AA. se queda. Varios en la misma carga para el mismo libro quitan VV.AA. una sola vez. El checkbox no está en el formato de página; el sistema lo vuelve a poner a falso al crear y al editar (al editar no hace nada más).
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/objects/Book_Author__c/fields/Replace_Default_Author__c.field-meta.xml`
- **Desde:** 011-feat-book-edition-service
```

2. New section:

```markdown
## Borrar el último autor de un libro

- **Tipo:** trigger (before delete, after delete)
- **Se dispara:** al borrar Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** un libro siempre tiene al menos un autor. Si se borra el último Libro-Autor de un libro y es de un autor real, se borra y el sistema crea un Libro-Autor con VV.AA. (rol «Autor»). Si el único que le queda es el de VV.AA., el borrado se impide con «Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.». Si VV.AA. no existe (ningún autor con código `VVAA`), el borrado del último autor se impide con «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un libro.». Ambos son errores del registro. Si se borran a la vez varios del mismo libro y lo dejarían sin autores: si todos son autores reales, se borran y se crea un solo VV.AA.; si entre ellos está VV.AA., solo se rechaza el de VV.AA. y los demás se borran. Al borrar el libro, sus Libro-Autor se borran en cascada sin aplicar nada de esto.
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 011-feat-book-edition-service
```

3. New section:

```markdown
## VV.AA. al crear un libro (resumen)

- **Tipo:** trigger y servicio (en `Book__c`)
- **Se dispara:** al crear un libro con «Saltar control de autor» o con el alta de libros sin ningún autor guardado.
- **Hace:** se crea un Libro-Autor con VV.AA. y rol «Autor». Detalle en [Book__c — VV.AA. como autor al crear con «Saltar control de autor»](Book__c.md#vvaa-como-autor-al-crear-con-saltar-control-de-autor) y [Book__c — Alta de libros](Book__c.md#alta-de-libros-bookservicecreatebook).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookAuthorHandler`); `force-app/main/default/classes/BookService.cls`
- **Desde:** 011-feat-book-edition-service
```

4. Existing section «Se borra al borrar su libro (resumen)»: append to the end of its
   `Hace` line « Este borrado no aplica las reglas del último autor (ver [Borrar el último
   autor de un libro](#borrar-el-último-autor-de-un-libro)).» and add «; ampliado en
   011-feat-book-edition-service» to its `Desde` line.

### `docs/behaviour/Copy__c.md`

1. New section:

```markdown
## Al borrar o mover la última copia se borra su edición

- **Tipo:** trigger (after update, after delete)
- **Se dispara:** al borrar una copia o al cambiarle la edición (`Edition__c`), desde la interfaz o por API/cargas de datos.
- **Hace:** si la edición de la que sale la copia se queda sin copias, el sistema borra esa edición, y con ella sus Libro-Edición; los libros no cambian. Si se borran o se mueven a la vez varias copias de la misma edición, la edición se borra una sola vez. Cambiar solo la balda no borra nada. Si la edición no se puede borrar, el borrado o el cambio de la copia falla con el mensaje de la plataforma. Limitación conocida: para restaurar desde la papelera una copia cuya edición se borró sola, hay que restaurar primero la edición (con sus Libro-Edición) y después la copia; mientras tanto la edición está sin copias.
- **Código:** `force-app/main/default/triggers/CopyTrigger.trigger` (→ `CopyHandler`)
- **Desde:** 011-feat-book-edition-service
```

### `docs/behaviour/Author__c.md`

1. New section:

```markdown
## Código y el autor VV.AA.

- **Tipo:** unicidad (campo External ID único) y uso por otras reglas
- **Se dispara:** al crear o editar un autor; y cada vez que una regla necesita a VV.AA.
- **Hace:** `Code__c` («Código») es opcional y único sin distinguir mayúsculas; no está en el formato de página. El autor VV.AA. tiene `Code__c` = `VVAA` (datos semilla) y las reglas lo encuentran por ese código, nunca por un Id fijo: VV.AA. al crear un libro con «Saltar control de autor» o con el alta de libros sin autores, y VV.AA. al borrar el último autor de un libro. Si ningún autor tiene `VVAA`, esas operaciones se impiden (ver [Book__c — VV.AA. como autor al crear con «Saltar control de autor»](Book__c.md#vvaa-como-autor-al-crear-con-saltar-control-de-autor) y [Book_Author__c — Borrar el último autor de un libro](Book_Author__c.md#borrar-el-último-autor-de-un-libro)). Mientras VV.AA. esté en algún libro, no se puede borrar (ver [No se puede borrar si participa en algún libro](#no-se-puede-borrar-si-participa-en-algún-libro)).
- **Código:** `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`; `force-app/main/default/classes/BookAuthorHandler.cls`; `data/seed/Author__c.json`
- **Desde:** 011-feat-book-edition-service
```

### `docs/behaviour/Book_Edition__c.md`

1. Existing section «Se borra al borrar su edición (resumen)»: append to the end of its
   `Hace` line « La edición también se borra sola, con sus Libro-Edición, al quedarse sin
   copias (ver [Copy__c — Al borrar o mover la última copia se borra su edición](Copy__c.md#al-borrar-o-mover-la-última-copia-se-borra-su-edición)).»
   and add «; ampliado en 011-feat-book-edition-service» to its `Desde` line.

### Check

Run `npm run prettier:verify`; if a doc is reported, fix its formatting only. Then the
gates (no code changed; they must still pass).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry above written exactly, in the six files, each checked against the code
      and metadata it cites (any difference → STOP, reported).
- [ ] Every relative link points to an existing `##` title (checked by reading the target
      files).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] No Apex test changed: `scripts/gates/run-red.sh` does not apply. The full suite,
      with coverage ≥ 90 % per class, runs in the pre-commit.
- [ ] Deployed to `biblioteca` with no errors (nothing new to deploy: state it at Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Any change to code, metadata or data; docs of objects not listed.
