# Task 04 — Etiquetas en «Nuevo libro» (tickets 42 y 40)

Branch: feat/new-book-tickets
Depends on: 01, 03
Next: 05

## Objective

«Nuevo libro» muestra un resumen de las etiquetas y las elige en el modal, en lugar de en la
lista doble.

## Context

- El resumen ocupa el mismo sitio que la lista doble de etiquetas: entre «Estado de lectura»
  y «Saga».
- «Orden alfabético» es el orden en que `getFormData` devuelve las etiquetas, no el orden en
  que se eligieron.
- Las etiquetas del resumen son de solo lectura: para quitar una hay que abrir el modal.
- Aspecto: el título, como el de la lista doble de hoy; las etiquetas, de 36 px de alto y con
  borde; «(N más)», detrás de la última y en gris; el botón, como los demás de la pantalla.
  Colores de `libraryTheme`.
- Los idiomas siguen con la lista doble (`dualList`, dentro de `editionFields`).

## Files to read

- `force-app/main/default/lwc/newBook/newBook.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.html` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.css` — lo cambia.
- `force-app/main/default/lwc/newBook/__tests__/newBook.test.js` — lo cambia.
- `force-app/main/default/lwc/tagDialog/` (bundle entero, creado en la tarea 03) — lo usa.
- `force-app/main/default/lwc/dualList/dualList.css` — aspecto del título de hoy.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — colores.

## Work order

- `newBook`: el resumen, el botón «Elegir etiquetas» y `c-tag-dialog` sustituyen a la lista
  doble de etiquetas (E1–E7).

### Jest — agente principal

Comando:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook force-app/main/default/lwc/tagDialog`

### Existing tests to adjust

`newBook.test.js`: los que eligen o leen etiquetas en la lista doble (J1, J8, J49, los de la
limpieza de la tarea 01 y el ayudante `moveTags`) pasan a hacerlo por el resumen y el modal.
Cambia cómo llegan a las etiquetas, no lo que comprueban. Los de idiomas no cambian.

### Expected red

Todos los tests nuevos fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] E1 — Sin etiquetas: «Etiquetas (0)», ninguna etiqueta y el botón «Elegir etiquetas». Ya
      no hay lista doble de etiquetas.
- [ ] E2 — Con 6 elegidas se ven las 6 y no aparece «(N más)». Con 8, el título es
      «Etiquetas (8)», se ven las 6 primeras por orden alfabético y detrás «(2 más)», que no
      es un botón ni un enlace.
- [ ] E3 — «Elegir etiquetas» abre el modal con las etiquetas ya elegidas en
      «Seleccionadas». «Aceptar» lo cierra y el resumen muestra la nueva selección.
- [ ] E4 — «Cancelar» cierra el modal y el resumen queda como antes de abrirlo, aunque se
      hayan movido etiquetas dentro.
- [ ] E5 — Al cerrarse el modal, con «Aceptar» o con «Cancelar», el foco vuelve a «Elegir
      etiquetas».
- [ ] E6 — Mientras se guarda el libro, «Elegir etiquetas» está deshabilitado.
- [ ] E7 — El libro se guarda con las etiquetas elegidas en el modal: `Tags__c` lleva sus
      valores API en orden alfabético, separados por «;», como hoy.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `dualList`, `editionFields` y `newEdition`: no se tocan.
- Apex.
