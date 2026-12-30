# Journal 026 — feat/saga-number-range — Decisions

Branch: feat/saga-number-range

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-30 — Columnas de la lista de libros de la ficha de la saga (tarea 01)

La lista conserva «Nº en la saga» y añade justo después «Números en la saga». El deploy rechazó
ordenar por `Saga_Number__c` sin mostrarlo como columna («The sort field: Saga_Number__c is not a
displayed field in the related list»). Descartado: perder el orden por número, dejar la lista sin el
rango y ordenar por el texto (el `10` quedaría antes que el `2`). Decisión del propietario. La vista
`All` sí sustituye la columna.

### 2026-12-30 — Cero inicial en `Saga_Number_Range__c` (tarea 01)

En una fórmula, `TEXT()` devuelve `.5` para 0.5, sin el cero. La fórmula antepone `0` cuando el
texto empieza por `.`, en los dos números, y cambia el punto por coma. Lo detectó el test de C7; se
corrigió la fórmula, no el test.

### 2026-12-30 — Test de «solo espacios» en verde antes de implementar (tarea 02)

La tarea esperaba que todos los tests nuevos fallaran. «Una casilla solo con espacios cuenta como
vacía» no cambia, así que su test ya pasaba. Se mantiene porque, al pasar la casilla a texto, una
implementación podría tratar los espacios como error de formato. Aprobado en el Gate A.
