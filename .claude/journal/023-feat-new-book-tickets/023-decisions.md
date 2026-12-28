# Journal 023 — feat/new-book-tickets — Decisions

Branch: feat/new-book-tickets

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-28 — Tarea 01: formularios limpios

- **Conservar lo escrito al salir no es crítico** (propietario): si se conserva, bien; si en la org no se conservara, no se trata como fallo. Limpiar tras crear o cancelar sí es requisito.
- **`reset()` y `clear()`** en `newBook` y `newEdition`: `reset()` pone los valores iniciales y llama a `getFormData`; `clear()` (al crear o cancelar) hace `reset()` y marca `stale` para recargar al volver. Todo estado nuevo del formulario se inicializa en `reset()`, no en `connectedCallback`.
- **Vuelta a la pantalla:** llega por `connectedCallback` o por `CurrentPageReference`; la primera consume `stale`. Que Lightning emita la referencia al volver a una página viva sigue sin comprobar en la org.
- **`getFormData` no es `cacheable=true`**, así que cada recarga va a la org.
- **Tests:** «sends no languages as null» comprueba los idiomas antes de guardar, porque después el formulario queda limpio. Los dos tests de C7 pasaban ya en rojo y quedan como protección.

### 2026-12-28 — Tarea 02: etiqueta «Espacio»

- **Valor `Space` («Espacio») en el value set `Tag`**, no predeterminado, entre `Climbing` y `Fables`, como fijaba la tarea. Sin desviaciones.
- **Sin tests:** que un valor de picklist exista y se pueda guardar es comportamiento de la plataforma.

### 2026-12-28 — Tarea 03: modal de etiquetas (`tagDialog`)

- **Componente independiente:** repite la forma de las listas y flechas de `dualList` sin compartir código, porque la tarea pedía no tocarlo.
- **Escape** se escucha en `window` (y se suelta en `disconnectedCallback`): un `onkeydown` en el modal no se entera si el foco está fuera de sus controles.
- **Búsqueda:** se comparan textos en NFD sin diacríticos y en minúsculas, así que la «ñ» cuenta como «n». Solo en este buscador.
- **Copia propia del valor:** `value` se copia al montar; quien usa el modal lo monta solo mientras está abierto.
- **Ventanas bajas:** el modal se desplaza con scroll dentro del fondo.
- **Jest:** escrito antes que el código; rojo 10 de 10 en la aserción, verde 10 de 10. Deploy sin tests de Apex. Sin desviaciones.

Files touched: `force-app/main/default/lwc/tagDialog/`

### 2026-12-28 — Tarea 04: etiquetas en «Nuevo libro»

- **Resumen:** se calcula filtrando `tagOptions` por `selectedTags` (orden de `getFormData`) y muestra 6 como máximo; el mismo getter (`chosenTags`) sirve para guardar `Tags__c`.
- **Modal:** `tagDialogOpen` se inicializa en `reset()`, así la limpieza del formulario también lo cierra.
- **Foco:** al aceptar o cancelar se enfoca «Elegir etiquetas» en el mismo manejador, porque el botón siempre está en pantalla.
- **Aspecto:** etiquetas y «(N más)» como `span` sin nada pulsable; borde `--library-color-field-border` y esquinas de 6 px; el botón, debajo y alineado a la izquierda. El título no es un `h2`, para que no parezca otra tarjeta.
- **Jest:** escrito antes que el código; rojo 15 fallos (nuevos y adaptados), todos en aserción; verde 91 de 91 con `tagDialog`. Deploy sin tests de Apex. Sin desviaciones.

Files touched: `force-app/main/default/lwc/newBook/`
