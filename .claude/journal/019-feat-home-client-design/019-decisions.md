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

### 2026-12-26 — Distribución de la plantilla con flexbox y CSS propio del bundle

Decision: `appHomeHeaderTwoColumnsRightSidebar` sustituye `lightning:layout` (con
`padding="around-small"` y proporciones 8/4) por HTML nativo y un `.css` del bundle con
solo medidas. Contenedor `max-width: 1360px`, centrado, `padding: 0 24px`,
`box-sizing: border-box`, `gap: 24px`. Fila con `flex-wrap` y `align-items: flex-start`;
izquierda `flex: 999 1 560px; min-width: 0`, derecha `flex: 1 1 260px`. Sin `@media`: la
derecha baja sola cuando no caben. Sin padding vertical, porque el spec no lo pide.
Why: `lightning:layout` añade márgenes de SLDS que alteran las medidas del cliente.
Alternatives rejected: estilos en línea en el `.cmp`; `@media` para el cambio a una columna.
Files touched: `force-app/main/default/aura/appHomeHeaderTwoColumnsRightSidebar/appHomeHeaderTwoColumnsRightSidebar.cmp`, `.css` (nuevo).

### 2026-12-26 — Avisos Low de hardcoded values aceptados en la plantilla

Decision: `run-lint.sh` da 4 avisos Low `no-hardcoded-values-slds2` en el `.css` de la
plantilla (`100%`, `1360px`, `24px`). Se aceptan: el spec exige las medidas del cliente tal
cual, sin sustituirlas por valores de SLDS, y el gate solo bloquea Critical y High.
Why: decisión del spec; no es un defecto.
Alternatives rejected: usar `--slds-g-spacing-5` para los 24px.
Files touched: ninguno.

### 2026-12-26 — `addRecords` con HTML nativo y colores por variables de `libraryTheme`

Decision: `addRecords` deja `lightning-card` y `lightning-button` y usa una `<section class="card">`
con un `<h2 class="title">` y tres `<button type="button">` en un contenedor flex en columna
con `gap: 12px`. «Nuevo libro» y «Nueva edición» llevan `disabled`; «Nueva copia» mantiene
`onclick={handleNewCopy}`. Foco con `:focus-visible` (2px sólido, `outline-offset: 2px`);
`cursor: pointer` en activos y `cursor: default` en desactivados; ningún `:hover` cambia
colores. `libraryTheme` declara las 11 variables en `:host`, con `libraryTheme.js-meta.xml`
(`apiVersion` 68.0, `isExposed` false) y sin `.js`. `addRecords.css` lo importa con
`@import 'c/libraryTheme'`. `addRecords.js` no cambia.
Why: los styling hooks `--slds-c-*` y sobrescribir el interior de componentes base no están
soportados en SLDS 2 (decisión del propietario); un módulo de solo CSS no necesita `.js`.
Alternatives rejected: `lightning-card` y `lightning-button` con estilos encima.
Files touched: `force-app/main/default/lwc/libraryTheme/libraryTheme.css`,
`libraryTheme.js-meta.xml` (nuevos); `lwc/addRecords/addRecords.html`, `addRecords.css`
(nuevo), `__tests__/addRecords.test.js`.

### 2026-12-26 — `moduleNameMapper` de Jest para `c/libraryTheme`

Decision: `jest.config.js` añade `moduleNameMapper` con
`'^c/libraryTheme$'` → `<rootDir>/force-app/main/default/lwc/libraryTheme/libraryTheme.css`,
conservando el `moduleNameMapper` de `jestConfig`. Aprobado por el propietario.
Why: el resolver de `sfdx-lwc-jest` solo prueba las extensiones `ts`, `js` y `html` para
`c/`, así que el `@import 'c/libraryTheme'` fallaba con «Cannot find module». Se confirmó
ejecutando el Jest. Las tareas 03 y 04 importan el mismo módulo y no necesitan otro cambio,
porque el mapeo es global.
Alternatives rejected: un `libraryTheme.js` vacío (el módulo se definió como solo CSS).
Files touched: `jest.config.js`.

### 2026-12-26 — Avisos Low de hardcoded values aceptados en `addRecords.css`

Decision: `run-lint.sh` da 16 avisos Low `no-hardcoded-values-slds2` en `addRecords.css`
(tamaños de letra, interlineados, márgenes, radios, bordes, pesos). Se aceptan por el mismo
motivo que en la plantilla: el spec exige las medidas del cliente tal cual. Sin Critical ni
High. `libraryTheme.css` no genera ninguno.
Why: decisión del spec; no es un defecto.
Alternatives rejected: sustituir las medidas por hooks de SLDS 2.
Files touched: ninguno.

### 2026-12-26 — `latestAdditions` con pestañas nativas y teclado propio

Decision: `latestAdditions` deja `lightning-card`, `lightning-tabset` y `lightning-layout` y
usa una `<section class="card">` con `<h2>`, un `role="tablist"` (`aria-label="Últimos añadidos"`)
de `<button role="tab">` y un `role="tabpanel"` por pestaña, ligados con `aria-controls` y
`aria-labelledby`. La pestaña activa es el campo `activeValue`, que vale `books` en cada
`connectedCallback` (no se recuerda la última). Solo la activa tiene `tabindex="0"`; las demás
`-1`. Los paneles inactivos llevan el atributo `hidden` y siguen en el DOM, así que las tres
llamadas a Apex se hacen al montar, como antes. `keydown` en el `tablist`: flecha derecha o
abajo avanza, izquierda o arriba retrocede, con vuelta circular; cualquier otra tecla se
ignora y no se llama a `preventDefault`. El foco pasa a la pestaña nueva en
`renderedCallback`, con la marca `focusPending`. La fila de pestañas tiene `overflow-x: auto`,
`flex: 0 0 auto` por pestaña y la barra de desplazamiento oculta; las inactivas llevan un
borde inferior transparente de 3px para que la activa no mueva nada. Cuadrícula con
`repeat(auto-fill, minmax(132px, 1fr))` y `gap: 24px 20px`, sin `@media`. Colores solo con
`var(--library-color-*)`; `latestAdditions.css` importa `c/libraryTheme`.
Why: los styling hooks `--slds-c-*` y sobrescribir el interior de componentes base no están
soportados en SLDS 2 (decisión del propietario).
Alternatives rejected: `lightning-tabset` con estilos encima; ocultar los paneles inactivos
sin renderizarlos.
Files touched: `force-app/main/default/lwc/latestAdditions/latestAdditions.html`, `.js`,
`.css`, `__tests__/latestAdditions.test.js`.

### 2026-12-26 — Rojo de la tarea 03 endurecido para que falle en aserciones

Decision: en el primer rojo, J1–J11 fallaban con `TypeError` (elemento `null` o `undefined`)
y no en una aserción. Se añadieron comprobaciones de existencia en los helpers `tabButton` y
`tabElement` y en J1 y J11, y el rojo se repitió: 23 de 23 fallaron en `expect`. Cada helper
asierta que el elemento existe antes de usarlo.
Why: la tarea pide «rojo por aserción»; un `TypeError` no distingue un test mal escrito de un
componente que no cumple el spec. Decisión del propietario.
Alternatives rejected: aceptar el rojo con `TypeError` porque el motivo era el esperado.
Files touched: `force-app/main/default/lwc/latestAdditions/__tests__/latestAdditions.test.js`.

### 2026-12-26 — Avisos Low de hardcoded values aceptados en `latestAdditions.css`

Decision: `run-lint.sh` da avisos Low `no-hardcoded-values-slds2` en `latestAdditions.css`
(medidas, pesos, interlineados, radios y bordes). Se aceptan por el mismo motivo que en
`addRecords.css`: el spec exige las medidas del cliente tal cual. Sin Critical ni High. No se
leyó el tramo de avisos Moderate de la salida, que es de otros archivos que ya existían.
Why: decisión del spec; no es un defecto.
Alternatives rejected: sustituir las medidas por hooks de SLDS 2.
Files touched: ninguno.
