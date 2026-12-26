# Task 01 — Distribución de la página en la plantilla

Branch: feat/home-client-design
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

La plantilla Aura `appHomeHeaderTwoColumnsRightSidebar` coloca las tres regiones de
`Library_Home` con las medidas del cliente, sin poner colores ni fondo.

## Context (spec slice)

Copiado del spec (`019-spec.md`). El ejecutor no necesita abrir el spec.

- Medidas y colores del cliente tal cual: sin redondear ni sustituir por valores de SLDS.
- Contenido centrado, 1360px de ancho máximo, incluidos 24px de margen interior a cada lado.
- 24px de separación entre bloques, en vertical y en horizontal.
- Arriba, `bookSearch` (`region1`) a todo el ancho del contenido.
- Debajo, dos columnas alineadas por arriba: izquierda `latestAdditions` (`region2`,
  `flex: 999 1 560px`, `min-width: 0`), derecha `addRecords` (`region3`, `flex: 1 1 260px`),
  unos 260px.
- Si no caben las dos, la derecha baja debajo y ambas ocupan todo el ancho. Tiene que verse
  bien en móvil.
- La plantilla solo coloca: no pone colores ni fondo.
- La cabecera estándar «Inicio» (con su icono) y el color de fondo de la página son de
  Salesforce; no se ocultan ni se cambian con CSS.
- No se sobrescriben las clases internas de los componentes base de Lightning, ni se usan
  styling hooks de componente (`--slds-c-*`): no están soportados en SLDS 2 (comprobado por
  el propietario).
- Lo visual se da por bueno si el deploy pasa: el propietario no lo verifica a mano.

## Files to read

- `force-app/main/default/aura/appHomeHeaderTwoColumnsRightSidebar/appHomeHeaderTwoColumnsRightSidebar.cmp` — lo cambia.
- `force-app/main/default/aura/appHomeHeaderTwoColumnsRightSidebar/appHomeHeaderTwoColumnsRightSidebar.design` — regiones; no debería cambiar.
- `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml` — usa la plantilla; no cambia.

## Work order

- La plantilla conserva su nombre, su interfaz `lightning:appHomeTemplate`, sus tres
  regiones (`region1`, `region2`, `region3`) con los mismos nombres y su `.design`. La
  FlexiPage no cambia.
- Distribución exactamente como en el Context, sin márgenes ni separaciones añadidos por
  SLDS que cambien esas medidas.
- Ningún color, fondo ni borde en la plantilla.
- Sin Apex ni Jest: es un componente Aura sin lógica.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Revisión del diff: solo cambia el bundle de la plantilla; regiones, interfaz y
      `.design` iguales; ningún color ni fondo; medidas como en el Context.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Los tres LWC (tareas 02–04) y el módulo de colores (tarea 02).
- La FlexiPage, la pestaña, la app; `docs/behaviour/`.
