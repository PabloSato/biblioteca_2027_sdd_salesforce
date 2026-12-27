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

### 2026-12-26 — `bookSearch` con campos nativos, lupa y «x» con `lightning-icon`

Decision: `bookSearch` deja `lightning-card`, `lightning-layout`, `lightning-input`,
`lightning-combobox` y `lightning-button` y usa una `<section class="card">` con `<h2>`, un
`<input type="search">`, dos `<select>` con `<label for>` y botones nativos. La lupa
(`utility:search`) y la «x» (`utility:clear`) son `lightning-icon` de tamaño `x-small` y gris
estándar de SLDS; la lupa es decorativa y la «x» es un `<button aria-label="Borrar texto">`
que solo existe con texto. El campo escucha `input`, así que busca tecla a tecla con los
300 ms de siempre. La «x» propia del navegador se oculta con
`::-webkit-search-cancel-button`. La «x» llama a `applyText("")`, la misma lógica que borrar a
mano, deja los filtros como están y devuelve el foco al campo. Cada `<option>` lleva `selected`
según el valor actual, así «Todas» y «Todos» salen elegidos al cargar y tras «Borrar
búsqueda». El contador pasa a la clase `count`. Cada libro mide 190px como máximo.
Se quedan `lightning-spinner` y los avisos de error SLDS. `bookSearch.css` importa
`c/libraryTheme`.
Why: los styling hooks `--slds-c-*` y sobrescribir el interior de componentes base no están
soportados en SLDS 2 (decisión del propietario).
Alternatives rejected: `lightning-input` con estilos encima; `type="text"` en el campo.
Files touched: `force-app/main/default/lwc/bookSearch/bookSearch.html`, `.js`, `.css` (nuevo),
`__tests__/bookSearch.test.js`.

### 2026-12-26 — Tamaño y gris de la lupa y de la «x» de `bookSearch`

Decision: el spec dice «el tamaño y el gris que tienen ahora» sin números, y esos iconos los
dibujaba `lightning-input` por dentro, así que el código no los daba. Se usa `x-small` (14px)
y el gris estándar de SLDS, fuera de `libraryTheme`. Aprobado por el propietario. No se puede
comprobar contra el aspecto de hoy hasta su revisión final.
Why: es un valor que faltaba en el spec, no un detalle de cómo programarlo.
Alternatives rejected: rellenar el valor sin preguntar.
Files touched: ninguno.

### 2026-12-26 — Eventos `CustomEvent` en los helpers de `bookSearch.test.js`

Decision: los helpers `type` y `choose` disparan `new CustomEvent("input" | "change", { bubbles: true })`
y no `new Event(...)`. Los helpers asertan que el elemento existe, para que el rojo sea en
aserciones. Tras el primer lint salieron dos avisos Moderate `prefer-custom-event` míos; se
arreglaron y se repitieron Jest y lint.
Why: `new Event` daba Moderate nuevos en el lint, y un rojo con `TypeError` no distingue un
test mal escrito de un componente que no cumple el spec.
Alternatives rejected: dejar los avisos porque no bloquean el gate.
Files touched: `force-app/main/default/lwc/bookSearch/__tests__/bookSearch.test.js`.

### 2026-12-26 — Avisos Low aceptados en `bookSearch.css`

Decision: `run-lint.sh` da avisos Low `no-hardcoded-values-slds2` en `bookSearch.css`, por el
mismo motivo que en `addRecords.css` y `latestAdditions.css`: el spec exige las medidas del
cliente tal cual. Sin Critical ni High. El único Moderate de `bookSearch` es el
`no-inline-disable` de `bookSearch.js`, que ya existía (el `eslint-disable` del temporizador).
Why: decisión del spec; no es un defecto.
Alternatives rejected: sustituir las medidas por hooks de SLDS 2.
Files touched: ninguno.

### 2026-12-26 — Sin cambios en `docs/behaviour/`

Decision: la rama no cambia nada de lo que pasa al guardar o borrar un registro, así que
`docs/behaviour/` no cambia. `git diff develop...HEAD --stat -- force-app` lista 15 ficheros:
la plantilla `appHomeHeaderTwoColumnsRightSidebar`, los LWC `addRecords`, `bookSearch` y
`latestAdditions` con sus tests, y `libraryTheme`. No hay `.cls`, `.trigger`, objetos, campos,
validaciones ni flows. `git diff develop...HEAD --stat -- docs/behaviour` sale vacío.
Why: la feature es solo de aspecto (spec).
Alternatives rejected: ninguna.
Files touched: ninguno.
