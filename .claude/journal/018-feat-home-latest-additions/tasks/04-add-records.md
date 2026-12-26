# Task 04 — «Añadir» en la home

Branch: feat/home-latest-additions
Depends on: 02
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Poner en la región estrecha (`region3`) de `Library_Home` el LWC `addRecords`, con los
botones «Nuevo libro» y «Nueva edición» (desactivados) y «Nueva copia», que abre el
formulario estándar de alta de Copia.

## Context (spec slice)

Copiado del spec (`018-spec.md`). El ejecutor no necesita abrir el spec.

- Título «Añadir» y tres botones, uno debajo de otro, en este orden: «Nuevo libro»
  (destacado), «Nueva edición» y «Nueva copia».
- «Nueva copia» abre el formulario estándar de alta de Copia.
- «Nuevo libro» y «Nueva edición» se ven pero están desactivados: sus pantallas de alta
  todavía no existen. No reaccionan al pulsarlos y no llevan ningún texto ni tooltip que
  explique por qué. Se activarán en la feature que cree esas pantallas.
- Libros y ediciones solo se crean con `BookService`; el formulario estándar no sirve para
  ellos. Las copias sí se crean con el formulario estándar (al crearla se disparan, como
  siempre, la ruta de ubicación y el recálculo de «Lo tengo»; esta tarea no los cambia).
- Si «Últimos añadidos» no puede cargar sus datos, «Añadir» no se ve afectado y sus botones
  siguen funcionando (son componentes independientes; «Añadir» no llama a Apex).
- Nombre (propietario): LWC `addRecords`, etiqueta «Añadir».
- Fuera del alcance: pantallas de alta de libros y de ediciones; que la galería se
  actualice sola tras crear una copia.

### Lo que ya existe

- `Library_Home` usa `c:appHomeHeaderTwoColumnsRightSidebar` (tarea 02); `region3` vacía,
  sin `<mode>`.
- Jest: `bookSearch/__tests__/bookSearch.test.js` tiene el mock propio de
  `lightning/navigation` con `navigate` (el stub de `sfdx-lwc-jest` no registra las
  llamadas).

## Work order

Sin Apex ni tests de Apex; Jest lo escribe el agente principal.

### 1. LWC `addRecords` — `force-app/main/default/lwc/addRecords/`

`addRecords.html`, `addRecords.js`, `addRecords.js-meta.xml` y
`__tests__/addRecords.test.js`. Sin CSS propio.

`addRecords.js-meta.xml`: igual que el de `latestAdditions` (target `lightning__AppPage`,
form factors Large y Small, `apiVersion` `68.0`, `isExposed` true) con `masterLabel`
«Añadir».

Comportamiento:

- Raíz: `lightning-card` con `title` «Añadir». Dentro, en un
  `<div class="slds-var-p-horizontal_small">`, tres `lightning-button`, cada uno en su
  propio `<div class="slds-var-m-bottom_x-small">` y con `stretch` (uno debajo de otro, a
  todo el ancho), en este orden:
  1. `label` «Nuevo libro», `variant` `brand`, `disabled`, sin `onclick`.
  2. `label` «Nueva edición», `variant` `neutral`, `disabled`, sin `onclick`.
  3. `label` «Nueva copia», `variant` `neutral`, activo, con `onclick`.
- Ningún botón lleva `title`, `alternative-text` ni texto de ayuda.
- «Nueva copia»: navega con `NavigationMixin` a
  `{ type: "standard__objectPage", attributes: { objectApiName: "Copy__c", actionName: "new" } }`,
  sin valores por defecto.

### 2. FlexiPage `Library_Home`

En `region3`, un `itemInstances` con `componentInstance` `componentName` `addRecords` e
`identifier` `addRecords` (mismo formato que `bookSearch`). Nada más cambia.

### 3. Jest — agente principal

`__tests__/addRecords.test.js`, con el mock de `lightning/navigation` de
`bookSearch.test.js`. Los resultados esperados salen de este documento, no del código: si
un test falla porque el componente no cumple, se corrige el componente. Un test por
criterio A1–A3. Ejecutar solo este componente (anunciarlo y esperar aprobación):
`npx sfdx-lwc-jest -- force-app/main/default/lwc/addRecords`.

## Definition of done

**Automatic checks (agent verifies, in order):**

LWC (`addRecords.test.js`, Jest):

- [ ] A1 — Al montarlo: título «Añadir» y tres botones en este orden: «Nuevo libro»
      (`variant` `brand`), «Nueva edición», «Nueva copia»; ninguno con `title`.
- [ ] A2 — «Nuevo libro» y «Nueva edición» están desactivados y, al pulsarlos, no navegan.
- [ ] A3 — «Nueva copia» está activo y, al pulsarlo, navega una vez a
      `standard__objectPage` con `objectApiName` `Copy__c` y `actionName` `new`.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/addRecords` en verde, leída la
      salida entera.

Metadata (revisión del diff):

- [ ] `Library_Home` solo gana `addRecords` en `region3`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Pantallas de alta de libros y ediciones, y activar sus botones.
- `latestAdditions`, refresco de la galería, canal de mensajes entre LWC.
- Apex, objetos, campos, permission sets; `docs/behaviour/` (tarea 05).
