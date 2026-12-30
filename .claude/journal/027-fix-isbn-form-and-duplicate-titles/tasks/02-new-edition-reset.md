# Task 02 — Vaciar «Nueva edición» al buscar por ISBN

Branch: fix/isbn-form-and-duplicate-titles
Depends on: 01
Next: 03

## Objective

En «Nueva edición», buscar un ISBN vacía el formulario antes de que llegue la respuesta.

## Context

- **Estado inicial**, el que deja vaciar:
  - Edición: nombre, portada, ISBN, páginas, tipo, colección y nº en la colección, vacíos; idioma
    «Castellano».
  - Ubicación: casa, habitación, estantería y balda, sin elegir.
  - Libros: ninguno elegido, el buscador de libros vacío y sin resultados ni mensajes.
  - Avisos: ningún campo marcado con error, la barra sin mensaje y sin la tarjeta «No se ha guardado
    nada».
- También se cierra cualquier ventana «Nueva» abierta.
- Los campos se pueden usar mientras la búsqueda está en marcha. Lo escrito en ese rato se conserva,
  salvo en los campos que traiga la respuesta, que lo sustituyen. Si en ese rato se elige un libro, no
  se propone el título, como hoy.
- Esta pantalla no usa el idioma que trae la búsqueda: queda «Castellano», como hoy.
- Los textos de los mensajes de la búsqueda no cambian.

## Files to read

- `.claude/rules/lwc-lessons.md` — reglas de los LWC del proyecto.
- `force-app/main/default/lwc/newEdition/newEdition.js` — lo cambia.
- `force-app/main/default/lwc/newEdition/newEdition.html` — lo cambia.
- `force-app/main/default/lwc/newEdition/__tests__/newEdition.test.js` — lo cambia.
- `force-app/main/default/lwc/isbnLookup/isbnLookup.js` — su evento `search`.
- `force-app/main/default/lwc/editionFields/editionFields.js` — su método `reset()`.
- `force-app/main/default/lwc/newBook/newBook.js` — modelo: ya vacía el formulario (tarea 01).

## Work order

- `c-new-edition`: vaciar el formulario al recibir `search` de `c-isbn-lookup` (C1–C6). Las marcas y
  ventanas de `c-edition-fields` se quitan con su `reset()`.

### Jest — agente principal

Comando: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition`

### Existing tests to adjust

Ninguno: los que lanzan `found` sin `search` describen lo escrito durante la espera, que no cambia.

### Expected red

Todos los tests nuevos fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — Con la edición y la ubicación rellenas, un libro elegido y otro texto en el buscador de
      libros con sus resultados a la vista, al buscar un ISBN el formulario queda en el estado inicial
      con la respuesta aún pendiente.
- [ ] C2 — Una búsqueda de libros pendiente, o que responde después de vaciar, no muestra resultados ni
      error.
- [ ] C3 — Si la búsqueda encuentra la edición, el formulario tiene solo lo que trae la respuesta, y su
      título se propone en el buscador de libros y se busca, aunque antes hubiera un libro elegido.
- [ ] C4 — Si no conoce el ISBN o la búsqueda falla, el formulario queda en el estado inicial, con el
      mensaje de hoy en cada caso y el ISBN buscado en su campo.
- [ ] C5 — Tras un «Guardar» sin rellenar nada, y tras otro que la org rechaza, al buscar desaparecen
      las marcas de error, el mensaje de la barra y la tarjeta «No se ha guardado nada».
- [ ] C6 — Una colección creada con «Nueva» sigue en su lista, sin elegir, después de buscar. No se
      vuelven a pedir las listas a la org.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `isbnLookup`, `editionFields`, `copyLocation` y `newBook`.
- Apex.
