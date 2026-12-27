# Spec — 017 chore/book-search-jest-tests

Status: In progress

## Goal (the destination)

Cubrir con tests de Jest, que no dependen de la org, el comportamiento del buscador de
libros de la página de inicio (LWC `bookSearch`), para poder cambiarlo después sin
romperlo. Si un test descubre que el componente no cumple lo que aquí se describe, se
arregla el componente, nunca el test.

## In scope

- Tests de Jest del LWC `bookSearch`, con las dos llamadas a Apex sustituidas por mocks.
- Arreglar el componente, en la misma tarea, solo si un test descubre que no cumple algún
  requisito de esta spec. Si no falla nada, el componente no se toca.

## Out of scope

- El cruce de palabras entre campos, la búsqueda por alias del autor y el orden alfabético:
  se resuelven en Apex (`BookSearchController`), no en el componente.
- La imagen por defecto cuando el libro no tiene portada: la decide Apex.
- Cambios en Apex, metadata, la página `Library_Home` o cualquier otro componente.
- Cambios de comportamiento o de diseño del componente que no vengan de un test que falla.

## Requirements — observable behaviour

### Contrato con Apex (lo que simulan los mocks)

Las dos llamadas son imperativas, a `BookSearchController`:

- `getFilterOptions()` devuelve `{ tags, languages }`: dos listas de `{ label, value }`
  para los desplegables «Etiqueta» e «Idioma». Cada desplegable añade al principio su
  opción «Todas» (Etiqueta) o «Todos» (Idioma).
- `search({ text, tag, language })` devuelve `{ total, books }`. `total` es cuántos libros
  coinciden; `books`, los que se muestran (50 como máximo), cada uno con
  `{ id, name, coverUrl }`. `tag` y `language` van a `null` cuando su desplegable está en
  «Todas» o «Todos».

### Buscar

- El texto solo cuenta si tiene al menos una palabra de 2 letras o más.
- El artículo inicial no cuenta cuando le sigue otra palabra: «la i» no busca.
- Un artículo solo sí cuenta: «la» busca.
- Los signos del principio y del final de cada palabra no cuentan como letras: «¿a?» no
  busca. Signos: `"` `'` `(` `)` `[` `]` `«` `»` `¿` `¡` `,` `.` `:` `;` `!` `?` `…`.
- Sin texto válido y con los dos desplegables en «Todas» / «Todos», no se llama a `search`
  ni se muestran resultados.
- Si había resultados y se borra a mano el texto de la caja, con los dos desplegables en
  «Todas» / «Todos», los resultados desaparecen.
- Al escribir seguido, el componente espera 300 ms desde la última tecla y llama a
  `search` una sola vez, con el texto final.
- Al cambiar Etiqueta o Idioma busca al momento, sin esperar, haya texto o no.
- Si una búsqueda antigua responde después que una más nueva, no pisa los resultados de la
  nueva.

### Ver

- Cada libro se pinta con su portada (la `coverUrl` recibida) y su título (`name`), tal
  como llegan de Apex.
- El número de libros: «1 libro», «5 libros» o, si no hay ninguno, «Ningún libro coincide».
- El aviso «Se muestran los 50 primeros…» sale cuando `total` es mayor que 50 y no sale
  cuando es 50 justos.
- El indicador de carga se ve mientras se espera la respuesta de `search`.
- Si `search` falla, se muestra el mensaje de error de la búsqueda.
- Si `getFilterOptions` falla, se muestra el mensaje de error de los desplegables.

### Actuar

- «Borrar búsqueda» vacía la caja de texto, devuelve los desplegables a «Todas» y «Todos»
  y quita los resultados.
- Al pulsar un libro se navega a su página de registro estándar: objeto `Book__c`, acción
  `view`, con el `id` del libro.

## Constraints

- Jest con `@salesforce/sfdx-lwc-jest`, ya instalado. Los tests no dependen de la org.
- Jest ya se ejecuta en cada commit (tests relacionados con lo cambiado) y en el push
  (suite completa).
- Como el componente ya existe, lo esperado es que los tests salgan en verde a la primera.
- Los tests de Jest de esta tarea los escribe el agente principal (decisión del dueño,
  solo para esta tarea; quién escribe los Jest de componentes nuevos se decide aparte).
  El resultado esperado de cada test sale siempre de esta spec, nunca del código. Del
  componente solo se usa lo necesario para montarlo y localizar sus elementos.
- No se cambian `CLAUDE.md`, la definición de `test-writer` ni su hook.

## Impact on existing behaviour

- Ningún objeto se crea, cambia ni borra: la feature solo añade tests del LWC. Ningún
  comportamiento documentado en `docs/behaviour/` se ve afectado (None documented).
- Si un test obliga a arreglar el componente, el cambio se limita a cumplir esta spec.

## Acceptance (feature-level)

- Cada requisito de «Buscar», «Ver» y «Actuar» tiene su test de Jest.
- Jest está en verde.
- Al terminar, el informe dice qué fallaba en el componente y qué se cambió, o que no
  falló nada y el componente no se tocó.

## Open questions
