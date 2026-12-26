# Journal 019 — feat/home-client-design — Decisions

Branch: feat/home-client-design

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-26 — Nombre del módulo de colores y de sus variables

Decision: el módulo LWC de solo CSS se llama `libraryTheme`. Variables:
`--library-color-text` (#16233a), `--library-color-text-muted` (#44506a),
`--library-color-brand` (#0b57a4), `--library-color-surface` (#ffffff),
`--library-color-border` (#cfd6e2), `--library-color-field-border` (#76829a),
`--library-color-divider` (#dfe4ec), `--library-color-focus` (#0b57a4),
`--library-color-disabled-background` (#f3f3f3), `--library-color-disabled-border`
(#c9c9c9), `--library-color-disabled-text` (#747474). El texto blanco de «Nuevo libro» usa
`--library-color-surface`.
Why: los nombres son decisión del propietario; aprobados en la fase 2. No había en
`force-app/` ningún módulo de CSS ni variable de color reutilizable.
Alternatives rejected: una variable propia para el texto blanco del botón principal.
Files touched: ninguno (fase 2).
