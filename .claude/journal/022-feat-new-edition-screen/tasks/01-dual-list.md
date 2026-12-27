# Task 01 — Selector doble compartido (`dualList`)

Branch: feat/new-edition-screen
Depends on: none
Next: 02

## Objective

Sacar de `newBook` el selector doble (Disponibles / Seleccionadas·Seleccionados, ▶ ◀) a un
componente propio, `dualList`, y usarlo en `newBook` para Etiquetas e Idiomas, sin cambiar
lo que «Nuevo libro» hace ni cómo se ve.

## Context

- Es una extracción: el comportamiento, los textos, los nombres accesibles (`aria-label` de
  grupos, listas y flechas) y el aspecto de Etiquetas e Idiomas quedan exactamente como hoy.
  La pantalla «Nueva edición» lo usará para Idiomas a través de `editionFields` (tarea 04).
- El estado de lo marcado (fondo azul claro) es interno del componente. Lo seleccionado lo
  posee quien lo usa: entra por `value` y sale con el evento `change`.
- Los valores que se pasan a la otra lista conservan siempre el orden de `options` (el de
  la metadata).
- Tests Jest (decisión del propietario): los tests del comportamiento del selector pasan
  de `newBook.test.js` a `dualList.test.js` con las mismas comprobaciones, adaptadas solo en
  cómo montan el componente y encuentran los elementos. Candidato claro: «moves tags between
  the two lists in the order of the metadata». En `newBook.test.js` se quedan los de
  conexión («sends no tags as null», «sends no languages as null», lo que se envía en
  `Tags__c` y `Languages__c`, y los valores iniciales de Idiomas). El ejecutor propone el
  reparto exacto en el Gate A.
- Colores solo desde `libraryTheme` (`@import 'c/libraryTheme';`).

## Files to read

- `force-app/main/default/lwc/newBook/` (bundle entero y `__tests__/newBook.test.js`) — lo cambia; de aquí sale el selector y sus tests.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — colores que usa el componente.
- `jest.config.js` — mapeo de `c/libraryTheme` en Jest.

## Work order

### Piezas

- **LWC `dualList`** (nuevo, `isExposed` false, sin Apex). API pública:
  - `@api label` — nombre del grupo («Etiquetas», «Idiomas»).
  - `@api selectedLabel` — título de la lista de la derecha («Seleccionadas»,
    «Seleccionados»).
  - `@api addLabel` / `@api removeLabel` — nombres accesibles de ▶ y ◀ (hoy «Pasar a
    seleccionadas» / «Quitar de seleccionadas» en Etiquetas y «Pasar idiomas a
    seleccionados» / «Quitar idiomas de seleccionados» en Idiomas).
  - `@api options` — lista `{ label, value }` en el orden de la metadata.
  - `@api value` — array de valores seleccionados.
  - Evento `change` con `detail.value`: los seleccionados tras mover, en el orden de
    `options`.
- **`newBook`**: Etiquetas e Idiomas usan `c-dual-list`; su propia lógica de selector se
  quita.

### Jest — agente principal

`dualList.test.js` nuevo con los tests movidos (D1–D3) y `newBook.test.js` sin ellos. Lo
esperado sale de este documento y de los tests actuales. Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/dualList force-app/main/default/lwc/newBook`.

### Existing tests to adjust

`newBook.test.js`: los tests movidos salen; los que se quedan solo cambian cómo encuentran
los elementos dentro de `c-dual-list`, nunca lo que comprueban.

## Definition of done

**Automatic checks (agent verifies, in order):**

`dualList.test.js` (Jest):

- [ ] D1 — Pulsar un valor lo marca (`aria-pressed="true"`, clase de marcado); pulsarlo
      otra vez lo desmarca. Se pueden marcar varios, en una lista o en las dos.
- [ ] D2 — ▶ pasa a la derecha todos los marcados de «Disponibles» y ◀ devuelve todos los
      marcados de la derecha; tras mover no queda nada marcado; las dos listas siguen el
      orden de `options` (un valor que vuelve recupera su sitio); `change` lleva los
      seleccionados en ese orden.
- [ ] D3 — Sin nada marcado en la lista de origen, ▶ o ◀ no hacen nada y no lanzan
      `change`.

`newBook.test.js` (Jest):

- [ ] Los tests que se quedan siguen en verde sin cambiar sus comprobaciones.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/dualList force-app/main/default/lwc/newBook`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Diálogo, ubicación, campos de edición y Google Books (tareas 02–05).
- Apex: no se toca.
- `newEdition`: aún no existe.
