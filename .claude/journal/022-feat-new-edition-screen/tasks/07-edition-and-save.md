# Task 07 — Edición y copia, y «Guardar»

Branch: feat/new-edition-screen
Depends on: 06
Next: 08

## Objective

Añadir a `newEdition` la tarjeta «Edición y copia» (con `editionFields`), «Guardar» con
sus comprobaciones, el estado mientras guarda y el resultado: abrir la ficha de la edición
o mostrar la tarjeta «No se ha guardado nada». Crea con
`NewEditionController.saveEdition`, que llama a `BookService.createEdition`.

## Context

- Las listas salen de una sola llamada a `NewBookController.getFormData` al montar
  (decisión del propietario: se reutiliza sin cambios). El aviso si falla es decisión de la
  rama 021.
- La tarjeta «Edición y copia» va a la derecha de «Libros que contiene»: la edición y su
  copia se crean siempre. La barra gana «Guardar» a la derecha de «Cancelar».
- Lo creado con «Nueva» se queda en la org aunque se cancele (limitación aceptada por el
  propietario); la pantalla no lo limpia.
- Los mensajes de la barra van en rojo (`--library-color-error`, #a3211b), en una línea,
  separados por un espacio, y se quedan hasta el siguiente «Guardar».
- La pantalla no comprueba formato ni unicidad del ISBN: lo dice la org al guardar.
- Mientras guarda, los campos no se bloquean.
- `newEdition` guarda el `value` de `c-edition-fields` y sus listas y los actualiza con
  `change` y `optionschange` (contrato de la tarea 04). `value` inicial: todo `""`,
  `languages` `["Spanish"]`, sin colección y ubicación vacía.
- Tarjeta «No se ha guardado nada» (`example/Error al guardar@2x.png`): entre las tarjetas
  y la barra; borde y título rojos; el texto final, en gris. Se puede corregir y reintentar
  sin límite.
- «No se ha podido guardar. Inténtalo de nuevo.» (N13) es decisión de la rama 021.
- Los mensajes de la org que pueden llegar: los de `BookService.createEdition` («Indica al
  menos un libro para la edición.», «Indica la balda donde está la copia.», «Este libro ya
  está en esta edición.»), las validaciones de `Edition__c` (formato y unicidad del ISBN,
  páginas, nº en la colección) y los de la plataforma.
- Restricción: la pantalla crea solo con `BookService.createEdition`, todo o nada (edición,
  un Libro-Edición por libro en el orden de los elegidos, y la copia en la balda).

## Files to read

- `force-app/main/default/lwc/newEdition/` (bundle y `__tests__/newEdition.test.js`) — lo cambia (tarea 06).
- `force-app/main/default/lwc/editionFields/` — lo usa (tarea 04): API pública y su test.
- `force-app/main/default/lwc/newBook/newBook.js` y `newBook.html` — modelo de carga, aviso de error, barra y guardado.
- `force-app/main/default/classes/NewEditionController.cls` — lo cambia (tarea 06).
- `force-app/main/default/classes/NewEditionControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/classes/BookService.cls` — lo llama (`createEdition`, `EditionResult`).
- `force-app/main/default/classes/NewBookController.cls` — lo llama la pantalla (`getFormData`); no se cambia.
- `force-app/main/default/classes/TestDataFactory.cls` — lo usa `test-writer`.
- `.claude/journal/022-feat-new-edition-screen/example/Error al guardar@2x.png` y `example/Nueva edición-html/Main.dc.html` — diseño.

## Work order

Orden: stub de `saveEdition` → tests de Apex (`test-writer`) → red → implementación → LWC
y Jest.

### Piezas

- **`NewEditionController`**:
  - `public class EditionSaveResult` con `@AuraEnabled Id editionId` y
    `List<String> errors` (nunca null).
  - `@AuraEnabled public static EditionSaveResult saveEdition(Edition__c edition, List<Id> bookIds, Id shelfId)`
    — llama a `BookService.createEdition` con los mismos argumentos y traduce su
    resultado, sin lógica propia.
  - Stub: devuelve un `EditionSaveResult` vacío sin llamar a `BookService`.
- **`newEdition`**: carga, tarjeta «Edición y copia», «Guardar», comprobaciones, estado
  de guardado y tarjeta «No se ha guardado nada».

### Tests de Apex — `test-writer`

En `NewEditionControllerTest`, un test nuevo por criterio C7–C8. Es conexión sobre
`BookService.createEdition`, que ya tiene sus tests: no se repiten sus reglas.

### Existing tests to adjust

Ninguno.

### Red esperado (`scripts/gates/run-red.sh`)

Los dos fallan en su aserción: el stub no crea nada ni devuelve mensajes.

### Jest — agente principal

Amplía `newEdition.test.js` con N7–N13. Lo esperado sale de este documento. Comando,
anunciado antes: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewEditionControllerTest`):

- [ ] C7 — `saveEdition` con dos libros que existen, una edición válida y una balda:
      `editionId` con valor y `errors` vacío; existen la edición, un Libro-Edición con cada
      libro y la copia en la balda.
- [ ] C8 — `saveEdition` con un ISBN mal formado: `editionId` null; `errors` contiene el
      mensaje de `ISBN_Format`; no queda ninguna edición, Libro-Edición ni copia.

Pantalla (`newEdition.test.js`, Jest):

- [ ] N7 — Al montar llama una vez a `getFormData` y pasa a `c-edition-fields` sus listas,
      el `value` inicial y `dialogNote` «Se crea ahora y se queda aunque canceles la
      edición.»; una colección creada con «Nueva colección» queda en la lista y elegida; se
      ve la tarjeta «Edición y copia» sin casilla «Añadir una edición con su copia» y la barra
      con «Cancelar» y «Guardar». Si `getFormData` falla, solo el aviso «No se ha podido cargar la
      pantalla. Inténtalo de nuevo.» y «Cancelar», que navega a `Library_Home`.
- [ ] N8 — «Guardar» sin libros y con lo que `validate()` devuelva como falta y formato
      (p. ej. `missing` `["páginas"]`, `formats` `["El nº en la colección debe ser un
  número entero mayor que 0."]`): barra en rojo «Falta: al menos un libro, páginas. El
      nº en la colección debe ser un número entero mayor que 0.»; `saveEdition` no se
      llama. Con todo bien, la barra se vacía.
- [ ] N9 — Sin libros, el buscador queda en rojo con «Falta al menos un libro.» debajo;
      elegir un libro lo quita; la barra sigue igual hasta el siguiente «Guardar».
- [ ] N10 — Con todo bien, `saveEdition` recibe la `edition` y el `shelfId` de
      `getEdition()` y `bookIds` con los elegidos en el orden en que se eligieron. Con
      `editionId`, navega a `standard__recordPage` de `Edition__c` con ese Id y
      `actionName` `view`.
- [ ] N11 — Mientras guarda, «Guardar» dice «Guardando…» y está deshabilitado, igual que
      «Cancelar» y todos los «Quitar», y `c-edition-fields` recibe `disabled`; un segundo
      clic no vuelve a llamar. Al terminar sin éxito, todo vuelve a habilitarse.
- [ ] N12 — Con `errors`, aparece «No se ha guardado nada» con cada mensaje en su línea y
      «No se ha creado ni la edición ni la copia. Corrige los datos y vuelve a guardar.»;
      lo escrito y los elegidos siguen. Al pulsar «Guardar» otra vez desaparece antes de
      comprobar, y se vuelve a llamar a `saveEdition`.
- [ ] N13 — Si `saveEdition` responde sin `editionId` ni `errors`, o la promesa se
      rechaza: barra en rojo «No se ha podido guardar. Inténtalo de nuevo.», sin tarjeta
      «No se ha guardado nada».
- [ ] Los tests Jest de la tarea 06 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition` en verde, leída la
      salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Google Books (tarea 08); `docs/behaviour/` (tarea 09).
- `BookService`, `NewBookController` y `editionFields`: no se tocan.
