# Task 04 — Aspecto de «Buscar libros», con campos y botón nativos

Branch: feat/home-client-design
Depends on: 02, 03
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`bookSearch` tiene el aspecto del cliente, con tarjeta, campo de búsqueda (lupa y «x»),
desplegables, botón y cuadrícula nativos, y se comporta igual que antes.

## Context (spec slice)

Copiado del spec (`019-spec.md`). El ejecutor no necesita abrir el spec.

### Comunes (ya aplicados en `addRecords` por la tarea 02)

- Colores solo vía las variables de `libraryTheme` (tarea 02); ningún color suelto. Las que
  usa este componente: `--library-color-text` (#16233a), `--library-color-text-muted`
  (#44506a), `--library-color-brand` (#0b57a4), `--library-color-surface` (#ffffff),
  `--library-color-border` (#cfd6e2), `--library-color-field-border` (#76829a),
  `--library-color-divider` (#dfe4ec), `--library-color-focus` (#0b57a4).
- Colores que traen los componentes de Salesforce que se mantienen (rojo de los avisos de
  error, spinner, gris de la lupa y de la «x»): se quedan como están, fuera del módulo.
- Letra: `system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif`; 15px; interlineado 1.4;
  texto #16233a, salvo donde se diga otra cosa.
- Tarjeta: fondo #ffffff, borde 1px #cfd6e2, esquinas 8px, 24px de margen interior. Todo el
  contenido empieza en el mismo margen izquierdo: título, campos, número de libros y
  portadas.
- Foco: contorno de 2px sólido, color «Foco», separado 2px; solo al navegar con teclado. Lo
  tienen el campo de búsqueda, la «x», los dos desplegables, «Borrar búsqueda» y cada libro
  de la cuadrícula (rodea portada y título juntos).
- Ratón: cursor de mano sobre lo que se puede pulsar; ningún color cambia al pasar el ratón.

### bookSearch

- 20px de separación vertical entre título, fila de campos y resultados.
- Título «Buscar libros»: 24px, negrita, interlineado 1.2.
- Fila de campos: 16px de separación, alineados por abajo; si no caben, saltan de línea.
  Búsqueda `flex: 999 1 380px`; Etiqueta e Idioma `flex: 1 1 170px` cada uno.
- Cada campo con su etiqueta visible encima, a 6px: 14px, peso normal, #44506a. Textos:
  «Título, autor, saga, universo o colección», «Etiqueta» e «Idioma».
- Campo de búsqueda: 46px de alto, letra de 17px, 14px de margen interior lateral más el
  hueco que necesite la lupa, borde 1px #76829a, esquinas de 6px.
- Lupa: a la izquierda dentro del campo, solo decorativa, no se puede pulsar.
- «x»: a la derecha dentro del campo; solo se ve cuando el campo tiene texto. El margen
  interior derecho es 14px más el hueco de la «x», y el texto nunca queda debajo de ella.
  Nombre accesible «Borrar texto». Al pulsarla (o activarla con Intro o Espacio) vacía el
  texto y devuelve el foco al campo; el efecto es el mismo que borrar el texto a mano: sin
  filtros puestos, los resultados desaparecen; con algún filtro, se busca solo con los
  filtros. No toca los filtros (a diferencia de «Borrar búsqueda»).
- Lupa y «x» usan los mismos iconos estándar de Salesforce que hoy, con el tamaño y el gris
  que tienen ahora.
- No se ve la «x» propia del navegador: solo hay una.
- Desplegables: 46px de alto, letra de 15px, 10px de margen interior lateral, borde 1px
  #76829a, esquinas de 6px. Primera opción «Todas» en Etiqueta y «Todos» en Idioma. La
  lista abierta es la del navegador o del móvil (propietario).
- Resultados: solo se ven con texto o algún filtro puesto (como hoy). Los separa de los
  campos una línea de 1px #dfe4ec, con 16px debajo de ella.
- Primera línea de resultados: a la izquierda el número de libros en negrita («1 libro»,
  «3 libros» o «Ningún libro coincide»); a la derecha, en la misma línea y centrado en
  vertical con el número, «Borrar búsqueda». Si no caben, el botón baja, con 12px de
  separación.
- «Borrar búsqueda»: 44px de alto mínimo, 16px de margen interior lateral, fondo #ffffff,
  texto y borde de 1px #0b57a4, peso normal, esquinas de 6px.
- 16px más abajo, portadas en cuadrícula `repeat(auto-fill, minmax(132px, 1fr))`, 20px de
  separación. Cada libro mide 190px de ancho como máximo. El número por fila depende del
  ancho (1 por fila en pantallas de menos de unos 390px, alineado a la izquierda);
  sustituye la regla de la spec 016 (propietario).
- Cada libro: portada a todo el ancho de su celda, proporción 2:3, esquinas de 4px; título
  8px debajo, alineado a la izquierda, peso 600, #16233a, interlineado 1.3; sin aspecto de
  enlace (ni azul ni subrayado). Portada y título siguen abriendo el libro como hoy.
- Mensajes sin medida del cliente (propietario), con la letra general (15px, #16233a, peso
  normal):
  - Aviso «Se muestran los 50 primeros…» (cuando el total pasa de 50): debajo de la línea
    del número de libros y «Borrar búsqueda», con 16px por encima y 16px hasta las portadas.
  - Error de búsqueda: en el sitio del número de libros, a la izquierda; «Borrar búsqueda»
    sigue a la derecha y, si no cabe, baja con 12px de separación.
  - Error al cargar etiquetas e idiomas: debajo de la fila de campos, a todo el ancho, a
    20px.
  - Mientras carga: el mismo spinner estándar de hoy, encima de la zona de resultados.
  - Los dos avisos de error mantienen el aspecto de error estándar de Salesforce de hoy.
- Todo lo demás del comportamiento sigue igual (spec 016): cuándo se busca (300 ms desde la
  última tecla mientras se escribe; al momento al cambiar un desplegable), qué cuenta como
  criterio, textos, avisos, «Borrar búsqueda» y lo que se abre al pulsar un libro.

### Restricciones

- Tarjeta, campo de búsqueda, desplegables (`select`) y «Borrar búsqueda» en HTML nativo
  accesible; lupa y «x» con `lightning-icon`; se quedan `lightning-spinner` y los avisos de
  error SLDS (propietario). Los styling hooks de componente (`--slds-c-*`) no están
  soportados en SLDS 2 y sobrescribir el interior de un componente base tampoco.
- Medidas y colores del cliente tal cual.
- Lo visual se da por bueno si el deploy pasa. El comportamiento lo cubren los tests Jest.

## Files to read

- `force-app/main/default/lwc/bookSearch/bookSearch.html` — lo cambia.
- `force-app/main/default/lwc/bookSearch/bookSearch.js` — lo cambia lo justo para los controles nativos y la «x»; las reglas de búsqueda no cambian.
- `force-app/main/default/lwc/bookSearch/bookSearch.css` — lo cambia.
- `force-app/main/default/lwc/bookSearch/__tests__/bookSearch.test.js` — lo adapta y amplía.
- `force-app/main/default/lwc/libraryTheme/` — creado en la tarea 02; lo importa.
- `force-app/main/default/lwc/addRecords/` — tarea 02: modelo de importación de `libraryTheme`, tarjeta, botón nativo y foco.
- `force-app/main/default/lwc/latestAdditions/` — tarea 03: modelo de la cuadrícula y de cada libro.

## Work order

- Aplicar el Context con controles nativos; importar `libraryTheme`.
- Escribir en el campo dispara la búsqueda tecla a tecla, como hoy: no espera a salir del
  campo.
- Al cargar las opciones, los desplegables siguen mostrando «Todas» / «Todos» elegidos.
  Tras «Borrar búsqueda», los dos vuelven a mostrarlos y el campo queda vacío.
- Jest, agente principal: adaptar los tests actuales al HTML nativo (escribir = eventos de
  tecleo en el campo; elegir = cambio del desplegable; pulsar = clic en el botón nativo),
  cada uno con el mismo caso y el mismo resultado esperado, y añadir B-x1 a B-x5. Los
  resultados esperados salen de este documento, no del código. Escribir los tests antes de
  cambiar el componente y comprobar el rojo de la tabla. Ejecutar solo este componente
  (anunciarlo y esperar aprobación):
  `npx sfdx-lwc-jest -- force-app/main/default/lwc/bookSearch`.

## Definition of done

**Automatic checks (agent verifies, in order):**

LWC (`bookSearch.test.js`, Jest):

- [ ] Todos los tests actuales («Buscar», «Ver» y «Actuar») adaptados al HTML nativo, cada
      uno con su mismo caso y resultado esperado, y en verde.
- [ ] B-x1 — Etiquetas: los tres campos tienen como nombre accesible «Título, autor, saga,
      universo o colección», «Etiqueta» e «Idioma».
- [ ] B-x2 — Opciones: Etiqueta muestra «Todas» y después las etiquetas cargadas; Idioma,
      «Todos» y después los idiomas; los dos con «Todas» / «Todos» elegido. Si la carga
      falla, solo «Todas» / «Todos».
- [ ] B-x3 — La «x» no está con el campo vacío y aparece al escribir; se llama «Borrar
      texto».
- [ ] B-x4 — Con texto y sin filtros, con resultados: pulsar la «x» vacía el campo, quita
      los resultados, no llama a `search` y deja el foco en el campo.
- [ ] B-x5 — Con texto y Etiqueta elegida: pulsar la «x» vacía el campo, deja la Etiqueta
      como estaba, devuelve el foco al campo y, tras la misma espera de 300 ms que al borrar
      a mano, busca una vez con texto vacío y esa etiqueta.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/bookSearch` en verde, leída la salida
      entera.

No tested — browser: activar la «x» con Intro o Espacio (comportamiento nativo de un botón),
que no aparezca la «x» del navegador, y que el foco solo se vea con teclado.

Rojo esperado (tests escritos antes de cambiar el componente):

| Test                     | Rojo esperado     | Por qué                                                                                                     |
| ------------------------ | ----------------- | ----------------------------------------------------------------------------------------------------------- |
| Tests actuales adaptados | rojo por aserción | buscan campo, desplegables y botón nativos, que aún no existen                                              |
| B-x1, B-x2               | rojo por aserción | hoy las etiquetas y opciones están dentro de `lightning-input` / `lightning-combobox`, no en campos nativos |
| B-x3–B-x5                | rojo por aserción | hoy no hay «x» propia                                                                                       |

Revisión del diff:

- [ ] El CSS de `bookSearch` no tiene colores sueltos; no hay `--slds-c-*` ni selectores de
      clases internas de componentes base.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `BookSearchController` y cualquier Apex; las reglas de búsqueda.
- `latestAdditions` (tarea 03), `addRecords` y `libraryTheme` (tarea 02), la plantilla
  (tarea 01).
