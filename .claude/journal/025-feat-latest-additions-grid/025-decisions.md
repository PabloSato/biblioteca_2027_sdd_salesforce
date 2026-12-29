# Journal 025 — feat/latest-additions-grid — Decisions

Branch: feat/latest-additions-grid

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-29 — Columnas según el ancho de la tarjeta

Decision: 6, 4, 3 o 2 portadas por fila según el ancho interior de la tarjeta (desde 760, 500 y 370px).
Why: el dueño pide que se recalcule con el ancho del componente; 12 se divide exacto entre esos números y no quedan filas incompletas.
Alternatives rejected: la fórmula `auto-fill` con mínimo de 132px de la issue #45, que en ventanas de menos de unos 1.300px daba 5 + 5 + 2.
Files touched: ninguno todavía (tarea 01)

### 2026-12-29 — Rejilla con `@container` en `.card` (tarea 01)

Decision: `.card` es el contenedor (`container-type: inline-size`); 2 columnas por defecto y 3, 4 y 6 con `@container (min-width)`. Columnas `minmax(0, 1fr)` y `overflow-wrap: anywhere` en `.name`. El límite de Apex es la constante `MAX_CARDS`.
Why: `@container` mide la caja de contenido de la tarjeta, que es el ancho interior de la spec; `minmax(0, …)` y el corte de palabra impiden que un título largo ensanche una columna. La org acepta `@container` (deploy correcto).
Alternatives rejected: media queries, que miden la pantalla y no la tarjeta.
Files touched: `LatestAdditionsController.cls`, `LatestAdditionsControllerTest.cls`, `latestAdditions.css`, `latestAdditions.test.js`

### 2026-12-29 — Aviso de jsdom en Jest (tarea 01)

Decision: se deja el `console.error` «Could not parse CSS stylesheet» que sale al ejecutar los tests de `latestAdditions`.
Why: los 26 tests pasan; se atribuye a que jsdom no entiende `@container`, sin haberlo aislado.
Alternatives rejected: silenciar la consola en el test, que ocultaría otros errores.
Files touched: ninguno

### 2026-12-29 — Revisión de la rama sin arreglos (tarea 02)

Decision: no se arregla nada. `code-reviewer` no dio hallazgos. Descartados: (1) `overflow-wrap: anywhere` sin pedir, ya aprobado en la tarea 01; (2) y (3) `@container` en la org y en pantalla, ya aprobado con el deploy de la tarea 01 y la spec («la rejilla se da por buena si el deploy pasa»); (4) y (5) tests en verde y deploy sin comprobar por el revisor, falsos positivos porque constan de la tarea 01; (6) spec 018 sin contrastar, falso positivo porque el diff no toca HTML ni JS, en Apex solo cambian el límite y los comentarios y en CSS solo la rejilla y el corte de palabra.
Why: ningún hallazgo señala un fallo del código frente a la spec.
Alternatives rejected: repetir tests o deploy, sin ningún cambio que comprobar.
Files touched: ninguno
