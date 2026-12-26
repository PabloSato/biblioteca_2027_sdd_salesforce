# Task 01 — Tests de Jest del buscador `bookSearch`

Branch: chore/book-search-jest-tests
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Cubrir con tests de Jest, sin la org, cada requisito observable del LWC `bookSearch`, y
arreglar el componente solo si un test descubre que no cumple la spec.

## Context (spec slice)

Copiado de `017-spec.md`. Los textos exactos de los mensajes (marcados «(016)») vienen de
la spec aprobada de la rama 016 (`016-spec.md`), que definió el componente. El ejecutor no
necesita abrir ninguna de las dos.

### Objetivo y reglas

- Cubrir con tests de Jest, que no dependen de la org, el comportamiento del buscador de
  libros de la página de inicio (LWC `bookSearch`), para poder cambiarlo después sin
  romperlo. **Si un test descubre que el componente no cumple lo que aquí se describe, se
  arregla el componente, nunca el test.**
- Jest con `@salesforce/sfdx-lwc-jest`, ya instalado. Los tests no dependen de la org.
- Como el componente ya existe, lo esperado es que los tests salgan en verde a la primera.
- Estos tests de Jest los escribe **el agente principal**, no `test-writer` (decisión del
  dueño, solo para esta tarea). **El resultado esperado de cada test sale siempre de esta
  tarea, nunca del código.** Del componente solo se usa lo necesario para montarlo y
  localizar sus elementos (etiquetas, nombres de elementos, el evento `change` de los
  controles).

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
- Si `search` falla, se muestra el mensaje de error de la búsqueda: «No se ha podido hacer
  la búsqueda. Inténtalo de nuevo.» (016).
- Si `getFilterOptions` falla, se muestra el mensaje de error de los desplegables: «No se
  han podido cargar las etiquetas y los idiomas.» (016).

### Actuar

- «Borrar búsqueda» vacía la caja de texto, devuelve los desplegables a «Todas» y «Todos»
  y quita los resultados.
- Al pulsar un libro se navega a su página de registro estándar: objeto `Book__c`, acción
  `view`, con el `id` del libro.

### Fuera de alcance (de la spec)

- El cruce de palabras entre campos, la búsqueda por alias del autor y el orden alfabético:
  se resuelven en Apex (`BookSearchController`), no en el componente.
- La imagen por defecto cuando el libro no tiene portada: la decide Apex.
- Cambios en Apex, metadata, la página `Library_Home` o cualquier otro componente.
- Cambios de comportamiento o de diseño del componente que no vengan de un test que falla.

## Work order

1. Crear `force-app/main/default/lwc/bookSearch/__tests__/bookSearch.test.js` (la carpeta
   `__tests__/` está en `.forceignore`: no se despliega).
2. Mocks:
   - `@salesforce/apex/BookSearchController.getFilterOptions` y
     `@salesforce/apex/BookSearchController.search`, sustituidos por mocks de Jest. Por
     defecto, `getFilterOptions` resuelve con
     `{ tags: [{ label: "Fantasía", value: "Fantasia" }], languages: [{ label: "Inglés", value: "en" }] }`
     y `search` resuelve con `{ total: 0, books: [] }`, salvo que el test diga otra cosa.
   - La navegación, con el stub de `lightning/navigation` que trae `sfdx-lwc-jest`.
   - Temporizadores falsos de Jest para la espera de 300 ms.
   - Entre tests: desmontar el componente del DOM, limpiar los mocks y volver a los
     temporizadores reales.
3. Un test por fila de la tabla siguiente, con el nombre en castellano que se da (los
   `describe` son «Buscar», «Ver» y «Actuar»). «Escribir» es disparar `change` en la caja de
   texto con `detail.value`; «elegir» es disparar `change` en el desplegable con
   `detail.value`. «Resultados» son los libros pintados y el contador.

   | #   | Bloque | Test                                                                     | Preparación y acción                                                                                                                                                                                                     | Comprobación                                                                                                                                                                            |
   | --- | ------ | ------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
   | 1   | Buscar | `no busca con palabras de menos de 2 letras`                             | Escribir `"a b"` y avanzar 300 ms.                                                                                                                                                                                       | `search` no se ha llamado; no hay contador ni libros.                                                                                                                                   |
   | 2   | Buscar | `no cuenta el artículo inicial si le sigue otra palabra`                 | Escribir `"la i"` y avanzar 300 ms.                                                                                                                                                                                      | `search` no se ha llamado; no hay contador ni libros.                                                                                                                                   |
   | 3   | Buscar | `busca con un artículo solo`                                             | Escribir `"la"` y avanzar 300 ms.                                                                                                                                                                                        | `search` se ha llamado una vez con `{ text: "la", tag: null, language: null }`.                                                                                                         |
   | 4   | Buscar | `no cuenta los signos de los extremos de cada palabra`                   | Escribir `"¿a?"` y avanzar 300 ms.                                                                                                                                                                                       | `search` no se ha llamado; no hay contador ni libros.                                                                                                                                   |
   | 5   | Buscar | `quita los resultados al borrar a mano el texto`                         | `search` resuelve con 1 libro. Escribir `"harry"`, avanzar 300 ms, esperar a que se pinte. Escribir `""`.                                                                                                                | No hay contador ni libros.                                                                                                                                                              |
   | 6   | Buscar | `espera 300 ms desde la última tecla y busca una vez con el texto final` | Escribir `"ha"`, avanzar 200 ms, escribir `"har"`, avanzar 200 ms, escribir `"harry"`, avanzar 299 ms.                                                                                                                   | `search` no se ha llamado. Avanzar 1 ms más: `search` se ha llamado una sola vez, con `text: "harry"`.                                                                                  |
   | 7   | Buscar | `busca al momento al elegir etiqueta, sin texto`                         | Sin escribir nada, elegir `"Fantasia"` en Etiqueta, sin avanzar los temporizadores.                                                                                                                                      | `search` se ha llamado una vez con `tag: "Fantasia"` y `language: null`.                                                                                                                |
   | 8   | Buscar | `busca al momento al elegir idioma, con texto`                           | Escribir `"harry"`, avanzar 300 ms (1.ª llamada). Elegir `"en"` en Idioma, sin avanzar los temporizadores.                                                                                                               | `search` lleva 2 llamadas; la 2.ª es `{ text: "harry", tag: null, language: "en" }`.                                                                                                    |
   | 9   | Buscar | `una respuesta antigua no pisa la nueva`                                 | `search` devuelve promesas que el test resuelve a mano. Escribir `"harry"`, avanzar 300 ms (búsqueda A); escribir `"potter"`, avanzar 300 ms (búsqueda B). Resolver B con 1 libro «Potter», luego A con 1 libro «Harry». | Se ve el libro «Potter» y no «Harry».                                                                                                                                                   |
   | 10  | Ver    | `pinta cada libro con su portada y su título tal como llegan`            | `search` resuelve con `total: 2` y dos libros con `id`, `name` y `coverUrl` distintos. Escribir `"harry"`, avanzar 300 ms.                                                                                               | Se ven 2 libros; cada uno tiene una imagen con `src` igual a su `coverUrl` y su `name` como texto visible, en el orden recibido.                                                        |
   | 11  | Ver    | `muestra el número de libros` (`it.each`, 3 filas)                       | `search` resuelve con `total` 1, 5 y 0 (con tantos libros como `total`). Escribir `"harry"`, avanzar 300 ms.                                                                                                             | Texto «1 libro», «5 libros» y «Ningún libro coincide», respectivamente.                                                                                                                 |
   | 12  | Ver    | `avisa de los 50 primeros cuando el total pasa de 50`                    | `search` resuelve con `total: 51` y 50 libros. Escribir `"harry"`, avanzar 300 ms.                                                                                                                                       | Se ve un texto que empieza por «Se muestran los 50 primeros».                                                                                                                           |
   | 13  | Ver    | `no avisa con 50 justos`                                                 | `search` resuelve con `total: 50` y 50 libros. Escribir `"harry"`, avanzar 300 ms.                                                                                                                                       | No hay ningún texto «Se muestran los 50 primeros»; el contador dice «50 libros» (para que el test no pase con el componente vacío).                                                     |
   | 14  | Ver    | `muestra la carga mientras espera a search`                              | `search` devuelve una promesa que el test resuelve a mano. Escribir `"harry"`, avanzar 300 ms.                                                                                                                           | Se ve el indicador de carga (`lightning-spinner`). Tras resolver la promesa, ya no se ve.                                                                                               |
   | 15  | Ver    | `muestra el error de la búsqueda si search falla`                        | `search` rechaza. Escribir `"harry"`, avanzar 300 ms.                                                                                                                                                                    | Se ve «No se ha podido hacer la búsqueda. Inténtalo de nuevo.»                                                                                                                          |
   | 16  | Ver    | `muestra el error de los desplegables si getFilterOptions falla`         | `getFilterOptions` rechaza. Montar el componente.                                                                                                                                                                        | Se ve «No se han podido cargar las etiquetas y los idiomas.»                                                                                                                            |
   | 17  | Actuar | `Borrar búsqueda deja todo como al principio`                            | `search` resuelve con 1 libro. Escribir `"harry"`, elegir `"Fantasia"` en Etiqueta y `"en"` en Idioma; esperar a que se pinte. Pulsar «Borrar búsqueda».                                                                 | La caja de texto vale `""`; Etiqueta muestra la opción «Todas» e Idioma la opción «Todos» (su `value` es el de la opción cuya `label` es «Todas» / «Todos»); no hay contador ni libros. |
   | 18  | Actuar | `pulsar un libro abre su página de registro`                             | `search` resuelve con 1 libro de `id` `"a01000000000001AAA"`. Escribir `"harry"`, avanzar 300 ms. Pulsar el libro.                                                                                                       | La navegación recibe `type: "standard__recordPage"` y `attributes` `{ recordId: "a01000000000001AAA", objectApiName: "Book__c", actionName: "view" }`.                                  |
   - El requisito «Sin texto válido y con los dos desplegables en Todas / Todos, no se
     llama a `search` ni se muestran resultados» queda cubierto por las comprobaciones de
     los tests 1, 2 y 4; no lleva test propio.
   - Cada comprobación usa los valores exactos de la tabla: nada de «existe algún
     elemento» sin mirar su contenido.

4. Ejecutar Jest solo para el componente:
   `npx sfdx-lwc-jest -- force-app/main/default/lwc/bookSearch` (anunciarlo y esperar
   aprobación).
5. Si algún test falla:
   - Comprobar primero que el test sigue la tabla. Si el fallo es del test (montaje,
     selector, espera), arreglar el test sin cambiar lo que comprueba.
   - Si el fallo es del componente (no cumple la spec), arreglar
     `bookSearch.js`/`bookSearch.html` lo mínimo para cumplirla, sin otros cambios, y
     anotarlo en `017-decisions.md` (qué fallaba y qué se cambió).
   - Si un test parece contradecir la spec o no se puede escribir tal como está, parar y
     avisar al dueño. Nunca debilitar una comprobación.
6. Anotar en `017-decisions.md` el resultado: qué fallaba y qué se cambió, o que no falló
   nada y el componente no se tocó.

### Resultado esperado al ejecutar Jest por primera vez

Como el componente ya existe, aquí no hay «rojo» de TDD: lo esperado es verde.

| #    | Esperado     | Por qué                                                                        |
| ---- | ------------ | ------------------------------------------------------------------------------ |
| 1–18 | Pasa         | El componente ya está hecho (rama 016) y debería cumplir la spec.              |
| —    | No se testea | Cruce de palabras, alias, orden y portada por defecto: Apex, fuera de alcance. |

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `bookSearch.test.js` tiene los 18 tests de la tabla (el 11 con sus 3 filas) y cada
      uno comprueba exactamente lo que dice su columna «Comprobación».
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/bookSearch` en verde, leída la
      salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: **solo si se cambió `bookSearch.js` o
      `bookSearch.html`**. Si solo se añadió `__tests__/`, no se ejecuta: no hay nada que
      subir a la org (el gate subiría el bundle sin cambios).
- [ ] `017-decisions.md` dice qué fallaba y qué se cambió, o que no falló nada.
- [ ] Gates pass with this task applied alone (no dependency on a later task).
- [ ] El commit pasa los hooks de lint-staged (prettier, eslint y Jest relacionado) sin
      saltárselos.

## Out of scope for this task

- Apex (`BookSearchController`, `TextNormalizer`), metadata, `Library_Home` y cualquier
  otro componente.
- Cambios en `bookSearch` que no vengan de un test de esta tabla que falla.
- `CLAUDE.md`, la definición de `test-writer` y sus hooks.
- Tests de Apex o de cualquier otro LWC.
