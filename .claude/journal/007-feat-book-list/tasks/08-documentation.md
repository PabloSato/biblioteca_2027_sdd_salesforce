# Task 08 — Documentation: `docs/behaviour/` for the seven list objects and `Book__c`

Branch: feat/book-list
Depends on: 01–07 (all delivered)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/<ObjectApiName>.md` for `Book_List__c`, `Book_List_Phase__c`,
`Book_List_Lane__c`, `Book_List_Thread__c`, `Book_List_Item__c`,
`Book_List_Thread_Item__c`, `Book_List_Item_Link__c`, and update `Book__c.md`, with exactly
the entries below, after checking each one against the code and metadata it cites.

## Context (spec slice)

- Documented: what happens on save/delete that is not visible in the record (automations,
  validations, delete constraints, uniqueness, cross-object formulas). An entry touching
  another object is repeated, summarised, in that object's file with a link.
- Structure: `.claude/templates/behaviour-template.md` — title `# <ObjectApiName> —
comportamientos`, the fixed intro line, one `##` section per behaviour with **Tipo**,
  **Se dispara**, **Hace**, **Código**, **Desde**. Written in Spanish; API names and paths
  as they are. Model files: `docs/behaviour/Room__c.md`, `docs/behaviour/Book__c.md`.
- Known limitation (owner decision): rules are checked on create and edit, not on restore
  from the recycle bin. It is documented, not solved.

## Work order

### 1. Check every entry first

For each entry below, open every file it cites under **Código** and confirm that the
behaviour, messages, field names and paths match the code and metadata. If any entry
differs from what is in `force-app/`, STOP and report the difference (do not adapt the
text, do not change code).

### 2. New files

Each new file starts with:

```markdown
# <ObjectApiName> — comportamientos

Lo que pasa al guardar o borrar un registro de `<ObjectApiName>` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.
```

followed by the sections below, in this order, written exactly (one bullet per line, as in
`Room__c.md`). `Desde:` is `007-feat-book-list` in every new entry.

#### `docs/behaviour/Book_List__c.md`

1. `## Nombre obligatorio y sin espacios en los extremos` — Tipo: trigger (before
   insert/update). Se dispara: al crear o editar una lista, desde la interfaz o por
   API/cargas de datos. Hace: quita los espacios del principio y del final de `Name` antes
   de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en
   el campo Nombre. Código: `force-app/main/default/triggers/BookListTrigger.trigger` (→
   `RecordNameUniqueness`).
2. `## Nombre único en toda la app` — Tipo: unicidad. Se dispara: al crear una lista o al
   cambiarle el nombre, desde la interfaz o por API/cargas de datos. Hace: impide guardar si
   otra lista ya tiene el mismo nombre, con «Ya existe una lista con ese nombre.» en el
   campo Nombre. Al comparar no cuentan mayúsculas, acentos (la `ñ` sí es distinta de la
   `n`; la `ç` equivale a `c`) ni espacios de los extremos; los espacios interiores sí
   cuentan. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza
   el siguiente. Solo se compara con otras listas: una lista puede llamarse igual que una
   colección, una saga o un universo. La lista no lleva campo de clave. Código:
   `force-app/main/default/triggers/BookListTrigger.trigger` (→ `RecordNameUniqueness`).
3. `## Al borrar la lista se borra todo lo que contiene` — Tipo: borrado en cascada
   (master-detail). Se dispara: al borrar una lista, desde la interfaz o por API/cargas de
   datos. Hace: borra sus fases (`Book_List_Phase__c`), carriles (`Book_List_Lane__c`),
   libros de la lista (`Book_List_Item__c`), hilos (`Book_List_Thread__c`), libros del hilo
   (`Book_List_Thread_Item__c`) y diálogos (`Book_List_Item_Link__c`). Nada de lo que está
   dentro de la lista impide el borrado: los bloqueos de borrado de fases, carriles y libros
   de la lista solo actúan al borrarlos directamente, porque Salesforce no ejecuta los
   triggers de borrado de los registros que se borran en cascada. Los libros (`Book__c`) no
   cambian. Código: `force-app/main/default/objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Lane__c/fields/Book_List__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Thread__c/fields/Book_List__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_List__c.field-meta.xml`.
4. `## Limitación conocida: restaurar una lista desde la papelera` — Tipo: limitación
   conocida. Se dispara: al restaurar una lista desde la papelera. Hace: el nombre único se
   comprueba al crear y al editar una lista, no al restaurarla. Una lista restaurada cuyo
   nombre ya usa otra lista se restaura sin comprobarlo (la lista no lleva clave). Código:
   `force-app/main/default/triggers/BookListTrigger.trigger` (sin evento after undelete).

#### `docs/behaviour/Book_List_Phase__c.md`

1. `## Nombre obligatorio y sin espacios en los extremos` — as in `Book_List__c.md` but
   «una fase» and Código `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→
   `LocationHandler`).
2. `## Claves calculadas por el sistema` — Tipo: trigger (before insert/update). Se
   dispara: al crear o editar una fase, desde la interfaz o por API/cargas de datos. Hace:
   rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la lista, `|` y el
   nombre en minúsculas sin espacios en los extremos, y `Order_Key__c` (Clave de orden) con
   el Id de la lista, `|` y el orden como número entero (por ejemplo `…|3`). Si falta una
   parte o el orden no es válido, la clave queda vacía. Se recalculan siempre: cualquier
   valor escrito a mano o cargado por API se sobrescribe. Los dos campos son únicos en la
   base de datos solo como red de seguridad. Código:
   `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→ `LocationHandler`,
   `BookListNumbering`).
3. `## Nombre único dentro de su lista` — Tipo: unicidad. Se dispara: al crear una fase o
   al cambiarle el nombre, desde la interfaz o por API/cargas de datos. Hace: impide guardar
   si otra fase de la misma lista ya tiene el mismo nombre, con «Ya existe una fase con ese
   nombre en esta lista.» en el campo Nombre. En listas distintas sí puede repetirse. Al
   comparar no cuentan mayúsculas ni los espacios de los extremos; los acentos y los
   espacios interiores sí cuentan («Iniciación» e «Iniciacion» pueden convivir en la misma
   lista). Una fase, un carril y un hilo de la misma lista pueden llamarse igual. Si una
   misma carga trae dos fases iguales en la misma lista, se guarda la primera y se rechaza
   la siguiente. Código: `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→
   `LocationHandler`).
4. `## Orden: número entero mayor que 0 y único dentro de su lista` — Tipo: trigger
   (before insert/update) y unicidad. Se dispara: al crear una fase o al cambiarle el
   orden, desde la interfaz o por API/cargas de datos. Hace: si el orden es 0, negativo o
   tiene decimales, impide guardar con «El orden debe ser un número entero mayor que 0.» en
   el campo Orden; no se redondea (un 3,5 por API se rechaza). Si otra fase de la misma
   lista ya tiene ese orden, impide guardar con «Ya existe una fase con ese orden en esta
   lista.» en el campo Orden; un orden no válido no se comprueba como repetido. En listas
   distintas el orden puede repetirse. Si una misma carga trae dos órdenes iguales en la
   misma lista, se guarda el primero y se rechaza el siguiente. No hay renumeración
   automática. Código: `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→
   `BookListNumbering`).
5. `## No se puede borrar si tiene libros` — Tipo: restricción de borrado (trigger before
   delete). Se dispara: al borrar directamente una fase, desde la interfaz o por API/cargas
   de datos. Hace: si algún libro de la lista (`Book_List_Item__c`) tiene esta fase en su
   campo `Phase__c`, impide el borrado con «No se puede borrar esta fase porque tiene
   libros. Quítaselos o asígnalos a otra fase antes de borrarla.», como error del registro
   (no de un campo). Una fase sin libros se borra con normalidad. No actúa cuando la fase se
   borra en cascada con su lista. El campo `Phase__c` tiene «borrar el valor» en lugar de
   «no permitir borrado» para que el borrado de la lista completa nunca quede bloqueado.
   Código: `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (→
   `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Phase__c.field-meta.xml`.
6. `## Se borra con su lista (resumen)` — Tipo: borrado en cascada (en `Book_List__c`). Se
   dispara: al borrar la lista de la fase. Hace: la fase se borra con la lista, aunque tenga
   libros. Detalle en [Book_List__c — Al borrar la lista se borra todo lo que contiene](Book_List__c.md#al-borrar-la-lista-se-borra-todo-lo-que-contiene).
   Código: `force-app/main/default/objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`.
7. `## Limitación conocida: restaurar una fase desde la papelera` — Tipo: limitación
   conocida. Se dispara: al restaurar una fase desde la papelera. Hace: las reglas de
   nombre y orden se comprueban al crear y al editar, no al restaurar. Si al restaurar una
   fase otra fase de su lista ya tiene el mismo nombre o el mismo orden, la marca de único
   de `Unique_Key__c` u `Order_Key__c` impide restaurarla con el error genérico de la
   plataforma, no con el mensaje propio. Código:
   `force-app/main/default/triggers/BookListPhaseTrigger.trigger` (sin evento after
   undelete).

#### `docs/behaviour/Book_List_Lane__c.md`

Same entries 1, 2 (only `Unique_Key__c`: «rellena `Unique_Key__c` (Clave única) con el Id
de 18 caracteres de la lista, `|` y el nombre en minúsculas sin espacios en los extremos.
Si falta una parte, queda vacía. Se recalcula siempre… red de seguridad.»), 3, 5, 6 and 7
of the phase file, with: «carril» instead of «fase» (masculine: «un carril», «otro carril»,
«del carril»); Código `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→
`LocationHandler`); entry 3 message «Ya existe un carril con ese nombre en esta lista.»;
entry 5 title `## No se puede borrar si tiene libros`, field `Lane__c`, message «No se puede
borrar este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de
borrarlo.», metadata `force-app/main/default/objects/Book_List_Item__c/fields/Lane__c.field-meta.xml`;
entry 6 code `force-app/main/default/objects/Book_List_Lane__c/fields/Book_List__c.field-meta.xml`;
entry 7 only mentions name and `Unique_Key__c`. No order entry.

#### `docs/behaviour/Book_List_Thread__c.md`

Entries 1, 2 and 3 as in the lane file, with «hilo» («un hilo»), Código
`force-app/main/default/triggers/BookListThreadTrigger.trigger` (→ `LocationHandler`),
message «Ya existe un hilo con ese nombre en esta lista.». Then:

4. `## Al borrar el hilo se borran sus libros del hilo` — Tipo: borrado en cascada
   (master-detail). Se dispara: al borrar un hilo, desde la interfaz o por API/cargas de
   datos. Hace: borra los registros de `Book_List_Thread_Item__c` cuyo campo `Thread__c`
   apunta a este hilo. Los libros de la lista (`Book_List_Item__c`) no cambian. Nada impide
   borrar un hilo. Código: `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Thread__c.field-meta.xml`.
5. `## Se borra con su lista (resumen)` — as entry 6 of the phase file («el hilo», code
   `force-app/main/default/objects/Book_List_Thread__c/fields/Book_List__c.field-meta.xml`).
6. `## Limitación conocida: restaurar un hilo desde la papelera` — as entry 7 of the lane
   file («un hilo»).

#### `docs/behaviour/Book_List_Item__c.md`

1. `## Claves calculadas por el sistema` — Tipo: trigger (before insert/update). Se
   dispara: al crear o editar un libro de la lista, desde la interfaz o por API/cargas de
   datos. Hace: rellena `Unique_Key__c` (Clave única) con el Id de 18 caracteres de la
   lista, `|` y el Id de 18 caracteres del libro, y `Position_Key__c` (Clave de posición)
   con el Id de la lista, `|` y la posición como número entero (por ejemplo `…|30`). Si
   falta una parte o la posición no es válida, la clave queda vacía. Se recalculan siempre:
   cualquier valor escrito a mano o cargado por API se sobrescribe. Los dos campos son
   únicos en la base de datos solo como red de seguridad. Código:
   `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`,
   `BookListNumbering`).
2. `## Un libro solo una vez en cada lista` — Tipo: unicidad. Se dispara: al crear un libro
   de la lista o al cambiarle el libro, desde la interfaz o por API/cargas de datos. Hace:
   impide guardar si otro libro de la misma lista ya tiene ese libro (`Book__c`), con «Este
   libro ya está en esta lista.» en el campo Libro. El mismo libro sí puede estar en listas
   distintas. Si una misma carga trae el mismo libro dos veces en la misma lista, se guarda
   el primero y se rechaza el siguiente. Código:
   `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`).
3. `## Posición: número entero mayor que 0 y única dentro de su lista` — as entry 4 of the
   phase file, with «un libro de la lista», «la posición», field Posición, messages «La
   posición debe ser un número entero mayor que 0.» and «Ya hay un libro en esa posición en
   esta lista.», plus: «Es el orden global del libro en la lista; la fase agrupa, pero no
   ordena.». Código: `force-app/main/default/triggers/BookListItemTrigger.trigger` (→
   `BookListNumbering`).
4. `## La fase y el carril tienen que ser de la misma lista` — Tipo: trigger (before
   insert/update). Se dispara: al crear o editar un libro de la lista, desde la interfaz o
   por API/cargas de datos. Hace: si la fase (`Phase__c`) es de otra lista, impide guardar
   con «La fase tiene que ser de esta lista.» en el campo Fase; si el carril (`Lane__c`) es
   de otra lista, con «El carril tiene que ser de esta lista.» en el campo Carril. Si fallan
   los dos, se muestran los dos errores a la vez. Fase y carril son opcionales. Código:
   `force-app/main/default/triggers/BookListItemTrigger.trigger` (→ `BookListItemHandler`).
5. `## Estado de inclusión obligatorio, «Incluido» por defecto` — Tipo: campo obligatorio
   con valor por defecto (lista de selección restringida). Se dispara: al crear o editar un
   libro de la lista, desde la interfaz o por API/cargas de datos. Hace: si se crea sin
   `Inclusion_Status__c`, se guarda con «Incluido» (`Included`). Solo se admiten `Included`,
   `Candidate`, `Extra` y `Discarded`, también por API. Los descartados no se borran: se les
   cambia el estado. Código: `force-app/main/default/objects/Book_List_Item__c/fields/Inclusion_Status__c.field-meta.xml`.
6. `## No se puede borrar si dialoga con otros` — Tipo: restricción de borrado (trigger
   before delete). Se dispara: al borrar directamente un libro de la lista, desde la
   interfaz o por API/cargas de datos. Hace: si algún diálogo (`Book_List_Item_Link__c`)
   tiene este libro de la lista en `Item_A__c` o en `Item_B__c`, impide el borrado con «No
   se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus
   diálogos.», como error del registro (una sola vez aunque esté en varios diálogos). Sin
   diálogos se borra con normalidad. No actúa cuando se borra en cascada con su lista.
   Código: `force-app/main/default/triggers/BookListItemTrigger.trigger` (→
   `BookListItemHandler`, `LocationHandler`);
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Item_A__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Item_B__c.field-meta.xml`.
7. `## Al borrarlo se borran sus libros del hilo` — Tipo: borrado en cascada
   (master-detail). Se dispara: al borrar un libro de la lista. Hace: borra los registros
   de `Book_List_Thread_Item__c` cuyo campo `Item__c` apunta a él. Los hilos no cambian.
   Código: `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Item__c.field-meta.xml`.
8. `## Su fase y su carril no se pueden borrar (resumen)` — Tipo: restricción de borrado
   (en `Book_List_Phase__c` y en `Book_List_Lane__c`). Se dispara: al intentar borrar
   directamente la fase o el carril del libro de la lista. Hace: mientras al menos un libro
   de la lista tenga esa fase o ese carril, no se puede borrar directamente. Detalle en
   [Book_List_Phase__c — No se puede borrar si tiene libros](Book_List_Phase__c.md#no-se-puede-borrar-si-tiene-libros)
   y [Book_List_Lane__c — No se puede borrar si tiene libros](Book_List_Lane__c.md#no-se-puede-borrar-si-tiene-libros).
   Código: `force-app/main/default/triggers/BookListPhaseTrigger.trigger`,
   `force-app/main/default/triggers/BookListLaneTrigger.trigger` (→ `LocationHandler`).
9. `## Su libro no se puede borrar (resumen)` — Tipo: restricción de borrado (en
   `Book__c`). Se dispara: al intentar borrar el libro al que apunta `Book__c`. Hace:
   mientras el libro esté en alguna lista, en cualquier estado, no se puede borrar. Detalle
   en [Book__c — No se puede borrar si está en alguna lista](Book__c.md#no-se-puede-borrar-si-está-en-alguna-lista).
   Código: `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`).
10. `## Se borra con su lista (resumen)` — as entry 6 of the phase file («el libro de la
    lista», «aunque tenga diálogos», code
    `force-app/main/default/objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml`).
11. `## Limitación conocida: restaurar un libro de la lista desde la papelera` — as entry 7
    of the phase file, with «el mismo libro o la misma posición», `Unique_Key__c` /
    `Position_Key__c`, Código `force-app/main/default/triggers/BookListItemTrigger.trigger`
    (sin evento after undelete).

#### `docs/behaviour/Book_List_Thread_Item__c.md`

1. `## Claves calculadas por el sistema` — as entry 1 of the item file, with
   `Unique_Key__c` = Id del hilo `|` Id del libro de la lista, and `Order_Key__c` (Clave de
   orden) = Id del hilo `|` orden como entero, «vacía si no hay orden». Código:
   `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→
   `BookListThreadItemHandler`, `BookListNumbering`).
2. `## El libro tiene que ser de la misma lista que el hilo` — Tipo: trigger (before
   insert/update). Se dispara: al crear un libro del hilo, desde la interfaz o por
   API/cargas de datos. Hace: si el libro de la lista (`Item__c`) es de otra lista que el
   hilo (`Thread__c`), impide guardar con «El libro tiene que ser de la misma lista que el
   hilo.» en el campo Libro de la lista; en ese caso no se comprueba si está repetido.
   Código: `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (→
   `BookListThreadItemHandler`).
3. `## Un libro solo una vez en cada hilo` — Tipo: unicidad. Hace: impide guardar si el
   hilo ya tiene ese libro de la lista, con «Este libro ya está en este hilo.» en el campo
   Libro de la lista. El mismo libro de la lista puede estar en varios hilos. Si una misma
   carga lo trae dos veces en el mismo hilo, se guarda el primero y se rechaza el
   siguiente. (Se dispara, Código as entry 2.)
4. `## Orden opcional: entero mayor que 0 y único dentro del hilo` — as entry 4 of the
   phase file, with «un libro del hilo», «dentro del hilo», messages «El orden debe ser un
   número entero mayor que 0.» and «Ya hay un libro con ese orden en este hilo.», plus: «El
   orden es opcional: los vacíos no cuentan, puede haber muchos libros sin orden en el
   mismo hilo.». Código: `force-app/main/default/triggers/BookListThreadItemTrigger.trigger`
   (→ `BookListNumbering`).
5. `## Título del libro` — Tipo: fórmula (entre objetos). Se dispara: cada vez que se
   muestra o se consulta el libro del hilo; no hace falta guardarlo. Hace: `Book_Title__c`
   (Título) muestra el título (`Name`) del libro de su libro de la lista. Si cambia el
   título del libro o el libro del libro de la lista, se ve ya cambiado sin editar el
   registro. No es editable ni se puede cargar por API. Código:
   `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Book_Title__c.field-meta.xml`.
6. `## Se borra con su hilo o con su libro de la lista (resumen)` — Tipo: borrado en
   cascada (master-detail). Se dispara: al borrar su hilo, su libro de la lista o su lista.
   Hace: el libro del hilo se borra con cualquiera de ellos. Detalle en
   [Book_List_Thread__c — Al borrar el hilo se borran sus libros del hilo](Book_List_Thread__c.md#al-borrar-el-hilo-se-borran-sus-libros-del-hilo)
   y [Book_List_Item__c — Al borrarlo se borran sus libros del hilo](Book_List_Item__c.md#al-borrarlo-se-borran-sus-libros-del-hilo).
   Código: `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Thread__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Item__c.field-meta.xml`.
7. `## Limitación conocida: restaurar un libro del hilo desde la papelera` — as entry 7 of
   the phase file, with «el mismo libro de la lista o el mismo orden dentro de su hilo»,
   `Unique_Key__c` / `Order_Key__c`, Código
   `force-app/main/default/triggers/BookListThreadItemTrigger.trigger` (sin evento after
   undelete).

#### `docs/behaviour/Book_List_Item_Link__c.md`

1. `## Libro A y libro B obligatorios` — Tipo: trigger (before insert/update). Se
   dispara: al crear o editar un diálogo, desde la interfaz o por API/cargas de datos.
   Hace: si falta el libro A (`Item_A__c`), impide guardar con «Indica el libro A.» en el
   campo Libro A; si falta el libro B (`Item_B__c`), con «Indica el libro B.» en el campo
   Libro B. Si faltan los dos, se muestran los dos errores a la vez. En la plataforma los
   dos campos son opcionales con «borrar el valor», porque un lookup obligatorio solo admite
   «no permitir borrado» y bloquearía borrar la lista completa: la obligatoriedad la impone
   la app. Código: `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (→
   `BookListItemLinkHandler`).
2. `## Los dos libros son de esta lista y distintos` — Tipo: trigger (before
   insert/update). Hace: si el libro A es de otra lista, impide guardar con «El libro A
   tiene que ser de esta lista.» en Libro A; si lo es el libro B, con «El libro B tiene que
   ser de esta lista.» en Libro B; si A y B son el mismo libro de la lista, con «Un libro no
   puede dialogar consigo mismo.» en Libro B. En Libro B sale solo el primero de: vacío →
   otra lista → el mismo → par repetido. (Se dispara, Código as entry 1.)
3. `## Cada par solo una vez, en cualquier orden` — Tipo: unicidad. Hace: «A dialoga con
   B» es lo mismo que «B dialoga con A». Impide guardar si el mismo par ya está registrado,
   en cualquier orden, con «Estos dos libros ya dialogan en esta lista.» en Libro B. Si una
   misma carga trae el mismo par dos veces, se guarda el primero y se rechaza el siguiente.
   Para comprobarlo, en cada guardado el sistema rellena `Unique_Key__c` (Clave única) con
   el menor `|` el mayor de los Ids de 18 caracteres de los dos libros de la lista (vacía si
   falta uno); cualquier valor escrito a mano o cargado por API se sobrescribe; la marca de
   único es solo una red de seguridad. (Se dispara, Código as entry 1.)
4. `## Títulos A y B` — Tipo: fórmula (entre objetos). Se dispara: cada vez que se muestra
   o se consulta el diálogo. Hace: `Book_A_Title__c` (Título A) y `Book_B_Title__c` (Título
   B) muestran el título del libro de `Item_A__c` y de `Item_B__c`; siempre el actual;
   vacíos si el campo está vacío. No son editables ni se pueden cargar por API. Código:
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_A_Title__c.field-meta.xml`,
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_B_Title__c.field-meta.xml`.
5. `## Sus libros de la lista no se pueden borrar (resumen)` — Tipo: restricción de
   borrado (en `Book_List_Item__c`). Se dispara: al intentar borrar directamente el libro A
   o el libro B. Hace: mientras el diálogo exista, ninguno de los dos se puede borrar
   directamente. Borrar el diálogo no cambia los libros de la lista. Detalle en
   [Book_List_Item__c — No se puede borrar si dialoga con otros](Book_List_Item__c.md#no-se-puede-borrar-si-dialoga-con-otros).
   Código: `force-app/main/default/triggers/BookListItemTrigger.trigger` (→
   `BookListItemHandler`).
6. `## Se borra con su lista (resumen)` — as entry 6 of the phase file («el diálogo», code
   `force-app/main/default/objects/Book_List_Item_Link__c/fields/Book_List__c.field-meta.xml`).
7. `## Limitación conocida: restaurar un diálogo desde la papelera` — as entry 7 of the
   phase file, with «el mismo par», `Unique_Key__c`, Código
   `force-app/main/default/triggers/BookListItemLinkTrigger.trigger` (sin evento after
   undelete).

Where an entry says «(Se dispara, Código as entry N.)», write the full **Tipo**, **Se
dispara**, **Hace**, **Código**, **Desde** bullets, copying the missing ones from entry N.
Where it says «as entry N of the … file», copy that entry's five bullets and apply only the
listed changes.

### 3. `docs/behaviour/Book__c.md` (existing)

- Section `## Al borrar el libro se borran sus Libro-Autor`: in **Hace**, replace the
  sentence «Si el libro tiene algún Libro-Edición, no se puede borrar y sus Libro-Autor
  tampoco se borran (ver [No se puede borrar si tiene ediciones](#no-se-puede-borrar-si-tiene-ediciones)).»
  by «Si el libro tiene algún Libro-Edición o está en alguna lista, no se puede borrar y
  sus Libro-Autor tampoco se borran (ver [No se puede borrar si tiene ediciones](#no-se-puede-borrar-si-tiene-ediciones)
  y [No se puede borrar si está en alguna lista](#no-se-puede-borrar-si-está-en-alguna-lista)).»;
  **Desde** → «003-feat-book-author; ampliado en 005-feat-book-edition y 007-feat-book-list».
- Section `## No se puede borrar si tiene ediciones`: append to **Hace** «Si además está en
  alguna lista, solo se muestra este mensaje; al quitar las ediciones y reintentar, sale el
  de listas.»; **Desde** → «005-feat-book-edition; ampliado en 007-feat-book-list».
- New section, right after it:
  `## No se puede borrar si está en alguna lista` — Tipo: restricción de borrado (trigger
  before delete). Se dispara: al intentar borrar un libro, desde la interfaz o por
  API/cargas de datos. Hace: si al menos un libro de la lista (`Book_List_Item__c`) tiene
  en `Book__c` este libro, en cualquier estado (también Descartado), impide borrarlo con
  «No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes
  de borrarlo.», como error del registro (no de un campo), una sola vez aunque esté en
  varias listas. Sus Libro-Autor tampoco se borran. Si el libro también tiene ediciones,
  sale solo el mensaje de ediciones. La restricción de borrado del campo
  `Book_List_Item__c.Book__c` es solo una red de seguridad. Código:
  `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`,
  `LocationHandler`); `force-app/main/default/objects/Book_List_Item__c/fields/Book__c.field-meta.xml`.
  Desde: 007-feat-book-list.
- Nothing else in `Book__c.md` changes. No recycle-bin entry is added to `Book__c.md` for
  lists (a book in a list cannot be deleted, so it cannot be restored into a conflict).

### 4. Gates

No code changes. Run `scripts/gates/run-lint.sh` and `scripts/gates/run-tests.sh` (they
must stay green). No deploy (nothing under `force-app/` changes).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry checked against the code and metadata it cites; no difference (or STOP
      reported).
- [ ] Seven new files with the template header and the listed sections in order; `Book__c.md`
      changed only as in step 3. Anchor links resolve to existing headings.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy not needed (no `force-app/` change): state it at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None.

## Out of scope for this task

- Any change under `force-app/`. Docs of objects other than the eight listed.
- Solving the recycle-bin limitation.
