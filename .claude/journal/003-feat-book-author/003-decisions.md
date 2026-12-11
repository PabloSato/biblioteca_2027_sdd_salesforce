# Journal 003 — feat/book-author — Decisions

Branch: feat/book-author

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-11 — Plan: decisiones técnicas aprobadas por el propietario

Decisión: (1) Nombres Apex: `AuthorTrigger`, `BookTrigger`, `BookHandler`,
`BookAuthorTrigger`, `BookAuthorHandler` y los tests `AuthorTriggerTest`, `BookTriggerTest`,
`BookAuthorTriggerTest`. (2) Se reutilizan sin cambios `RecordNameUniqueness` (nombre único
del autor) y `LocationHandler.blockDeleteWithChildren` (bloqueo de borrado del autor).
(3) «Un autor solo una vez en cada libro» se comprueba con una consulta Apex, sin campo
`Unique_Key__c`, porque la spec no lo incluye entre los campos de Libro-Autor. (4) El
veredicto sobre sf-admin se apunta al cerrar la tarea 01 en `status.md` como
`sf-admin verdict (task 01): yes|no`; las tareas 03 y 04 lo leen; si sf-admin falla, el agente
principal no corrige su trabajo por su cuenta y avisa. (5) «VV.AA.» va en una tarea aparte
(02), en `data/seed/Author__c.json`. (6) El ajuste de sf-admin a PascalCase ya estaba hecho
(commit `6cce46b`): no lleva tarea. (7) Que el usuario vea el mensaje de borrado en
castellano y no el de Restrict se comprueba con tests Apex (un único error, texto exacto,
individual y masivo) y en la interfaz por el propietario; si gana el de Restrict, se para y se
avisa.
Motivo: dejar las tareas sin elecciones abiertas; cortes verticales por objeto, con el
bloqueo de borrado del autor en la tarea que crea Libro-Autor.
Alternativas descartadas: clase nueva para el bloqueo de borrado; campo clave único en
Libro-Autor; tareas por capas.
Ficheros tocados: .claude/journal/003-feat-book-author/003-plan.md, 003-decisions.md,
tasks/01–05

### 2026-12-11 — Tarea 01: Autor creado por sf-admin; veredicto del propietario

Decisión: (1) `Author__c`, `Alias__c` y `Biography__c` los creó sf-admin; el agente principal
comparó sus tres ficheros con el encargo y no encontró diferencias. (2) El agente principal
añadió `AuthorTrigger` (una sola llamada a `RecordNameUniqueness.enforce` con el mensaje
«Ya existe un autor con ese nombre.»), `AuthorTriggerTest` (9 métodos), el layout, la pestaña
(`Custom83: Pencil`) y los permisos en `LibraryManager`. (3) El propietario verificó en el org
la pestaña, la página del autor y el mensaje de duplicado: todo correcto. (4) Veredicto del
propietario: `sf-admin verdict (task 01): yes`; sf-admin crea también los objetos y campos de
las tareas 03 y 04.
Motivo: el trabajo de sf-admin salió sin diferencias y el propietario lo dio por bueno.
Alternativas descartadas: que el agente principal cree el resto de metadatos declarativos.
Observaciones: el test no pudo ejecutarse en rojo con aserciones (sin `Author__c` no compila);
se escribió antes que el trigger. El dry-run marca como «Changed» objetos y layouts ya
existentes sin que se hayan tocado; no se investigó.
Ficheros tocados: force-app/main/default/objects/Author__c/ (3 ficheros),
classes/AuthorTriggerTest.cls (+meta), triggers/AuthorTrigger.trigger (+meta),
layouts/Author__c-Author Layout.layout-meta.xml, tabs/Author__c.tab-meta.xml,
permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-11 — Tarea 02: «VV.AA.» cargado como dato semilla

Decisión: (1) El autor «VV.AA.» vive en `data/seed/Author__c.json` (un único registro, sin
`Alias__c` ni `Biography__c`) y se cargó en `biblioteca` con
`sf data import tree --files data/seed/Author__c.json --target-org biblioteca`, con la
aprobación expresa del propietario del comando. (2) Antes de la carga la consulta devolvió 0
registros; después, exactamente uno (Id `a07fj00001SqnN4AAJ`). (3) `data/sample/` no se crea.
Motivo: es un dato que la app necesita, no configuración; por eso no es una excepción manual a
«todo como metadatos».
Alternativas descartadas: fichero de plan (`--plan`) o script alrededor de la importación.
Observaciones: el agente lanzó `run-lint.sh` antes de leer `gates.md` (orden incumplido, sin
efecto en el resultado). Lint sin violaciones Critical/High; tests 107/107 y cobertura ≥ 90 %
por clase. No hay cambios en `force-app/`, así que no hubo deploy.
Ficheros tocados: data/seed/Author__c.json

### 2026-12-11 — Tarea 03: objeto «Libro» (`Book__c`) con título obligatorio y recortado

Decisión: (1) `sf-admin` creó el objeto y los 5 campos (`Subtitle__c`, `Synopsis__c`,
`Is_Comic__c`, `Tags__c`, `Reading_Status__c`); el XML salió a mano (sin generadores) y se
comparó con la asignación sin diferencias. (2) `BookHandler.trimAndRequireTitle` recorta el
`Name` y, si queda en blanco, añade «El título es obligatorio.» sobre `Name`; sin unicidad,
sin consultas ni DML. (3) `Reading_Status__c` no lleva Apex de valor por defecto: `Pending`
viene del global value set `ReadingStatus` y el test lo confirmó. (4) `Reading_Status__c`
(obligatorio) no tiene `fieldPermissions` en `LibraryManager`; el deploy lo aceptó. (5) Layout
sin related lists (la lista «Autores» llega en la tarea 04).
Motivo: es lo que fija la tarea; el veredicto de sf-admin de la tarea 01 era «yes».
Alternativas descartadas: defaulting en Apex del estado de lectura; unicidad del título.
Observaciones: en rojo fallaron los 3 tests de título en blanco; `titleIsStoredTrimmed` y
`readingStatusDefaultsToPending` ya pasaban sin código (la plataforma recorta el `Name` y el
value set aporta el valor por defecto), pero el handler recorta igualmente, como pide la
tarea. Lint sin Critical/High; tests 117/117, cobertura ≥ 90 % por clase; deploy
`Succeeded`. El propietario verificó en el org tab, formulario, mensaje y títulos repetidos.
Ficheros tocados: objects/Book__c/ (6 ficheros), classes/BookHandler.cls y
BookTriggerTest.cls (+meta), triggers/BookTrigger.trigger (+meta),
layouts/Book__c-Book Layout.layout-meta.xml, tabs/Book__c.tab-meta.xml,
permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-11 — Tarea 04: vínculo «Libro-Autor» (`Book_Author__c`), un vínculo por pareja y bloqueo de borrado de Autor

Decisión: (1) `sf-admin` creó el objeto (maestro-detalle con `Book__c`, `sharingModel`
ControlledByParent) y los campos `Book__c`, `Author__c` (Lookup, Restrict) y `Role__c`
(picklist restringido, `Author` por defecto); XML a mano y comparado con la asignación sin
diferencias. (2) `BookAuthorHandler.enforceOneLinkPerAuthorAndBook` rechaza con «Este autor
ya está en este libro.» sobre `Author__c`, dentro del lote (gana el primero) y contra la base
de datos con una sola consulta en user mode. (3) `AuthorTrigger` gana `before delete` y
reutiliza `LocationHandler.blockDeleteWithChildren` sin cambios: el mensaje en español llega
en un solo error, en lote y de uno en uno. (4) Layouts: lista «Autores» (Autor, Rol) en Libro,
lista «Libros» (Libro, Rol) en Autor y layout propio de Libro-Autor; `LibraryManager` con CRED
sobre `Book_Author__c` y sin permisos de campo (campos obligatorios).
Motivo: es lo que fija la tarea; el veredicto de sf-admin de la tarea 01 era «yes».
Desviaciones: (a) El auto number de `Name` empieza en `LA-0000` en la org, no en `LA-0001`
como decía la spec. El propietario decidió dejarlo así (opción 1). El test `nameIsAutoNumber`
acepta `LA-\d{4,}` (en el contexto de test salía `LA-100000`). (b) En los tests, las
actualizaciones usan un registro nuevo con `Id` y el campo cambiado, porque Apex no deja
reenviar `Book__c` (maestro-detalle no reparentable); `bookCannotBeChanged` simula la
llamada de API con `JSON.deserialize` porque Apex lanza `Field is not writeable`. (c) Las
consultas de comprobación de los tests de borrado de `AuthorTriggerTest` usan `LIMIT 1`.
Alternativas descartadas: `startingNumber` 1 en el `nameField` (riesgo de que la plataforma no
lo permita con registros existentes).
Observaciones: en rojo fallaron 10 de 137 tests (entre ellos los de borrado, que mostraban el
mensaje de Restrict de la plataforma antes de añadir `before delete`). Lint sin Critical/High;
tests 137/137, cobertura ≥ 90 % por clase; deploy `Succeeded` (77/77). `LocationHandler` y
`RecordNameUniqueness` sin cambios. El propietario verificó en el org listas relacionadas,
página Libro-Autor, mensajes y permisos.
Ficheros tocados: objects/Book_Author__c/ (4 ficheros), classes/BookAuthorHandler.cls y
BookAuthorTriggerTest.cls (+meta), classes/AuthorTriggerTest.cls,
triggers/BookAuthorTrigger.trigger (+meta), triggers/AuthorTrigger.trigger,
layouts/Book_Author__c-Book Author Layout.layout-meta.xml, layouts/Book__c-Book Layout y
Author__c-Author Layout, permissionsets/LibraryManager.permissionset-meta.xml

### Tarea 05 — documentation (2026-12-11)

Decisión: se documentan en `docs/behaviour/` tres ficheros nuevos (`Book__c.md`, `Author__c.md`,
`Book_Author__c.md`) con las entradas literales de la tarea. Las entradas que tocan otro objeto
(borrado en cascada del libro y bloqueo de borrado del autor) se repiten resumidas en
`Book_Author__c.md` con enlace al detalle. No se documentan pestañas, layouts, permisos ni el
seed «VV.AA.».
Observaciones: antes de escribir se comprobó cada entrada contra triggers, handlers,
`RecordNameUniqueness`, `LocationHandler`, campos y `ReadingStatus`: sin diferencias. Lint sin
Critical/High; tests 137/137, cobertura ≥ 90 % por clase; deploy no aplica (nada en `force-app/`).
Ficheros tocados: docs/behaviour/Book__c.md, Author__c.md, Book_Author__c.md
