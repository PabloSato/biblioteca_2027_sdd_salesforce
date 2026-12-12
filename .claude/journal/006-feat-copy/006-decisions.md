# Journal 006 — feat/copy — Decisions

Branch: feat/copy

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-12 — Fase 2: las copias de prueba consumen C-00001…C-00003

Decision: se acepta que las tres copias de prueba «PRUEBA 006» que crea el agente en la org
(tarea 01) se queden con `C-00001`, `C-00002` y `C-00003`. Al borrarlas el contador no
vuelve atrás: la primera copia real del dueño será `C-00004` o posterior. La tarea 01
comprueba que las copias de prueba salen como `C-00001`…`C-00003`. Si los tests Apex
(tareas 02 y 03) también consumen números del contador de la org, se informa al dueño sin
tocar nada.
Why: la spec pide a la vez «la primera copia es `C-00001`» y crear copias de prueba en la
org; el dueño eligió aceptar el salto.
Alternatives rejected: reiniciar el contador con un nuevo deploy de `startingNumber` (no
está comprobado que funcione); reabrir la spec para cambiar la comprobación.
Files touched: `.claude/journal/006-feat-copy/tasks/01-copy-object.md`.
