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

### 2026-12-28 — Tarea 05: revisión

- **Arreglado:** si la carga falla, `newBook` y `newEdition` la reintentan al volver (antes el error se quedaba hasta «Cancelar»).
- **Arreglado:** el modal de etiquetas se cierra cuando el libro se guarda pero no entero; antes reaparecía en «Corregir la edición» y daba error al cerrarlo.
- **Criterio del propietario sobre lo dejado a medias:** si al volver está, bien, y si no está, también; no se añade lógica para limpiarlo. Tras crear o cancelar, el formulario sí tiene que aparecer limpio.
- **Asumido:** al volver a un formulario sin guardar ni cancelar, las listas no se recargan.
- **Asumido:** el aviso «se ha guardado, pero no entero» sigue al volver por el menú, aunque el libro ya esté creado; limpiarlo perdería la corrección de la edición.
- **Asumido:** el modal de etiquetas no retiene el foco (con Tab se pasa a la página de detrás); la spec no lo pide.
- **Asumido:** con un diálogo abierto, si la pantalla se reconecta se pierde lo no aceptado.
- **Se deja, sin confirmar en la org:** Escape con la página oculta cerraría el modal; si Lightning no avisa al volver, las listas serían las de cuando se limpió, o lo escrito después podría borrarse en la vuelta siguiente.
- **Se deja:** la disposición frente a la maqueta se mira en la revisión final de la app. Conservar lo escrito depende de Lightning (ya aceptado en la tarea 01).
- **Verificación:** Jest 250 de 250 (5 tests nuevos, antes en rojo en la aserción), lint sin Critical ni High, deploy sin tests de Apex. Segunda pasada sin requisitos incumplidos.

Files touched: `force-app/main/default/lwc/newBook/`, `force-app/main/default/lwc/newEdition/`

### 2026-12-28 — Tarea 06: documentación y cierre

- **Nada que documentar** (confirmado por el propietario): la rama no cambia lo que pasa al guardar o borrar un registro.
- **Cierre:** no se mueve ninguna lección a las reglas generales; las dos decisiones de `status.md` solo valían para esta rama y ya constan en las entradas de las tareas 01 y 05.
