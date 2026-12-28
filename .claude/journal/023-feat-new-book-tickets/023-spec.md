# Spec — 023 feat/new-book-tickets

Status: In progress

## Goal (the destination)

Resolver los tickets 37, 41 y 42 (el 40 es un duplicado del 42): los formularios «Nuevo
libro» y «Nueva edición» se abren limpios después de crear o de cancelar, existe la etiqueta
«Espacio» y las etiquetas se eligen en un modal con buscador en lugar de en la lista doble
del formulario.

## In scope

- Ticket 37: limpiar los formularios «Nuevo libro» y «Nueva edición» al crear y al cancelar.
- Ticket 41: nueva etiqueta «Espacio».
- Tickets 42 y 40: resumen de etiquetas en el formulario y modal con buscador para elegirlas.

## Out of scope

- El campo de etiquetas (`Tags__c`) sigue siendo una multipicklist. No cambian el modelo ni
  el Apex. El único valor nuevo es «Espacio».
- El control de idiomas se queda como está.
- La opción 1 de la maqueta (select que se filtra), descartada por el owner.

## Requirements — observable behaviour

### Limpieza del formulario (ticket 37)

- Se aplica igual a «Nuevo libro» y a «Nueva edición».
- Al crear bien el libro (o la edición) y abrirse su ficha, el formulario queda limpio: al
  volver aparece con los valores iniciales, sin nada de lo anterior.
- Al pulsar «Cancelar», también queda limpio.
- Al salir de otra forma (por ejemplo, por la barra de navegación para buscar algo), lo
  escrito no se borra: al volver, el formulario sigue a medias, como se dejó. Se conserva
  mientras Lightning mantenga la página abierta; al recargar el navegador se pierde, porque
  no se guarda ningún borrador.
- Si el guardado falla, no se limpia nada: lo escrito sigue en pantalla.
- «Nuevo libro», cuando el libro se guarda pero no entero: el formulario queda limpio al
  salir de ese aviso hacia la ficha del libro. En «Corregir la edición», tanto guardar como
  «Cancelar» llevan a la ficha del libro, y las dos cosas lo dejan limpio.
- Al volver a un formulario a medias, sus desplegables no se recargan: una saga o un autor
  creados mientras tanto en otra página no aparecen hasta que el formulario se abre limpio.

### Etiqueta «Espacio» (ticket 41)

- «Espacio» (nombre API `Space`) es una etiqueta más de los libros y se puede elegir en
  «Nuevo libro». En la lista va entre «Escalada» y «Fábulas».

### Etiquetas en el formulario (ticket 42)

- Sustituye a la lista doble de etiquetas, en el mismo lugar del formulario.
- Título «Etiquetas (N)», con N = total de seleccionadas. Sin ninguna, «Etiquetas (0)».
- Se ven como máximo 6 etiquetas: las primeras por orden alfabético, no por el orden en que
  se añadieron. Son de solo lectura: para quitar una hay que abrir el modal.
- Con más de 6, detrás aparece «(N más)», con N = las que no se ven, en gris y no clicable.
  Con 6 o menos no aparece.
- Botón «Elegir etiquetas», siempre visible, que abre el modal. Mientras se guarda el libro
  está deshabilitado, como los demás botones de la pantalla.

### Modal de etiquetas (ticket 42)

- Título «Etiquetas». Arriba, un buscador con el texto de ayuda «Buscar etiqueta». Debajo,
  dos listas de altura fija con scroll: «Disponibles» a la izquierda y «Seleccionadas» a la
  derecha, con las flechas ▶ y ◀ entre ellas. Al pie, «Cancelar» y «Aceptar».
- Al abrirlo, el buscador está vacío, no hay nada marcado y las etiquetas ya elegidas están
  en «Seleccionadas».
- «Disponibles» y «Seleccionadas» van siempre enteras en orden alfabético, que es el orden
  de los valores en la metadata. Una etiqueta que cambia de lista ocupa su posición
  alfabética, no el final. Ejemplo: con «Novela» elegida, al añadir «Western» y «Aventuras»
  queda «Aventuras», «Novela», «Western».
- El buscador filtra solo «Disponibles», según se escribe. Busca el texto en cualquier parte
  de la etiqueta, sin distinguir tildes ni mayúsculas: «fic» encuentra «Ciencia Ficción».
  Ignora los espacios al principio y al final del texto, y trata la «ñ» como «n»: «espanola»
  encuentra «Guerra Civil Española».
- Si nada coincide, la lista muestra «Ninguna etiqueta disponible contiene ese texto».
- Un clic marca una etiqueta y otro la desmarca, sin Cmd ni Ctrl, en las dos listas.
- ▶ pasa a «Seleccionadas» todas las marcadas de «Disponibles», también las ocultas por el
  filtro. ◀ devuelve a «Disponibles» todas las marcadas de «Seleccionadas». Tras mover, no
  queda nada marcado en la lista de origen. Sin nada marcado en ella, la flecha no hace nada.
- Lo marcado se conserva al cambiar la búsqueda.
- La cabecera de cada lista muestra su número y, si hay marcadas, cuántas:
  «Disponibles (116) · 2 marcadas». Con una sola, «· 1 marcada».
- Con texto en el buscador, el número de «Disponibles» cuenta solo las que coinciden. Las
  marcadas se cuentan todas, también las ocultas por el filtro: «Disponibles (4) · 2
  marcadas».
- «Aceptar» cierra el modal y lleva la selección al formulario. «Cancelar» lo cierra y deja
  la selección como estaba antes de abrirlo.
- La tecla Escape hace lo mismo que «Cancelar». Un clic fuera del modal no hace nada.
- Teclado: con Tab se recorren el buscador, las etiquetas, las flechas y los botones; Intro
  o espacio marcan y desmarcan. Al abrir el modal, el cursor está en el buscador; al
  cerrarlo, el foco vuelve a «Elegir etiquetas».
- Un libro se guarda con las etiquetas elegidas en el modal.

## Constraints

- Maqueta: opción 2 de https://claude.ai/artifact/XMxakWndtWjHefyEkdTx63. Sus nombres de
  etiquetas son ilustrativos: los reales salen de la org.
- Medidas de la maqueta: modal de 800 px de ancho; listas de 312 px de alto; opciones de
  38 px de alto mínimo; etiquetas del formulario de 36 px de alto, con borde; buscador,
  flechas y botones de 44 px de alto.
- Colores: los mismos que ya usa la pantalla «Nuevo libro» (los del tema de la app), no los
  de la maqueta. De la maqueta se toman la disposición, los tamaños y los textos.
- El ticket 42 menciona `lightning-dual-listbox`, pero la pantalla usa hoy una lista doble
  propia, compartida con los idiomas. La lista doble propia se mantiene para los idiomas.
- El orden alfabético sustituye al «orden en que se añadieron» del ticket 42 y de la maqueta
  (decisión del owner, 2026-12-28).
- Jest cubre: el filtro, marcar varias entre búsquedas, añadir y quitar, «Aceptar»,
  «Cancelar» y el límite de 6 con su «(N más)»; y, en las dos pantallas, la limpieza al
  crear y al cancelar y que lo escrito se conserva si el guardado falla.

## Impact on existing behaviour

- `Book__c` — Alta de libros (`BookService.createBook`) → sin cambios: recibe las etiquetas
  igual que hoy.
- `Book__c` — no hay ningún comportamiento documentado sobre las etiquetas.
- Specs 021 y 022, apertura: «la pantalla siempre se abre vacía; no recuerda lo que se dejó
  a medias en una visita anterior» → cambia: solo se abre vacía tras crear o cancelar. Si se
  sale de otra forma, se conserva lo escrito (decisión del owner, 2026-12-28).
- Spec 021, «Selectores dobles» → deja de aplicarse a las etiquetas; sigue vigente para los
  idiomas.

## Acceptance (feature-level)

- Tras crear o cancelar, «Nuevo libro» y «Nueva edición» vuelven a abrirse limpias.
- Si se sale a medias por la barra de navegación, al volver sigue lo escrito.
- «Espacio» se puede elegir y guardar en un libro.
- «Nuevo libro» usa el modal y ya no usa una lista doble para las etiquetas.
- Un libro se guarda con las etiquetas elegidas en el modal.

## Open questions

Ninguna.
