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
