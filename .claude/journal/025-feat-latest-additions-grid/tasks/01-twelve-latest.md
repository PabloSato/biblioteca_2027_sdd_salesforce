# Task 01 — Doce últimos añadidos en filas completas

Branch: feat/latest-additions-grid
Depends on: none
Next: 02

## Objective

«Últimos añadidos» muestra 12 elementos por pestaña, en 6, 4, 3 o 2 columnas según el ancho de
la tarjeta.

## Context

- Portadas por fila según el ancho interior de la tarjeta (sin borde ni relleno), no el de la
  pantalla:

  | Ancho interior            | Portadas por fila |
  | ------------------------- | ----------------- |
  | 760px o más               | 6                 |
  | De 500px a menos de 760px | 4                 |
  | De 370px a menos de 500px | 3                 |
  | Menos de 370px            | 2                 |

- Al cambiar el ancho de la tarjeta, las columnas se recalculan sin recargar la página.
- Las columnas son iguales y llenan el ancho interior; las portadas crecen o encogen con
  ellas y nunca se salen de la tarjeta, tampoco con un título de una sola palabra muy larga.
- Una fila incompleta mantiene el ancho de columna de las demás y se alinea a la izquierda.
- La separación actual (24px entre filas, 20px entre columnas) no cambia.
- Con menos de 12 registros salen los que haya; el orden y el texto de lista vacía no cambian.
  Ya tienen tests.
- La issue #45 traía otra fórmula, con mínimo de 132px. El dueño la sustituyó por esta tabla:
  no se usa.
- Jest no mide anchos: la rejilla no tiene test y se da por buena si el deploy pasa.

## Files to read

- `force-app/main/default/classes/LatestAdditionsController.cls` — lo cambia.
- `force-app/main/default/classes/LatestAdditionsControllerTest.cls` — lo cambia `test-writer`.
- `force-app/main/default/lwc/latestAdditions/latestAdditions.css` — lo cambia.
- `force-app/main/default/lwc/latestAdditions/latestAdditions.html` — estructura de la rejilla.
- `force-app/main/default/lwc/latestAdditions/__tests__/latestAdditions.test.js` — lo cambia.

## Work order

- `LatestAdditionsController`: `getLatestBooks()`, `getLatestEditions()` y `getLatestCopies()`
  devuelven hasta 12 tarjetas. Las firmas no cambian. Sus comentarios dejan de decir 10.
- `latestAdditions`: rejilla según la tabla de Context.
- Tests de Apex (C1) asignados a `test-writer`; Jest (C2), al ejecutor.
- Detalle técnico: `@container` con `container-type: inline-size` compila en LWC. Comprobado
  con los `@lwc/style-compiler` locales (8.28.2 y 9.6.1); en la org, `UNVERIFIED` hasta el
  deploy. Si la org lo rechaza, parar y avisar.

### Existing tests to adjust

Los tres comprueban hoy 10 de 12 registros. `test-writer` los adapta a C1, sin añadir otros, y
les cambia el nombre, que dice «Ten»:

- `LatestAdditionsControllerTest.latestBooksReturnsTenNewestFirst`
- `LatestAdditionsControllerTest.latestEditionsReturnsTenNewestFirst`
- `LatestAdditionsControllerTest.latestCopiesReturnsTenNewestFirstEachCopyItsOwnCard`

Los demás tests de la clase no se tocan.

### Expected red

Los tres tests de C1 fallan en su aserción: hoy se devuelven 10 tarjetas. C2 pasa ya, porque
el LWC pinta todo lo que recibe; protege de que se recorte la lista en el navegador.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — Con 14 registros, los dos más nuevos con la misma fecha de creación, cada método
      (`getLatestBooks`, `getLatestEditions`, `getLatestCopies`) devuelve 12 tarjetas: de la más
      nueva a la más antigua y, a igual fecha, primero el Id mayor. Los dos registros más
      antiguos no salen.
- [ ] C2 (Jest) — Cuando cada método devuelve 12 tarjetas, cada pestaña muestra las 12, en el
      orden recibido.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- El orden, las pestañas, los textos, la navegación y `Default_Cover`.
- `bookSearch`, `addRecords`, la plantilla de la home y el ancho de sus columnas.
- Paginación o «Ver más».
