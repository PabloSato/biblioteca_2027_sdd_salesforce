# Journal 007 — feat/book-list — Decisions

Branch: feat/book-list

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-13 — Nombres Apex y división en tareas (Fase 2)

Decision: el propietario aprueba los nombres Apex: triggers `BookListTrigger`,
`BookListPhaseTrigger`, `BookListLaneTrigger`, `BookListThreadTrigger`,
`BookListItemTrigger`, `BookListThreadItemTrigger`, `BookListItemLinkTrigger`; clases
`BookListNumbering` (compartida: entero > 0, clave de número y su unicidad),
`BookListItemHandler`, `BookListThreadItemHandler`, `BookListItemLinkHandler`; tests
`BookListTriggerTest`, `BookListPhaseTriggerTest`, `BookListLaneTriggerTest`,
`BookListThreadTriggerTest`, `BookListItemTriggerTest`, `BookListThreadItemTriggerTest`,
`BookListItemLinkTriggerTest`; el bloqueo de borrado del libro se prueba en el
`BookTriggerTest` existente. Se reutilizan sin cambios `RecordNameUniqueness` y
`LocationHandler`; `BookHandler` gana un método (tarea 05). Ocho tareas: lista, fase,
carril e hilo, libro de la lista, bloqueo de borrado del libro, libro del hilo, diálogo,
documentación.
Why: el `status.md` pedía preguntar los nombres en la Fase 2; la división es vertical (cada
tarea pasa las comprobaciones sola).
Alternatives rejected: comprobar «entero mayor que 0» con reglas de validación (como
`Edition__c.Pages_Positive_Integer`): se hace en Apex para que «no válido antes que
repetido» viva en un solo sitio y no depender de si las reglas de validación se ejecutan
cuando el trigger ya ha marcado error en otro campo (no comprobado en esta org).
Files touched: `.claude/journal/007-feat-book-list/007-plan.md`,
`.claude/journal/007-feat-book-list/tasks/`

### 2026-12-13 — Tarea 01: objeto Lista, nombre único y acceso

Decision: se entrega `Book_List__c` («Lista») con `Description__c` y `Version__c`;
`BookListTrigger` (before insert/update) llama a `RecordNameUniqueness.enforce` sin
cambiarla; tab «Listas» (`Custom18: Form`), layout «Información» (Nombre, Versión,
Descripción, sin listas relacionadas) y permisos en `LibraryManager`. Resultado: lint sin
Critical/High, 234/234 tests, cobertura ≥ 90 % por clase, despliegue correcto y retrieve
de layout y tab coincidente. El rojo previo fue el de la tabla (6 por aserción, 8 que ya
pasaban).
Why: es la base de las tareas 02–07; el nombre único funciona igual que en `Collection__c`.
Alternatives rejected: ninguna.
Deviations: `sf-admin` añadió un `<description>` en español a cada uno de los tres
ficheros de metadatos (objeto y dos campos), que el encargo no pedía; el propietario
aprobó el Gate B con ello. Salesforce añade solo una sección vacía `CustomLinks` al layout
al recuperarlo: es normal, no se versiona.
Files touched: `force-app/main/default/objects/Book_List__c/`,
`force-app/main/default/triggers/BookListTrigger.trigger` (+ meta),
`force-app/main/default/classes/BookListTriggerTest.cls` (+ meta),
`force-app/main/default/tabs/Book_List__c.tab-meta.xml`,
`force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`
