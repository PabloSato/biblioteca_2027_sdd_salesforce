# Task 01 — Vaciar «Nuevo libro» al buscar por ISBN

Branch: fix/isbn-form-and-duplicate-titles
Depends on: none
Next: 02

## Objective

En «Nuevo libro», buscar un ISBN vacía el formulario antes de que llegue la respuesta.

## Context

- **Estado inicial**, el que deja vaciar:
  - Libro: título, subtítulo, sinopsis, etiquetas, saga, nº en la saga y universo, vacíos; estado
    de lectura «Pendiente»; «Es cómic», desmarcada.
  - Autores: una sola fila vacía, con el rol «Autor» y sin autor propuesto.
  - Edición: nombre, portada, ISBN, páginas, tipo, colección y nº en la colección, vacíos; idioma
    «Castellano»; «Añadir una edición con su copia», marcada.
  - Ubicación: casa, habitación, estantería y balda, sin elegir.
  - Avisos: ningún campo marcado con error y la barra sin mensaje.
- También se cierra cualquier ventana abierta (etiquetas, «Nuevo», «Nueva»), porque con el teclado
  se puede llegar a «Buscar» con una ventana abierta.
- Los campos se pueden usar mientras la búsqueda está en marcha. Lo escrito en ese rato se conserva,
  salvo en los campos que traiga la respuesta, que lo sustituyen, como hoy.
- Los textos de los mensajes de la búsqueda no cambian.

## Files to read

- `.claude/rules/lwc-lessons.md` — reglas de los LWC del proyecto.
- `force-app/main/default/lwc/isbnLookup/isbnLookup.js` — lo cambia.
- `force-app/main/default/lwc/isbnLookup/__tests__/isbnLookup.test.js` — lo cambia.
- `force-app/main/default/lwc/editionFields/editionFields.js` — lo cambia.
- `force-app/main/default/lwc/editionFields/editionFields.html` — sus ventanas y su ubicación.
- `force-app/main/default/lwc/editionFields/__tests__/editionFields.test.js` — lo cambia.
- `force-app/main/default/lwc/copyLocation/copyLocation.js` — lo cambia.
- `force-app/main/default/lwc/copyLocation/__tests__/copyLocation.test.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.html` — lo cambia.
- `force-app/main/default/lwc/newBook/__tests__/newBook.test.js` — lo cambia.

## Work order

Lo que sigue lo usa también la tarea 02:

- `c-isbn-lookup`: evento `search`, sin `detail` (C1).
- `c-copy-location` y `c-edition-fields`: método público `reset()`, sin parámetros (C2). No cambia el
  valor ni avisa a su dueño: el valor lo vacía la pantalla.

Y en `c-new-book`: vaciar el formulario al recibir `search` (C3–C7).

### Jest — agente principal

Comando: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook force-app/main/default/lwc/isbnLookup force-app/main/default/lwc/editionFields force-app/main/default/lwc/copyLocation`

### Existing tests to adjust

En `newBook.test.js`, porque describen lo contrario de lo que pide esta tarea:

- J49 «leaves as they were the fields Google does not bring and never touches the others»: pasa a
  comprobar C4.
- J50 «changes nothing and shows the texts of «Nuevo libro» when Google does not know the ISBN or
  does not answer»: pasa a comprobar C5.
- J51 «replaces the author rows with one per Google author and proposes the ones not found»: tras la
  segunda búsqueda, que no trae autores, queda una sola fila vacía y ninguna propuesta.

### Expected red

Todos los tests nuevos y los ajustados fallan en su aserción, salvo C7, que ya pasa: vigila que una
búsqueda sin ISBN no vacíe nada.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — `c-isbn-lookup` lanza `search` una vez por búsqueda real, desde «Buscar» o Intro, antes de
      que llegue la respuesta. No lo lanza con el campo vacío o solo con espacios, ni desactivado, ni
      con otra búsqueda en marcha.
- [ ] C2 — Tras un `validate()` con todo sin rellenar, `reset()` quita todas las marcas y textos de
      error de `c-edition-fields`, incluidos los de la ubicación, aunque ningún valor cambie. También
      cierra su ventana de «Nueva» colección o la de la ubicación, si está abierta.
- [ ] C3 — Con todos los campos rellenos o cambiados a mano, dos filas de autor y «Añadir una edición
      con su copia» desmarcada, al pulsar «Buscar» el formulario queda en el estado inicial con la
      respuesta aún pendiente.
- [ ] C4 — Si la búsqueda encuentra el libro, el formulario tiene solo lo que trae la respuesta y el
      resto queda en el estado inicial, también lo que había traído una búsqueda anterior.
- [ ] C5 — Si no conoce el ISBN, si responde con otro estado o si la llamada falla, el formulario
      queda en el estado inicial, con el mensaje de hoy en cada caso. El ISBN buscado sigue en el
      campo del buscador, igual que cuando encuentra el libro.
- [ ] C6 — Tras pulsar «Guardar» sin rellenar nada, al buscar desaparecen todas las marcas y textos de
      error y el mensaje de la barra.
- [ ] C7 — Con el campo del ISBN vacío o solo con espacios, «Buscar» muestra «Escribe un ISBN para
      buscar.» y el formulario conserva lo escrito.
- [ ] C8 — Un autor y una casa creados con «Nuevo» y «Nueva» siguen en sus listas, sin elegir, después
      de buscar. No se vuelven a pedir las listas a la org.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- «Nueva edición» (tarea 02): mientras tanto, ignora el evento nuevo.
- Apex.
