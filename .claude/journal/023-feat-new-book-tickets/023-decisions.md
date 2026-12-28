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
