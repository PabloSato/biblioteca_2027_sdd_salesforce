# Task 02 — Saga, nº en la saga y universo

Branch: feat/new-book-screen
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Añadir a la tarjeta «Libro» de `newBook` la saga, el nº en la saga y el universo (propio o
el de la saga), con su comprobación antes de guardar, y las listas de sagas y universos a
`NewBookController.getFormData`.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

### Saga, nº en la saga y universo

- «Saga»: desplegable con «Sin saga» (opción inicial) y todas las sagas de la org, por
  orden alfabético de nombre (`Normalized_Name__c`, decisión de la fase 2). (El botón
  «Nueva» de al lado llega en la tarea 05.)
- «Nº en la saga» (`Saga_Number__c`): deshabilitado y vacío mientras no hay saga. Al
  elegir una saga se habilita y su etiqueta pasa a «Nº en la saga \*». Admite el 0 y
  decimales, hasta 2. Al volver a «Sin saga» el número se vacía y se deshabilita.
- Sin saga se ve «Universo propio» (`Universe__c`): desplegable con «Sin universo» (opción
  inicial) y todos los universos de la org, por orden alfabético de nombre
  (`Normalized_Name__c`). (El botón «Nuevo» llega en la tarea 05.)
- Con saga, «Universo propio» no se ve; en su lugar sale «Universo (el de la saga)», de
  solo lectura, con el nombre del universo de la saga elegida o «La saga no tiene
  universo».
- Al elegir una saga, el universo propio elegido se vacía. Al volver a «Sin saga»,
  «Universo propio» aparece vacío (no recupera el valor anterior).

### Comprobaciones (las de esta tarea)

- Orden completo de las comprobaciones: 1. Título. 2. Con saga: Nº en la saga (vacío =
  falta; negativo = error de formato). 3. Edición (tarea 03). 4. Autores repetidos.
- En «Falta: …», el orden es: título, nº en la saga, (nombre de la edición, páginas, tipo
  de edición, ubicación de la copia en la tarea 03). Ejemplo: «Falta: título, nº en la
  saga.».
- Nº en la saga negativo: «El número en la saga no puede ser negativo.», como frase de la
  barra detrás de «Falta: …» y antes de las de autor repetido.
- Mensaje bajo el campo: «Falta el nº en la saga.» o «El número en la saga no puede ser
  negativo.». La marca desaparece en cuanto el usuario cambia el campo.
- La pantalla no comprueba el número repetido en la saga: lo dice la org al guardar (sale
  en la barra como cualquier mensaje de la org).

### Decisión de la fase 2

- «Nº en la saga» es `input type="number"`. Lo que el navegador no puede leer como número
  cuenta como vacío. Con más de 2 decimales, la org redondea al guardar.

### Lo que ya existe (tarea 01)

- `NewBookController` con `Option` (`label`, `value`, `parentId`, `universeName`),
  `FormData`, `getFormData` y `saveBook`.
- LWC `newBook` con las tarjetas «Libro» y «Autores», la barra, las comprobaciones de
  título y autor repetido, y el resultado.

## Files to read

- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/lwc/newBook/` (todo el bundle y `__tests__/newBook.test.js`) — lo cambia.
- `.claude/journal/021-feat-new-book-screen/example/Nuevo libro-html/Main.dc.html` — valores visuales (bloque Saga / Universo).

## Work order

Orden: stub (`FormData` gana `sagas` y `universes` como listas vacías) → tests de Apex
(`test-writer`) → red → implementación → LWC y Jest. Sin metadata ni
permisos nuevos: `LibraryManager` ya lee `Saga__c` y `Universe__c`.

### Piezas

- **`getFormData`**: `FormData` gana `List<Option> sagas` y `List<Option> universes`.
  - `sagas`: `label` = `Name`, `value` = Id, `universeName` = nombre del universo de la
    saga, o null si no tiene. Por `Normalized_Name__c`, `LIMIT 5000`.
  - `universes`: `label` = `Name`, `value` = Id. Por `Normalized_Name__c`, `LIMIT 5000`.
- **`newBook`**: el bloque de Context. `saveBook` recibe además `Saga__c`,
  `Saga_Number__c` (número) y `Universe__c`. Con saga, `Universe__c` va null. Sin saga,
  `Saga_Number__c` va null.

### Tests de Apex — `test-writer`

En **`NewBookControllerTest`**, un test nuevo por criterio C9–C10.

### Existing tests to adjust

Ninguno (C1–C8 no miran las listas nuevas).

### Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                    |
| --------------- | ------------------- | ------------------------------------------ |
| C9 — sagas      | Rojo en la aserción | El stub deja `sagas` como lista vacía.     |
| C10 — universos | Rojo en la aserción | El stub deja `universes` como lista vacía. |

### Jest — agente principal

Amplía `newBook.test.js` con J15–J19. Lo esperado sale de este documento. Comando,
anunciado antes: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C9 — `getFormData().sagas`: tres sagas cuyo orden por `Name` y por
      `Normalized_Name__c` difiere salen por `Normalized_Name__c`. La que tiene universo
      lleva su nombre en `universeName`; la que no, null.
- [ ] C10 — `getFormData().universes`: por `Normalized_Name__c`, con `label` = `Name` y
      `value` = Id.

LWC (`newBook.test.js`, Jest):

- [ ] J15 — Al abrir: «Saga» en «Sin saga» con las sagas recibidas en su orden; «Nº en la
      saga» deshabilitado, vacío y rotulado sin asterisco; «Universo propio» visible con
      «Sin universo» y los universos recibidos.
- [ ] J16 — Elegir una saga con universo: «Nº en la saga \*» habilitado; «Universo
      propio» no se ve; «Universo (el de la saga)» muestra su nombre. Con una saga sin
      universo muestra «La saga no tiene universo».
- [ ] J17 — Universo propio elegido → elegir saga → volver a «Sin saga»: «Universo propio»
      está en «Sin universo»; el número escrito se ha vaciado y está deshabilitado.
- [ ] J18 — Comprobación: con saga y sin número, «Falta: nº en la saga.» y «Falta el nº
      en la saga.» bajo el campo; con −1, la frase «El número en la saga no puede ser
      negativo.» en la barra y bajo el campo; con título vacío y saga sin número, «Falta:
      título, nº en la saga.». En ningún caso se llama a `saveBook`. El 0 y 2,5 pasan.
- [ ] J19 — Envío: con saga y número 2.5, `saveBook` recibe `Saga__c`, `Saga_Number__c`
      2.5 y `Universe__c` null; sin saga y con universo propio, `Saga__c` null,
      `Saga_Number__c` null y `Universe__c` con su Id.
- [ ] Los tests Jest de la tarea 01 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook` en verde, leída la salida
      entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Botones «Nueva» saga y «Nuevo» universo (tarea 05).
- Edición y copia (tarea 03) y todo lo de las tareas 04–07.
- Reglas de saga de la org (`BookHandler`): no se tocan.
