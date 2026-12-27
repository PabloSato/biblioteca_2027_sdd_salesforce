# Task 02 — Diálogo «Nuevo / Nueva» compartido (`createDialog`)

Branch: feat/new-edition-screen
Depends on: 01
Next: 03

## Objective

Sacar de `newBook` el diálogo modal de crear al vuelo a un componente propio,
`createDialog`, que crea el registro con `NewBookController.createOption`, y usarlo en
`newBook` para sus ocho botones «Nuevo» / «Nueva», sin cambiar lo que «Nuevo libro» hace
ni cómo se ve.

## Context

- Es una extracción: título, línea «En: », campo «Nombre \*», desplegable «Universo» (solo
  en saga), nota, botones, foco en Nombre al abrir, Escape, mensajes de error y aspecto
  quedan exactamente como hoy.
- La nota cambia según la pantalla, por eso es una propiedad: en «Nuevo libro» es «Se crea
  ahora y se queda aunque canceles el libro.»; en «Nueva edición» será «Se crea ahora y se
  queda aunque canceles la edición.».
- Qué hace cada pantalla con lo creado (meterlo en su lista y elegirlo, vaciar niveles
  inferiores, quitar marcas de error, la fila de autor de origen, el nombre propuesto por
  Google) sigue siendo de quien abre el diálogo, no del diálogo.
- Tests Jest (decisión del propietario): pasan a `createDialog.test.js` los tests de lo que
  decide el diálogo. Candidatos: «keeps the dialog open and shows the org message in the
  name, or a generic one when the call fails», «closes with «Cancelar» or Escape without
  calling the org», «blocks the dialog while it creates and never creates twice», y la parte
  de diálogo de «opens a dialog with its title, an empty name, the note and two buttons…» y
  de «offers the universe only in the dialog of the saga and sends it as the parent». En
  `newBook.test.js` se quedan los de conexión: qué botón abre qué título y ruta, la nota
  de «Nuevo libro», el universo solo en saga y todo el bloque «when the org creates the
  record». El ejecutor propone el reparto exacto en el Gate A.

## Files to read

- `force-app/main/default/lwc/newBook/` (bundle entero y `__tests__/newBook.test.js`) — lo cambia; de aquí sale el diálogo y sus tests.
- `force-app/main/default/lwc/dualList/` — modelo de componente hijo extraído en la tarea 01 y de su test.
- `force-app/main/default/classes/NewBookController.cls` — lo llama el diálogo (`createOption`, `CreateResult`); no se cambia.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — colores (`--library-color-overlay`).

## Work order

### Piezas

- **LWC `createDialog`** (nuevo, `isExposed` false). Quien lo usa lo monta solo mientras
  está abierto. API pública:
  - `@api heading` — título («Nuevo autor», «Nueva balda», …).
  - `@api path` — ruta de lo elegido encima, sin «En: »; vacía = sin línea «En: ».
  - `@api name` — valor inicial de Nombre (vacío, o el nombre propuesto por Google).
  - `@api objectApiName` y `@api parentId` — lo que se pasa a `createOption`.
  - `@api note` — texto de la nota.
  - `@api universeOptions` — solo para saga: con valor, muestra «Universo» con «Sin
    universo» y las opciones; el universo elegido se envía como `parentId` (sin universo,
    `null`).
  - Evento `created` con `detail` = `{ id, name, options }` de `CreateResult`.
  - Evento `close` al cancelar (botón o Escape) sin crear.
- **`newBook`**: sus ocho botones usan `c-create-dialog`; su propio diálogo se quita.

### Jest — agente principal

`createDialog.test.js` nuevo con los tests movidos (G1–G4) y `newBook.test.js` sin ellos.
Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/createDialog force-app/main/default/lwc/newBook`.

### Existing tests to adjust

`newBook.test.js`: los tests movidos salen; los que se quedan solo cambian cómo encuentran
los elementos dentro de `c-create-dialog`, nunca lo que comprueban.

## Definition of done

**Automatic checks (agent verifies, in order):**

`createDialog.test.js` (Jest):

- [ ] G1 — Muestra el título, «En: {path}» solo si hay `path`, «Nombre \*» con el valor de
      `name` y el foco en él, la nota recibida y los botones «Cancelar» y «Crear». Con
      `universeOptions` muestra «Universo» con «Sin universo» primero.
- [ ] G2 — «Crear» llama a `createOption` con `objectApiName`, el nombre escrito y
      `parentId` (con `universeOptions`, el universo elegido o `null`). Si responde con
      `id`, lanza `created` con `{ id, name, options }`.
- [ ] G3 — Si responde con `error`, no lanza `created`, sigue abierto y muestra el mensaje
      bajo Nombre con el campo en rojo. Si responde sin `id` ni `error`, o la promesa se
      rechaza: «No se ha podido crear. Inténtalo de nuevo.».
- [ ] G4 — Mientras crea, «Crear» y «Cancelar» están deshabilitados, Escape no lo cierra y
      un segundo «Crear» no vuelve a llamar. Sin estar creando, «Cancelar» o Escape lanzan
      `close` sin llamar a `createOption`.

`newBook.test.js` (Jest):

- [ ] Los tests que se quedan siguen en verde sin cambiar sus comprobaciones.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/createDialog force-app/main/default/lwc/newBook`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cascada de ubicación y campos de edición (tareas 03–04): en esta tarea siguen en `newBook`,
  que ya abre `c-create-dialog` para ellos.
- `NewBookController`: no se toca.
