# Task 05 — Datos de Open Library cuando Google no da el libro

Branch: feat/open-library-covers
Depends on: 01, 02
Next: 06

## Objective

Cuando Google Books no encuentra el libro o falla, «Nuevo libro» y «Nueva edición» se
rellenan con los datos de Open Library.

## Context

- Es el segundo backup de la búsqueda. El primero (Google encuentra el libro sin portada y
  solo se toma la portada de Open Library) se hizo en la tarea 01 y no cambia: si Google
  encuentra el libro, ningún otro dato sale de Open Library.
- Google «falla» si no contesta, si responde con un error o si su respuesta no se puede leer.
  Incluye el caso en que dice que hay resultados pero no trae el libro.
- Open Library «falla» si la llamada falla o pasa de 5 segundos, si responde con un HTTP
  distinto de 200 o si el cuerpo no es un objeto JSON. Si contesta sin la clave
  `ISBN:<ISBN>`, no conoce el libro.
- Contrato de Open Library: la misma petición que ya hace la búsqueda de portada; una sola
  petición trae los datos y la portada. Del objeto `ISBN:<ISBN>` se usan:

  | Dato de Open Library | Dato del resultado                                    |
  | -------------------- | ----------------------------------------------------- |
  | `title`              | título                                                |
  | `subtitle`           | subtítulo                                             |
  | `authors[].name`     | autores, casados con los de la org como los de Google |
  | `number_of_pages`    | páginas                                               |
  | `cover.large`        | portada, tal como llega                               |

  Puede faltar cualquiera. No trae descripción ni idioma.

- El significado de `status` en `IsbnResult` pasa a ser: `FOUND`, alguno de los dos da el
  libro; `NOT_FOUND`, los dos han contestado y ninguno lo conoce; `KO`, ninguno lo da y al
  menos uno ha fallado.
- Los LWC ya dejan como estaba lo que llega a null y no guardan nada: eso no cambia. Tampoco
  cambian el botón, «Buscando…» ni el aviso «Datos rellenados…». La pantalla no dice de qué
  servicio salen los datos.
- Decisión del plan, no escrita en la spec: si lo escrito no deja ningún ISBN al quitar
  guiones y espacios (por ejemplo, «-»), no se pregunta a Open Library y el resultado es
  `KO`, como hoy. Sin test propio: se revisa en el diff.

## Files to read

- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — `test-writer` lo cambia.
- `force-app/main/default/classes/OpenLibraryService.cls` — lo cambia.
- `force-app/main/default/classes/OpenLibraryServiceTest.cls` — tests que deben seguir en verde.
- `force-app/main/default/classes/GoogleBooksService.cls` — la llama.
- `force-app/main/default/classes/FindCoversController.cls` — usa `findCover`; no debe cambiar su comportamiento.
- `force-app/main/default/lwc/isbnLookup/isbnLookup.html` y `isbnLookup.js` — cambia la etiqueta.
- `force-app/main/default/lwc/isbnLookup/__tests__/isbnLookup.test.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.js` — cambia los avisos y la propuesta de autor.
- `force-app/main/default/lwc/newBook/__tests__/newBook.test.js` — lo cambia.
- `force-app/main/default/lwc/newEdition/newEdition.js` — cambia los avisos.
- `force-app/main/default/lwc/newEdition/__tests__/newEdition.test.js` — lo cambia.

## Work order

Orden: tests de Apex (`test-writer`) → Apex → Jest → LWC. No hay metadata ni stub: la firma
que usan los tests ya existe.

- **`NewBookController.searchIsbn`**: C1–C5. No cambian su firma ni los campos de `IsbnResult`
  y `AuthorProposal` (`googleName` lleva también el nombre que da Open Library).
- **`OpenLibraryService`**: da también los datos del libro. `findCover(String isbn)` y su
  `Result` siguen igual, porque los usan el botón y el script.
- **LWC `isbnLookup`, `newBook` y `newEdition`**: textos de C6–C8.

### Tests — `test-writer`

`NewBookControllerTest`: C1–C5, con el mock `CoverMock`, que ya responde según el endpoint.

### Jest — agente principal

En los tres `.test.js` de `Files to read`: C6–C8. Comando:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/isbnLookup force-app/main/default/lwc/newBook force-app/main/default/lwc/newEdition`

### Existing tests to adjust

- `NewBookControllerTest.searchIsbnDoesNotAskOpenLibraryWhenGoogleHasNoBook`: comprueba la
  regla que esta tarea cambia. `test-writer` lo elimina; C1 y C2 ocupan su lugar.
- `NewBookControllerTest.searchIsbnNotFoundReturnsNoData` no se toca: ya cubre que los dos
  contestan y ninguno conoce el ISBN (`NOT_FOUND`, sin datos).
- Jest: las constantes con los textos antiguos en los tres archivos.

### Expected red

Fallan en su aserción todos menos C4, que pasa ya como guarda negativa: hoy un fallo de
Google es `KO`; detecta que un `{}` de Open Library lo convierta en `NOT_FOUND`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — `searchIsbn` con `978-84-01-46223-8`; Google responde `totalItems` 0 y Open Library
      conoce `ISBN:9788401462238` con título «Contacto», subtítulo «Una novela», autores
      «Carl Sagan» (está en la org) y «Ann Druyan» (no está), 448 páginas y portada
      `https://covers.openlibrary.org/b/id/1046541-L.jpg`: `status` `FOUND`, esos título,
      subtítulo, páginas y portada, `isbn` `9788401462238`, y los dos autores en ese orden, el
      primero con su Id y el segundo sin él. `description` y `language` null. Open Library
      recibe una sola petición.
- [ ] C2 — Google responde HTTP 503 y Open Library conoce el libro solo con título: `status`
      `FOUND` y ese título; `subtitle`, `pages` y `coverUrl` null, y `authors` vacía, no null.
- [ ] C3 — Google responde `{"totalItems":1}`, sin el libro, y Open Library lo conoce:
      `status` `FOUND` y el título de Open Library.
- [ ] C4 — Google responde HTTP 503 y Open Library `{}`: `status` `KO`.
- [ ] C5 — Google responde `totalItems` 0 y Open Library HTTP 503: `status` `KO`.
- [ ] C6 — La etiqueta del campo de búsqueda es «Rellenar con el ISBN».
- [ ] C7 — Avisos, que no rellenan nada:

  | Pantalla        | `NOT_FOUND`                                                                     | `KO`, o la llamada a Apex falla                                                                   |
  | --------------- | ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
  | «Nuevo libro»   | «Ni Google Books ni Open Library conocen este ISBN. Rellena el libro a mano.»   | «No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar el libro a mano.»   |
  | «Nueva edición» | «Ni Google Books ni Open Library conocen este ISBN. Rellena la edición a mano.» | «No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar la edición a mano.» |

- [ ] C8 — «Nuevo libro», autor propuesto «N. C. Wyeth» que no está en la org: «Autor
      propuesto: «N. C. Wyeth», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o
      elige otro.»
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Completar con Open Library datos que falten, salvo la portada, cuando Google encuentra el
  libro.
- El botón «Buscar portadas» (02) y el script (03): siguen tomando solo la portada.
- Triggers y guardado de libros y ediciones.
