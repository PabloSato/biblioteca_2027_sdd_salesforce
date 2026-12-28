# Task 03 — Modal de etiquetas (`tagDialog`, ticket 42)

Branch: feat/new-book-tickets
Depends on: none
Next: 04

## Objective

Un modal con buscador y dos listas para elegir etiquetas, listo para que «Nuevo libro» lo
use en la tarea 04.

## Context

- La lista doble actual (`dualList`) se queda como está para los idiomas; el modal es un
  componente aparte.
- «Orden alfabético» es siempre el orden en que llegan las opciones, que es el de la
  metadata. No se reordena por texto.
- Tratar la «ñ» como «n» es solo para este buscador. La unicidad de nombres en Apex las
  distingue, y no cambia.
- Marcar es con un clic, sin Cmd ni Ctrl.
- Teclado: con Tab se recorren, en este orden, el buscador, las etiquetas de «Disponibles»,
  las flechas, las etiquetas de «Seleccionadas» y los botones. Intro o espacio marcan y
  desmarcan. El foco no se retiene dentro del modal, igual que en `createDialog`.
- Aspecto:
  - Modal de 800 px de ancho, que se encoge si la ventana es más estrecha.
  - Título «Etiquetas»; debajo, el buscador a todo el ancho; debajo, «Disponibles» a la
    izquierda, las flechas ▶ y ◀ en medio y «Seleccionadas» a la derecha; al pie,
    «Cancelar» y «Aceptar», este último como botón principal.
  - Listas de 312 px de alto con scroll; opciones de 38 px de alto mínimo; buscador,
    flechas y botones de 44 px de alto.
  - Colores de `libraryTheme`, los que ya usan `dualList` y `createDialog`.

## Files to read

- `force-app/main/default/lwc/createDialog/` (bundle entero, con su test) — modelo de modal.
- `force-app/main/default/lwc/dualList/` (bundle entero, con su test) — modelo de las dos listas y las flechas.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — colores.

## Work order

- **LWC `tagDialog`** (nuevo, `isExposed` false). Quien lo usa lo monta solo mientras está
  abierto. API pública:
  - `@api options` — todas las etiquetas, `[{ label, value }]`, en orden.
  - `@api value` — valores ya elegidos, `[value]`.
  - Evento `accept` con `detail` = `{ value: [value] }`, en el orden de `options`.
  - Evento `close`, sin `detail`, al cancelar.
- Nombres accesibles: buscador «Buscar etiqueta», que es también su texto de ayuda; ▶
  «Pasar a seleccionadas»; ◀ «Quitar de seleccionadas»; listas «Etiquetas: disponibles» y
  «Etiquetas: seleccionadas».

### Jest — agente principal

`tagDialog.test.js` nuevo, con T1–T9. Comando:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/tagDialog`

### Expected red

Todos los tests fallan en su aserción, con el componente creado vacío.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] T1 — Al abrirse con «Novela» elegida: el buscador está vacío y tiene el foco, no hay
      nada marcado, «Seleccionadas» muestra «Novela» y «Disponibles» el resto, en orden.
- [ ] T2 — Al escribir, filtra solo «Disponibles», por texto en cualquier parte de la
      etiqueta, sin distinguir tildes ni mayúsculas, con la «ñ» como «n» y sin contar los
      espacios de los extremos: « FIC » encuentra «Ciencia Ficción» y «espanola» encuentra
      «Guerra Civil Española». «Seleccionadas» no cambia.
- [ ] T3 — Si hay texto y ninguna disponible coincide, la lista muestra «Ninguna etiqueta
      disponible contiene ese texto». Con el buscador vacío ese mensaje no sale nunca.
- [ ] T4 — Un clic marca una etiqueta y otro la desmarca, en las dos listas
      (`aria-pressed`).
- [ ] T5 — Lo marcado se conserva al cambiar la búsqueda, y ▶ pasa a «Seleccionadas» todas
      las marcadas de «Disponibles», también las ocultas por el filtro. Con «Novela»
      elegida, al añadir «Western» y «Aventuras» queda «Aventuras», «Novela», «Western».
- [ ] T6 — ◀ devuelve a «Disponibles» todas las marcadas de «Seleccionadas», cada una en su
      posición.
- [ ] T7 — Una flecha solo mueve y desmarca las de su lista de origen: lo marcado en la otra
      sigue marcado. Sin nada marcado en su lista de origen, no cambia nada.
- [ ] T8 — Cabeceras: «Disponibles (N)» y «Seleccionadas (N)», seguidas de « · 1 marcada» o
      « · 2 marcadas» si hay marcadas en esa lista. Con texto en el buscador, el N de
      «Disponibles» cuenta solo las que coinciden y las marcadas se cuentan todas:
      «Disponibles (4) · 2 marcadas», con una de las dos oculta por el filtro.
- [ ] T9 — «Aceptar» lanza `accept` con lo que hay en «Seleccionadas». «Cancelar» y Escape
      lanzan `close` y no `accept`; Escape funciona aunque el foco no esté en ningún control
      del modal. Un clic fuera del modal no lanza nada.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `newBook`: lo cambia la tarea 04.
- `dualList` y `createDialog`: no se tocan.
