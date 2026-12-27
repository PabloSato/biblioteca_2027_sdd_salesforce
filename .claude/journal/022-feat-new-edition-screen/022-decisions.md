# Journal 022 — feat/new-edition-screen — Decisions

Branch: feat/new-edition-screen

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-27 — Nombres y reparto entre pantallas (fase 2)

Decision:

- LWC `newEdition` (etiqueta «Nueva edición»), con target `lightning__UrlAddressable`,
  como `newBook`. Controlador `NewEditionController`, con su test `NewEditionControllerTest`.
- Apex: `newEdition` llama sin cambios a `NewBookController.getFormData`, `createOption` y
  `searchIsbn`. `NewEditionController` solo tiene lo nuevo: `searchBooks` y `saveEdition`
  con varios libros.
- LWC: se sacan de `newBook` cinco componentes compartidos, cada uno en su tarea y sin
  cambiar lo que hace «Nuevo libro»: `dualList`, `createDialog`, `copyLocation`,
  `editionFields` e `isbnLookup`.
- Tests Jest: al sacar un componente, los tests de ese comportamiento pasan a su propio
  test con las mismas comprobaciones; `newBook.test.js` se queda con lo suyo y con tests de
  conexión. Lo compartido se prueba una vez.
  Why: decisiones del propietario en la fase 2.
  Alternatives rejected: controlador nuevo completo o ampliar `NewBookController`; LWC
  independiente que repitiera la lógica de `newBook`; dejar los tests en `newBook` (se
  probaría dos veces lo compartido).
  Files touched: ninguno (fase 2).

### 2026-12-27 — Lo que «Nueva edición» hereda de la rama 021

Decision: se aplican igual que en «Nuevo libro»: aviso «No se ha podido cargar la pantalla.
Inténtalo de nuevo.» si falla la carga; «No se ha podido guardar. Inténtalo de nuevo.» en la
barra si «Guardar» falla sin respuesta de la org; «No se ha podido crear. Inténtalo de
nuevo.» en Nombre si «Crear» falla sin respuesta; «Crear» y «Cancelar» del diálogo
deshabilitados y Escape sin efecto mientras crea; orden alfabético = `Normalized_Name__c`,
también para los autores de cada libro.
Why: la spec no lo decía; decisión del propietario en la fase 2.
Alternatives rejected: ninguna.
Files touched: ninguno (fase 2).

### 2026-12-27 — Tarea 01: `dualList` (estado de marcas y tests)

Decision:

- `dualList` guarda internamente lo marcado y recibe lo seleccionado por `value`. El setter
  de `value` borra las marcas: así la búsqueda por ISBN, que fija un idioma desde fuera,
  sigue dejando la lista sin marcas, como antes. `change` lleva `detail.value` en el orden
  de `options`.
- Consecuencia aceptada: las marcas de Idiomas ya no sobreviven a desmarcar y volver a
  marcar «Añadir una edición con su copia», porque el componente se destruye con el
  `lwc:if`. Los valores seleccionados sí se conservan. Las marcas son estado visual, no datos.
- Tests: el test J4 de `newBook.test.js` pasa a `dualList.test.js` repartido en D1, D2 y D3,
  con las mismas comprobaciones. Se añaden dos tests propios del componente (opciones y
  cabeceras; el `value` externo borra las marcas). En `newBook.test.js`, `groupButtons` y
  `buttonByAriaLabel` buscan dentro del `shadowRoot` de cada `c-dual-list`: los elementos
  del selector ya no están en el de `newBook`. Los mismos helpers servirán a `newEdition`.
- CSS: las reglas del selector se mueven a `dualList.css`; `.button`, `.field` y `.label`
  quedan duplicadas en los dos componentes por el shadow DOM. `.group-title` se queda en
  `newBook.css` porque lo usa la ubicación.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios.
  Alternatives rejected: que `newBook` guardara también las marcas y se las pasara al
  componente (más estado compartido por un detalle visual).
  Files touched: `lwc/dualList/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.
