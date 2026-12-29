# Journal 025 — feat/latest-additions-grid — Decisions

Branch: feat/latest-additions-grid

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-29 — Columnas según el ancho de la tarjeta

Decision: 6, 4, 3 o 2 portadas por fila según el ancho interior de la tarjeta (desde 760, 500 y 370px).
Why: el dueño pide que se recalcule con el ancho del componente; 12 se divide exacto entre esos números y no quedan filas incompletas.
Alternatives rejected: la fórmula `auto-fill` con mínimo de 132px de la issue #45, que en ventanas de menos de unos 1.300px daba 5 + 5 + 2.
Files touched: ninguno todavía (tarea 01)
