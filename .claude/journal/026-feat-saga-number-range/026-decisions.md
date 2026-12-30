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

### 2026-12-30 — Hallazgos de la revisión que no se arreglan (tarea 03)

Aprobado por el propietario en los Gates A y B. No hubo ningún arreglo.

- Ordenar la vista `All` por «Números en la saga» ordena como texto (1, 10, 11, 2, 3): falso
  positivo como defecto, porque la spec lo pide y ya estaba aceptado.
- La lista de la saga añade «Números en la saga» sin quitar «Nº en la saga»: ya aprobado en la
  tarea 01 (ver la primera entrada).
- Los libros ya guardados se ven en las listas sin ceros de más: no se cambia, la spec pide ese
  formato.
- «Tests en verde y todo desplegado» no se comprueba leyendo: las tareas 01 y 02 están
  desplegadas y la suite completa corre en el pre-push.
- `docs/behaviour/` aún describe las reglas sin rango: lo hace la tarea 05, que ya lo cubre.

### 2026-12-30 — Mutación: un test para cada superviviente (tarea 04)

Aprobado por el propietario en los Gates A y B. De 15 mutantes en `BookHandler` sobrevivieron 4 y
los 4 recibieron un test en `BookTriggerTest`; al relanzarlos, todos mueren. Ningún fallo en el
código.

- 5: un libro sin saga con el rango al revés muestra el error de falta de saga, no el de orden.
- 6: el rango `0-0` se rechaza.
- 13: el 0 no se puede repetir en una saga.
- 15: dos libros con el mismo rango al revés en una carga reciben solo el error de orden. La spec no
  lo menciona; se cubre como el caso equivalente de los números negativos.

Lógica sin mutantes y sin test nuevo: `Saga_Number_End__c` en `BookService.BOOK_FIELDS` ya lo
comprueba `createBookKeepsBothSagaNumbers`; las comprobaciones de vacío de `isMalformedRange` no
cambian el resultado, según la documentación de Apex sobre comparar con un vacío (no comprobado en
la org).
