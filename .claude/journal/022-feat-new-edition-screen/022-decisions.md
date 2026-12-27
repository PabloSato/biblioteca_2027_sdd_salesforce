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
