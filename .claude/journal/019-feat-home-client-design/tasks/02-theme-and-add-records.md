# Task 02 — Módulo de colores `libraryTheme` y aspecto de «Añadir»

Branch: feat/home-client-design
Depends on: none
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Crear el módulo LWC de solo CSS `libraryTheme` con todos los colores de la página y dar a
`addRecords` el aspecto del cliente, con tarjeta y botones nativos, sin cambiar su
comportamiento.

## Context (spec slice)

Copiado del spec (`019-spec.md`). El ejecutor no necesita abrir el spec.

### Colores

- Todos los colores que aplican los tres componentes de la home (`bookSearch`,
  `latestAdditions`, `addRecords`) salen de variables CSS de un único módulo LWC de solo
  CSS, que importan los tres. Ningún componente escribe un color suelto. El cliente puede
  cambiarlos más adelante.
- Colores que traen los componentes de Salesforce que se mantienen (rojo de los avisos de
  error, spinner, gris de los iconos): se quedan como están y fuera del módulo.
- Nombres (propietario, fase 2): módulo `libraryTheme`; variables:

| Variable                              | Uso                                                                                     | Valor   |
| ------------------------------------- | --------------------------------------------------------------------------------------- | ------- |
| `--library-color-text`                | Texto principal                                                                         | #16233a |
| `--library-color-text-muted`          | Etiquetas de campos y pestañas inactivas                                                | #44506a |
| `--library-color-brand`               | Azul de botones y pestaña activa                                                        | #0b57a4 |
| `--library-color-surface`             | Fondo de tarjetas, campos y botones con borde; también el texto blanco de «Nuevo libro» | #ffffff |
| `--library-color-border`              | Borde de tarjetas y línea bajo las pestañas                                             | #cfd6e2 |
| `--library-color-field-border`        | Borde de los campos                                                                     | #76829a |
| `--library-color-divider`             | Línea entre filtros y resultados                                                        | #dfe4ec |
| `--library-color-focus`               | Foco                                                                                    | #0b57a4 |
| `--library-color-disabled-background` | Fondo de botón desactivado                                                              | #f3f3f3 |
| `--library-color-disabled-border`     | Borde de botón desactivado                                                              | #c9c9c9 |
| `--library-color-disabled-text`       | Texto de botón desactivado                                                              | #747474 |

### Letra, foco y ratón (comunes a los tres componentes)

- Letra: `system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif`; 15px; interlineado 1.4;
  texto #16233a, salvo donde se diga otra cosa.
- Foco: contorno de 2px sólido, color «Foco», separado 2px del control. Solo se ve al
  navegar con teclado, no al pulsar con el ratón.
- Ratón: sobre lo que se puede pulsar, el cursor pasa a mano. Ningún color cambia al pasar
  el ratón. Los botones desactivados no reaccionan al ratón.

### Tarjeta (los tres componentes)

- Fondo #ffffff, borde de 1px #cfd6e2, esquinas de 8px, 24px de margen interior. Todo el
  contenido empieza en el mismo margen izquierdo.

### addRecords

- Título «Añadir»: 20px, negrita, interlineado 1.2, con 20px hasta el primer botón.
- Tres botones a todo el ancho de la tarjeta, 12px entre ellos, en este orden: «Nuevo
  libro», «Nueva edición», «Nueva copia». 48px de alto mínimo, 16px de margen interior
  lateral, peso 600, borde de 1px, esquinas de 6px.
- «Nuevo libro» (principal): fondo y borde #0b57a4, texto #ffffff. Los otros dos: fondo
  #ffffff, texto y borde #0b57a4.
- Desactivados («Nuevo libro» y «Nueva edición», hoy): mismo tamaño y forma que activos;
  fondo #f3f3f3, borde de 1px #c9c9c9 y texto #747474. Su aspecto activo queda preparado
  para cuando se conecten: basta con dejar de estar desactivados.
- Comportamiento, igual que hoy (spec 018): «Nuevo libro» y «Nueva edición» desactivados,
  no reaccionan al pulsarlos y no llevan texto ni tooltip que explique por qué. «Nueva
  copia» abre el formulario estándar de alta de Copia, sin valores por defecto.

### Restricciones

- Tarjeta y botones en HTML nativo accesible (propietario): los styling hooks de componente
  (`--slds-c-*`) no están soportados en SLDS 2 y sobrescribir el interior de un componente
  base tampoco. No se usa ninguna de las dos cosas.
- Medidas y colores del cliente tal cual, sin redondear ni sustituir por valores de SLDS.
- Lo visual se da por bueno si el deploy pasa. El comportamiento lo cubren los tests Jest.

## Files to read

- `force-app/main/default/lwc/addRecords/addRecords.html` — lo cambia.
- `force-app/main/default/lwc/addRecords/addRecords.js` — lo cambia solo si hace falta para el HTML nativo; la navegación no cambia.
- `force-app/main/default/lwc/addRecords/addRecords.js-meta.xml` — no cambia.
- `force-app/main/default/lwc/addRecords/__tests__/addRecords.test.js` — lo adapta.
- `force-app/main/default/lwc/latestAdditions/latestAdditions.js-meta.xml` — modelo de `js-meta.xml` (apiVersion `68.0`).
- `jest.config.js` — por el riesgo de Jest de abajo.
- `node_modules/@salesforce/sfdx-lwc-jest/src/resolver.js` — por el riesgo de Jest de abajo.

## Work order

### 1. Módulo `libraryTheme`

- Nuevo módulo LWC de solo CSS `libraryTheme`, con las 11 variables y valores de la tabla,
  y nada más (ni medidas ni otros estilos). No se expone en ninguna página.
- Ningún otro sitio de `force-app/` define estos colores.

### 2. `addRecords`

- Importa `libraryTheme` y aplica el Context: tarjeta nativa con título como encabezado,
  tres botones nativos, letra, foco y ratón.
- Ningún color suelto en su CSS: todos vía las variables.
- Comportamiento sin cambios (ver Context).

### 3. Jest — agente principal

- Adaptar `addRecords.test.js` a los botones nativos. Siguen los mismos tres criterios
  (A1–A3, abajo). La comprobación del `variant` `brand` de «Nuevo libro» desaparece: era
  aspecto, no comportamiento.
- Los resultados esperados salen de este documento, no del código.
- Ejecutar solo este componente (anunciarlo y esperar aprobación):
  `npx sfdx-lwc-jest -- force-app/main/default/lwc/addRecords`.

### Riesgo técnico — `UNVERIFIED`

Leído en `node_modules/@salesforce/sfdx-lwc-jest/src/resolver.js`: para el espacio `c/`
solo prueba las extensiones `ts`, `js` y `html`, así que es probable que un `@import` de
`c/libraryTheme` en el CSS del componente falle en Jest con «Cannot find module». No se ha
ejecutado. Si pasa, proponer en Gate A la corrección (por ejemplo, una entrada en
`jest.config.js` que lleve `c/libraryTheme` a su `.css`), y no aplicarla sin aprobación.

## Definition of done

**Automatic checks (agent verifies, in order):**

LWC (`addRecords.test.js`, Jest):

- [ ] A1 — Al montarlo: título «Añadir» y tres botones en este orden: «Nuevo libro»,
      «Nueva edición», «Nueva copia»; ninguno con `title` ni texto de ayuda.
- [ ] A2 — «Nuevo libro» y «Nueva edición» están desactivados y, al pulsarlos, no navegan.
- [ ] A3 — «Nueva copia» está activo y, al pulsarlo, navega una vez a
      `standard__objectPage` con `objectApiName` `Copy__c` y `actionName` `new`.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/addRecords` en verde, leída la
      salida entera.

Revisión del diff:

- [ ] `libraryTheme` tiene exactamente las 11 variables con sus valores, y nada más.
- [ ] El CSS de `addRecords` no tiene ningún color suelto; no hay `--slds-c-*` ni selectores
      de clases internas de componentes base.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Activar «Nuevo libro» y «Nueva edición».
- `bookSearch` y `latestAdditions` (tareas 03 y 04); la plantilla (tarea 01).
- Apex, objetos, campos, FlexiPage; `docs/behaviour/`.
