# Task 03 — Ubicación de la copia compartida (`copyLocation`)

Branch: feat/new-edition-screen
Depends on: 02
Next: 04

## Objective

Sacar de `newBook` el bloque «Ubicación de la copia» (Casa › Habitación › Estantería ›
Balda, cada uno con su «Nueva») a un componente propio, `copyLocation`, y usarlo en
`newBook`, sin cambiar lo que «Nuevo libro» hace ni cómo se ve.

## Context

- Es una extracción: desplegables, opciones iniciales («Elige una casa», «Elige antes la
  casa», …), cascada, orden, marca de error en el primer nivel sin elegir («Falta la
  ubicación de la copia.»), botones «Nueva» con su diálogo y aspecto quedan exactamente
  como hoy.
- Los datos los guarda quien usa el componente, como en `dualList` (decisión del
  propietario en la fase 2, replanificación). Motivo: en «Nuevo libro» el bloque se
  desmonta al desmarcar «Añadir una edición con su copia» y al pasar de «Guardado a medias»
  a «Corregir la edición». Al volver, la ubicación elegida y lo creado con «Nueva» tienen
  que seguir. El componente siempre muestra el `value` y las listas que recibe, y avisa de
  cada cambio. Las marcas de error sí son suyas y se pierden al desmontarse (aceptado por el
  propietario; la barra conserva el «Falta: …»).
- Los cuatro «Nueva» abren `c-create-dialog` (tarea 02) desde dentro de `copyLocation`,
  con la ruta «En: » de lo elegido encima y el registro creado dentro del nivel de encima.
- Quien usa el componente pasa las listas completas de `getFormData`; la cascada se
  filtra dentro, sin más llamadas a la org.
- Lección de plataforma (`lwc-lessons.md`): el valor de cada `select` se fija desde el
  `value` en `renderedCallback`; `selected` en las opciones no basta.
- Tests Jest (decisión del propietario): pasan a `copyLocation.test.js` los de la cascada y
  sus diálogos. Candidatos: «filters the location by cascade, empties the levels below and
  never chooses alone», «shows the path of what is chosen above in the dialogs of room,
  bookcase and shelf, and creates inside the level above», «chooses the new house, empties
  the lower levels and enables the next one», «replaces only the rooms of that house and
  chooses the new one», y la parte de ubicación de «lists what is missing from the
  edition, marks each field and the first unchosen location level». En `newBook.test.js`
  se quedan los de conexión (la balda llega a `saveBook` / `saveEdition`, «ubicación de la
  copia» en el «Falta: …», «Nueva» deshabilitados mientras guarda). El ejecutor propone el
  reparto exacto en el Gate A.

## Files to read

- `force-app/main/default/lwc/newBook/` (bundle entero y `__tests__/newBook.test.js`) — lo cambia; de aquí sale la ubicación y sus tests.
- `force-app/main/default/lwc/dualList/` — modelo de `value` / `change` (tarea 01).
- `force-app/main/default/lwc/createDialog/` — lo usa (tarea 02); modelo de componente extraído y de su test.
- `force-app/main/default/classes/NewBookController.cls` — forma de `Option` (`parentId`) y de `CreateResult`; no se cambia.

## Work order

### Piezas

- **LWC `copyLocation`** (nuevo, `isExposed` false). API pública:
  - `@api houses`, `@api rooms`, `@api bookcases`, `@api shelves` — listas de `Option`
    (`label`, `value`, `parentId`) tal como las da `getFormData`.
  - `@api value` — `{ houseId, roomId, bookcaseId, shelfId }`; `""` en un nivel sin elegir.
  - `@api disabled` — deshabilita los cuatro «Nueva» (mientras se guarda).
  - `@api dialogNote` — nota de sus diálogos.
  - `@api validate()` — devuelve `true` si hay balda; si no, marca el primer nivel sin
    elegir y devuelve `false`.
  - Evento `change` (no burbujea): `detail.value` con los cuatro Ids tras cada cambio del
    usuario o creación (L1, L4).
  - Evento `optionschange` (no burbujea): `detail = { name, options }`, con `name` =
    `"houses"`, `"rooms"`, `"bookcases"` o `"shelves"` y `options` = la lista completa nueva
    de esa propiedad (L4). Se lanza antes del `change` de la misma creación.
- **`newBook`**: usa `c-copy-location`, guarda los cuatro Ids y las cuatro listas y los
  actualiza con `change` y `optionschange`; su propia cascada se quita.

### Jest — agente principal

`copyLocation.test.js` nuevo con L1–L5 y `newBook.test.js` sin los tests movidos y con B1.
Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/copyLocation force-app/main/default/lwc/newBook`.

### Existing tests to adjust

`newBook.test.js`: los tests movidos salen; los que se quedan solo cambian cómo encuentran
los elementos dentro de `c-copy-location`, nunca lo que comprueban. En particular J21
(casilla), J32, J33 y J34 («Corregir la edición») siguen comprobando lo mismo.

## Definition of done

**Automatic checks (agent verifies, in order):**

`copyLocation.test.js` (Jest):

- [ ] L1 — Con `value` vacío: Casa habilitada con «Elige una casa» y las casas;
      Habitación, Estantería y Balda y sus «Nueva» deshabilitados con «Elige antes la
      casa», «Elige antes la habitación» y «Elige antes la estantería». Elegir un nivel
      lanza `change` con ese Id y los inferiores en `""`; con ese `value`, el siguiente
      nivel se habilita solo con los hijos del elegido, en el orden recibido, con «Elige
      una habitación», «Elige una estantería» o «Elige una balda», sin elegir nada aunque
      haya una sola opción. Devolver un nivel a «Elige…» lanza `change` con él y los
      inferiores en `""`, que quedan deshabilitados.
- [ ] L2 — `validate()` sin balda devuelve `false` y marca en rojo, con «Falta la
      ubicación de la copia.» debajo, solo el primer nivel sin elegir; con balda devuelve
      `true` sin marcar nada. La marca desaparece al cambiar un nivel.
- [ ] L3 — «Nueva» de habitación, estantería o balda abre el diálogo con «En: » y la ruta
      separada por « › », la nota recibida, y crea con el Id del nivel de encima como
      `parentId`; «Nueva casa» abre sin «En: ».
- [ ] L4 — Al crear: el diálogo se cierra; `optionschange` lleva la lista de ese nivel
      con solo las hijas de ese padre sustituidas por las recibidas (en casa, la lista
      recibida entera); después `change` lleva el registro creado en su nivel y los
      inferiores en `""`. Con `disabled`, los cuatro «Nueva» están deshabilitados.
- [ ] L5 — Montado con un `value` completo, los cuatro desplegables muestran lo elegido y
      están habilitados. Un `value` nuevo recibido desde fuera se muestra tal cual.

`newBook.test.js` (Jest):

- [ ] B1 — Crear una habitación con «Nueva habitación», desmarcar y volver a marcar
      «Añadir una edición con su copia»: la habitación sigue en «Habitación *» y elegida.
- [ ] Los tests que se quedan siguen en verde sin cambiar sus comprobaciones.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/copyLocation force-app/main/default/lwc/newBook`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- El resto de campos de edición (tarea 04): siguen en `newBook`.
- `NewBookController`: no se toca.
