# Spec — 019 feat/home-client-design

Status: In progress

## Goal (the destination)

La página de inicio de la app Biblioteca (App Page `Library_Home`, «Inicio») tiene exactamente
el aspecto que ha pedido el cliente, con sus medidas, colores y textos tal cual (sin redondear
ni sustituir por valores de SLDS), y con los colores definidos en un único sitio para poder
cambiarlos después. Es un cambio solo de aspecto: la página se comporta exactamente igual que
antes.

## In scope

- Aspecto de los tres LWC de la página: `bookSearch`, `latestAdditions` y `addRecords`.
- Distribución de la plantilla Aura `appHomeHeaderTwoColumnsRightSidebar`.
- Un único módulo LWC de solo CSS con los colores como variables CSS, importado por los tres
  componentes.
- Adaptar los tests Jest existentes de los tres LWC cuando cambie su HTML, comprobando el
  mismo comportamiento.
- Deploy de todo a la org `biblioteca`.

## Out of scope

- Cualquier cambio de comportamiento: búsqueda, filtros, pestañas, datos que se cargan y lo
  que se abre al pulsar cada elemento.
- Apex, objetos, campos, permission sets, la FlexiPage (qué componente va en qué región), la
  pestaña y la app.
- La cabecera estándar «Inicio» (con su icono) y el color de fondo de la página: son de
  Salesforce; no se ocultan ni se cambian con CSS.
- La imagen `Default_Cover`: se sigue usando tal cual.
- Activar «Nuevo libro» y «Nueva edición»: siguen desactivados.

## Requirements — observable behaviour

### Colores

- Todos los colores que aplican los tres componentes salen de variables CSS de un único
  módulo LWC de solo CSS. Ningún componente escribe un color suelto.

| Uso                                                      | Valor   |
| -------------------------------------------------------- | ------- |
| Texto principal                                          | #16233a |
| Etiquetas de campos y pestañas inactivas                 | #44506a |
| Azul de botones y pestaña activa                         | #0b57a4 |
| Fondo de tarjetas, campos y botones con borde            | #ffffff |
| Borde de tarjetas y línea bajo las pestañas              | #cfd6e2 |
| Borde de los campos                                      | #76829a |
| Línea entre filtros y resultados                         | #dfe4ec |
| Foco (decidido por el propietario; el cliente no lo dio) | #0b57a4 |

- Botones desactivados («Nuevo libro» y «Nueva edición», los dos iguales), decididos por el
  propietario como variables propias del módulo; no tienen que coincidir con los grises de
  antes:

| Uso                        | Valor   |
| -------------------------- | ------- |
| Fondo de botón desactivado | #f3f3f3 |
| Borde de botón desactivado | #c9c9c9 |
| Texto de botón desactivado | #747474 |

- Colores que traen los componentes de Salesforce que se mantienen (rojo de los avisos de
  error, spinner, gris de la lupa y de la «x»): se quedan como están y fuera del módulo. La
  regla de «ningún color suelto» se aplica a los colores que escriben los componentes.
- «Foco» es una variable propia, separada del azul de botones aunque hoy tenga el mismo
  valor, para que el cliente pueda cambiarla por separado.

### Foco y ratón

- Foco: contorno de 2px sólido, color «Foco», separado 2px del control. Solo se ve al
  navegar con teclado, no al pulsar con el ratón. Lo tienen el campo de búsqueda, la «x»,
  los dos desplegables, los cuatro botones, las pestañas y cada libro, edición o copia de
  las cuadrículas (el contorno rodea portada y título juntos).
- Ratón: sobre lo que se puede pulsar, el cursor pasa a mano. Ningún color cambia al pasar
  el ratón. Los botones desactivados no reaccionan al ratón.

### Letra

- Los tres componentes: `system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif`; 15px;
  interlineado 1.4, salvo donde se diga otra cosa. Texto en #16233a salvo donde se diga
  otra cosa.

### Distribución de la página (plantilla)

- Contenido centrado, 1360px de ancho máximo, incluidos 24px de margen interior a cada lado.
- 24px de separación entre bloques, en vertical y en horizontal.
- Arriba, `bookSearch` a todo el ancho del contenido.
- Debajo, dos columnas alineadas por arriba: izquierda `latestAdditions`
  (`flex: 999 1 560px`, `min-width: 0`), derecha `addRecords` (`flex: 1 1 260px`), unos
  260px.
- Si no caben las dos, la derecha baja debajo y ambas ocupan todo el ancho. Tiene que verse
  bien en móvil.
- La plantilla solo coloca: no pone colores ni fondo.

### Tarjetas (los tres componentes)

- Fondo #ffffff, borde de 1px #cfd6e2, esquinas de 8px, 24px de margen interior.
- Todo el contenido de la tarjeta empieza en el mismo margen izquierdo: título, campos,
  número de libros y portadas.

### bookSearch

- 20px de separación vertical entre título, fila de campos y resultados.
- Título «Buscar libros»: 24px, negrita, interlineado 1.2.
- Fila de campos: 16px de separación, alineados por abajo; si no caben, saltan de línea.
  Búsqueda `flex: 999 1 380px`; Etiqueta e Idioma `flex: 1 1 170px` cada uno.
- Cada campo con su etiqueta visible encima, a 6px: 14px, peso normal, #44506a. Textos:
  «Título, autor, saga, universo o colección», «Etiqueta» e «Idioma».
- Campo de búsqueda: 46px de alto, letra de 17px, 14px de margen interior lateral más el
  hueco que necesite la lupa, borde 1px #76829a, esquinas de 6px. Conserva la lupa y la «x»
  de borrar.
- Lupa: a la izquierda dentro del campo, solo decorativa, no se puede pulsar.
- «x»: a la derecha dentro del campo; solo se ve cuando el campo tiene texto. El margen
  interior derecho es 14px más el hueco de la «x», y el texto nunca queda debajo de ella.
  Nombre accesible «Borrar texto». Al pulsarla (o activarla con Intro o Espacio) vacía el
  texto y devuelve el foco al campo; el efecto es el mismo que borrar el texto a mano: sin
  filtros puestos, los resultados desaparecen; con algún filtro, se busca solo con los
  filtros. No toca los filtros (a diferencia de «Borrar búsqueda»).
- Lupa y «x» usan los mismos iconos estándar de Salesforce que hoy, con el tamaño y el gris
  que tienen ahora; ese gris viene del icono, no del módulo de colores.
- No se ve la «x» propia del navegador: solo hay una.
- Desplegables: 46px de alto, letra de 15px, 10px de margen interior lateral, borde 1px
  #76829a, esquinas de 6px. Primera opción «Todas» en Etiqueta y «Todos» en Idioma.
- Resultados: solo se ven con texto o algún filtro puesto (como hoy). Los separa de los
  campos una línea de 1px #dfe4ec, con 16px debajo de ella.
- Primera línea de resultados: a la izquierda el número de libros en negrita («1 libro»,
  «3 libros» o «Ningún libro coincide»); a la derecha, en la misma línea y centrado en
  vertical con el número, «Borrar búsqueda». Si no caben, el botón baja, con 12px de
  separación.
- «Borrar búsqueda»: 44px de alto mínimo, 16px de margen interior lateral, fondo #ffffff,
  texto y borde de 1px #0b57a4, peso normal, esquinas de 6px.
- 16px más abajo, portadas en cuadrícula `repeat(auto-fill, minmax(132px, 1fr))`, 20px de
  separación. Cada libro mide 190px de ancho como máximo.
- Mensajes sin medida del cliente (decididos por el propietario), con la letra general
  (15px, #16233a, peso normal):
  - Aviso «Se muestran los 50 primeros…» (cuando el total pasa de 50): debajo de la línea
    del número de libros y «Borrar búsqueda», con 16px por encima y 16px hasta las portadas.
  - Error de búsqueda: en el sitio del número de libros, a la izquierda; «Borrar búsqueda»
    sigue a la derecha y, si no cabe, baja con 12px de separación.
  - Error al cargar etiquetas e idiomas: debajo de la fila de campos, a todo el ancho, a
    20px.
  - Mientras carga: el mismo spinner estándar de hoy, encima de la zona de resultados.
  - Los dos avisos de error mantienen el aspecto de error estándar de Salesforce de hoy.

### latestAdditions

- 20px de separación vertical entre título, pestañas y portadas.
- Título «Últimos añadidos»: 20px, negrita, interlineado 1.2.
- Pestañas: 44px de alto mínimo, 18px de margen interior lateral, 4px entre ellas, una línea
  de 1px #cfd6e2 debajo de todas a todo el ancho. Activa: texto #0b57a4, peso 600, línea
  inferior de 3px #0b57a4. Inactivas: texto #44506a, peso normal, sin línea propia.
- Funcionan igual que hoy (confirmado por el propietario):
  - Al cargar la página, la activa es siempre «Libros». No se recuerda la última elegida.
  - Pulsar una pestaña la activa y muestra su panel; solo se ve el panel de la activa.
  - Con el tabulador solo se entra en la pestaña activa; el siguiente tabulador va al
    contenido de su panel (primer libro, o el texto o aviso si no hay libros).
  - Flecha derecha o abajo: activa en el acto la pestaña siguiente; desde «Copias» vuelve a
    «Libros». Flecha izquierda o arriba: la anterior; desde «Libros» va a «Copias». No hay
    otras teclas (ni Inicio ni Fin).
  - Si las pestañas no caben a lo ancho (p. ej. en un móvil de 360px), siguen en una sola
    fila que se desplaza de lado con el dedo; la línea de 1px #cfd6e2 sigue a todo el ancho
    y la pestaña que no cabe queda cortada en el borde. Ninguna medida cambia. Al llegar con
    el teclado a una pestaña que no se ve, la fila se desplaza hasta que se vea.
  - Para lectores de pantalla: el grupo de pestañas se llama «Últimos añadidos»; cada
    pestaña se anuncia con su nombre y si está seleccionada; cada panel va ligado a su
    pestaña.
- Portadas en cuadrícula `repeat(auto-fill, minmax(132px, 1fr))`, 24px de separación
  vertical y 20px horizontal. Sin ancho máximo por libro.
- Pestaña sin registros («Todavía no hay libros.», etc.) o con error de carga: el texto o el
  aviso ocupa el sitio de las portadas, a 20px de las pestañas. El texto, con la letra
  general (15px, #16233a, peso normal); el aviso, con el aspecto de error estándar de
  Salesforce de hoy.
- En «Copias», el texto de cada copia tiene el mismo estilo que el título de los libros.

### Libros por fila

- Las dos cuadrículas aplican la regla del cliente tal cual, así que el número de libros por
  fila depende del ancho. Con menos de unos 390px de pantalla queda 1 por fila: en «Últimos
  añadidos» ocupa todo el ancho de la tarjeta; en «Buscar libros» mide 190px como máximo y
  queda alineado a la izquierda. Con más ancho, 2 o más.
- Sustituye la regla de las specs 016 y 018 (2 por fila en teléfono, 4 en tableta, 6 en
  escritorio). Es un cambio de aspecto que el propietario ha aceptado.

### Cada libro, edición o copia de las cuadrículas

- Portada a todo el ancho de su celda, proporción 2:3, esquinas de 4px.
- Título 8px debajo, alineado a la izquierda: peso 600, #16233a, interlineado 1.3. Sin
  aspecto de enlace (ni azul ni subrayado). Portada y título siguen abriendo lo mismo que
  hoy.

### addRecords

- Título «Añadir»: 20px, negrita, interlineado 1.2, con 20px hasta el primer botón.
- Tres botones a todo el ancho de la tarjeta, 12px entre ellos, en este orden: «Nuevo
  libro», «Nueva edición», «Nueva copia». 48px de alto mínimo, 16px de margen interior
  lateral, peso 600, borde de 1px, esquinas de 6px.
- «Nuevo libro» (principal): fondo y borde #0b57a4, texto #ffffff. Los otros dos: fondo
  #ffffff, texto y borde #0b57a4.
- Desactivados («Nuevo libro» y «Nueva edición», hoy): mismo tamaño y forma que activos;
  los dos con fondo #f3f3f3, borde de 1px #c9c9c9 y texto #747474. Su aspecto activo (el
  descrito arriba para cada uno) queda preparado para cuando se conecten: basta con dejar de
  estar desactivados.

### Se mantiene

- Búsqueda, filtros, pestañas, datos que se cargan y lo que se abre al pulsar cada elemento.
- La lupa y la «x» de borrar del campo de búsqueda.
- `Default_Cover` para lo que no tiene portada.
- Foco visible al navegar con teclado y etiquetas de los campos.

## Constraints

- Medidas y colores del cliente tal cual: sin redondear ni sustituir por valores de SLDS.
- No se sobrescriben las clases internas de los componentes base de Lightning.
- No se toca Apex, objetos ni campos.
- Controles en HTML nativo accesible, impuesto por el propietario:
  - Campo de búsqueda: campo de búsqueda nativo con su etiqueta; lupa decorativa con un
    `lightning-icon` y la «x» como botón nativo con nombre accesible.
  - Etiqueta e Idioma: desplegables nativos (`select`) con su etiqueta. La lista abierta es
    la del navegador o del móvil, no la de SLDS.
  - «Borrar búsqueda», «Nuevo libro», «Nueva edición» y «Nueva copia»: botones nativos.
  - Pestañas de «Últimos añadidos»: pestañas nativas accesibles (lista de pestañas, pestaña
    y panel), con el manejo de teclado que fija esta spec.
  - Tarjetas de los tres componentes: contenedor nativo con su título como encabezado.
  - Se quedan los componentes base del spinner (`lightning-spinner`), los iconos
    (`lightning-icon`) y las alertas de error con su estilo SLDS.
  - Motivo, comprobado por el propietario en la documentación oficial de Salesforce: los
    styling hooks de componente (`--slds-c-*`) no están soportados en SLDS 2, y sobrescribir
    por CSS el interior de un componente base no está soportado. No se usa ninguna de las
    dos cosas.

## Impact on existing behaviour

- Ningún objeto: la feature no crea, cambia ni borra objetos, así que no aplica ningún
  `docs/behaviour/<Object>.md`.
- Comportamiento de interfaz fijado en las specs 016 (buscador) y 018 (últimos añadidos):
  se respeta entero, salvo lo que esta spec cambia de aspecto. Lo único de ellas que cambia
  es el número de libros por fila (ver «Libros por fila»); los textos, estados, avisos,
  carga y navegación siguen igual.
- Análisis parcial: los metadatos no muestran todo lo que depende de estos componentes.

## Acceptance (feature-level)

- Las medidas, colores y textos de esta spec están aplicados en los tres componentes y en la
  plantilla.
- Los colores están definidos solo en el módulo compartido.
- El comportamiento es el mismo de antes y todos los tests están en verde, Jest incluido. Un
  test que cambie porque cambia el HTML sigue comprobando el mismo comportamiento.
- Todo está desplegado en la org.

## Open questions

Ninguna.
