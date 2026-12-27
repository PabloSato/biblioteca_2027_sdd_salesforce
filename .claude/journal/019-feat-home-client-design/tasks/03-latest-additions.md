# Task 03 — Aspecto de «Últimos añadidos», con pestañas nativas

Branch: feat/home-client-design
Depends on: 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`latestAdditions` tiene el aspecto del cliente, con tarjeta, pestañas y cuadrícula nativas,
y se comporta igual que antes, pestañas con teclado incluidas.

## Context (spec slice)

Copiado del spec (`019-spec.md`). El ejecutor no necesita abrir el spec.

### Comunes (ya aplicados en `addRecords` por la tarea 02)

- Colores solo vía las variables de `libraryTheme` (tarea 02); ningún color suelto. Las que
  usa este componente: `--library-color-text` (#16233a), `--library-color-text-muted`
  (#44506a), `--library-color-brand` (#0b57a4), `--library-color-surface` (#ffffff),
  `--library-color-border` (#cfd6e2), `--library-color-focus` (#0b57a4).
- Letra: `system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif`; 15px; interlineado 1.4;
  texto #16233a, salvo donde se diga otra cosa.
- Tarjeta: fondo #ffffff, borde 1px #cfd6e2, esquinas 8px, 24px de margen interior; todo el
  contenido empieza en el mismo margen izquierdo.
- Foco: contorno de 2px sólido, color «Foco», separado 2px; solo al navegar con teclado. Lo
  tienen las pestañas y cada elemento de la cuadrícula (rodea portada y título juntos).
- Ratón: cursor de mano sobre lo que se puede pulsar; ningún color cambia al pasar el ratón.

### latestAdditions

- 20px de separación vertical entre título, pestañas y portadas.
- Título «Últimos añadidos»: 20px, negrita, interlineado 1.2.
- Pestañas: 44px de alto mínimo, 18px de margen interior lateral, 4px entre ellas, una línea
  de 1px #cfd6e2 debajo de todas a todo el ancho. Activa: texto #0b57a4, peso 600, línea
  inferior de 3px #0b57a4. Inactivas: texto #44506a, peso normal, sin línea propia.
- Funcionan igual que hoy (propietario):
  - Al cargar la página, la activa es siempre «Libros». No se recuerda la última elegida.
  - Pulsar una pestaña la activa y muestra su panel; solo se ve el panel de la activa.
  - Con el tabulador solo se entra en la pestaña activa; el siguiente tabulador va al
    contenido de su panel (primer libro, o el texto o aviso si no hay libros).
  - Flecha derecha o abajo: activa en el acto la pestaña siguiente; desde «Copias» vuelve a
    «Libros». Flecha izquierda o arriba: la anterior; desde «Libros» va a «Copias». No hay
    otras teclas (ni Inicio ni Fin).
  - Si no caben a lo ancho (p. ej. en un móvil de 360px), siguen en una sola fila que se
    desplaza de lado con el dedo; la línea de 1px #cfd6e2 sigue a todo el ancho y la
    pestaña que no cabe queda cortada en el borde. Ninguna medida cambia. Al llegar con el
    teclado a una pestaña que no se ve, la fila se desplaza hasta que se vea.
  - Para lectores de pantalla: el grupo de pestañas se llama «Últimos añadidos»; cada
    pestaña se anuncia con su nombre y si está seleccionada; cada panel va ligado a su
    pestaña.
- Portadas en cuadrícula `repeat(auto-fill, minmax(132px, 1fr))`, 24px de separación
  vertical y 20px horizontal. Sin ancho máximo por libro. El número por fila depende del
  ancho (1 por fila en pantallas de menos de unos 390px); sustituye la regla de la spec 018
  de 2/4/6 por fila (propietario).
- Cada elemento: portada a todo el ancho de su celda, proporción 2:3, esquinas de 4px;
  título 8px debajo, alineado a la izquierda, peso 600, #16233a, interlineado 1.3; sin
  aspecto de enlace (ni azul ni subrayado). Portada y título siguen abriendo lo mismo que
  hoy. En «Copias», el texto de cada copia tiene ese mismo estilo.
- Pestaña sin registros («Todavía no hay libros.», etc.) o con error de carga: el texto o el
  aviso ocupa el sitio de las portadas, a 20px de las pestañas. Texto con la letra general
  (15px, #16233a, peso normal); el aviso, con el aspecto de error estándar de Salesforce de
  hoy.
- Todo lo demás del comportamiento sigue igual (spec 018): datos que se cargan, textos,
  avisos y lo que se abre al pulsar cada elemento.

### Restricciones

- Tarjeta y pestañas en HTML nativo accesible (propietario): los styling hooks de
  componente (`--slds-c-*`) no están soportados en SLDS 2 y sobrescribir el interior de un
  componente base tampoco. No se usa ninguna de las dos cosas.
- Medidas y colores del cliente tal cual.
- Lo visual se da por bueno si el deploy pasa. El comportamiento lo cubren los tests Jest.

## Files to read

- `force-app/main/default/lwc/latestAdditions/latestAdditions.html` — lo cambia.
- `force-app/main/default/lwc/latestAdditions/latestAdditions.js` — lo cambia (pestaña activa y teclado); la carga de datos y la navegación no cambian.
- `force-app/main/default/lwc/latestAdditions/latestAdditions.css` — lo cambia.
- `force-app/main/default/lwc/latestAdditions/__tests__/latestAdditions.test.js` — lo adapta y amplía.
- `force-app/main/default/lwc/libraryTheme/` — creado en la tarea 02; lo importa.
- `force-app/main/default/lwc/addRecords/` — tarea 02: modelo de cómo se importa `libraryTheme`, de la tarjeta y del foco.

## Work order

- Aplicar el Context con tarjeta, pestañas y cuadrícula nativas; importar `libraryTheme`.
- Las tres llamadas a Apex siguen haciéndose al montar, una por pestaña, como hoy.
- Jest, agente principal: adaptar J1–J6 al HTML nativo, comprobando lo mismo, y añadir
  J7–J11. Los resultados esperados salen de este documento, no del código. Escribir los
  tests antes de cambiar el componente y comprobar el rojo de la tabla. Ejecutar solo este
  componente (anunciarlo y esperar aprobación):
  `npx sfdx-lwc-jest -- force-app/main/default/lwc/latestAdditions`.

## Definition of done

**Automatic checks (agent verifies, in order):**

LWC (`latestAdditions.test.js`, Jest):

- [ ] J1 — Al montarlo: título «Últimos añadidos», tres pestañas en orden «Libros»,
      «Ediciones», «Copias», y cada método de Apex llamado una vez.
- [ ] J2 — Por pestaña: un elemento por registro, en orden, con su portada (`src` y `alt`
      = nombre), su texto y su enlace `/lightning/r/<Objeto>/<Id>/view`.
- [ ] J3 — Por pestaña: pulsar un elemento evita la navegación del enlace y navega una vez a
      la página de registro de ese registro.
- [ ] J4 — Por pestaña: lista vacía → su texto («Todavía no hay libros.» /
      «Todavía no hay ediciones.» / «Todavía no hay copias.») y ningún elemento.
- [ ] J5 — Por pestaña: llamada fallida → solo el aviso de error con estilo de error SLDS y
      «No se han podido cargar los últimos añadidos. Inténtalo de nuevo.»; las otras
      pestañas siguen con sus elementos.
- [ ] J6 — Antes de que respondan las llamadas, ninguna pestaña muestra elementos, texto ni
      aviso.
- [ ] J7 — Al montarlo, «Libros» está seleccionada y solo se ve su panel; solo ella está en
      el orden del tabulador.
- [ ] J8 — Pulsar «Ediciones» la selecciona, muestra solo su panel y pasa a ser la única en
      el orden del tabulador.
- [ ] J9 — Flecha derecha y flecha abajo seleccionan la pestaña siguiente y le pasan el
      foco; desde «Copias» van a «Libros».
- [ ] J10 — Flecha izquierda y flecha arriba seleccionan la anterior y le pasan el foco;
      desde «Libros» van a «Copias».
- [ ] J11 — Accesibilidad: el grupo de pestañas se llama «Últimos añadidos»; cada pestaña
      dice si está seleccionada; cada panel va ligado a su pestaña.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/latestAdditions` en verde, leída la
      salida entera.

No tested — browser: que el tabulador pase de la pestaña al panel, el desplazamiento de la
fila de pestañas y que el foco solo se vea con teclado (jsdom no hace foco secuencial,
desplazamiento ni `:focus-visible`).

Rojo esperado (tests escritos antes de cambiar el componente):

| Test   | Rojo esperado     | Por qué                                                                                  |
| ------ | ----------------- | ---------------------------------------------------------------------------------------- |
| J1–J6  | rojo por aserción | buscan el HTML nativo (tarjeta, pestañas, paneles), que aún no existe                    |
| J7–J11 | rojo por aserción | hoy no hay pestañas nativas, ni selección, teclado ni atributos de accesibilidad propios |

Revisión del diff:

- [ ] El CSS de `latestAdditions` no tiene colores sueltos; no hay `--slds-c-*` ni selectores
      de clases internas de componentes base.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `LatestAdditionsController` y cualquier Apex; los datos que se cargan.
- `bookSearch` (tarea 04), `addRecords` y `libraryTheme` (tarea 02), la plantilla (tarea 01).
- Teclas nuevas (Inicio, Fin), recordar la pestaña elegida, refrescar sola la galería.
