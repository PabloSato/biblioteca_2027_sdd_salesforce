# Spec — 025 feat/latest-additions-grid

Status: In progress

Origen: issue #45. La issue #39 pide lo mismo con menos detalle y queda cubierta por esta.

## Goal (the destination)

En «Últimos añadidos» de la home se ven los 12 elementos más recientes de cada pestaña, en
dos filas de 6 en escritorio, en vez de 10.

## In scope

- Cantidad de elementos de las tres pestañas de «Últimos añadidos»: de 10 a 12.
- Rejilla de portadas: 6, 4, 3 o 2 por fila según el ancho de la tarjeta.
- Tests de Apex y Jest de «Últimos añadidos» actualizados a 12.

## Out of scope

- El orden, las pestañas, el texto bajo la portada y lo que se abre al pulsar.
- La portada por defecto (`Default_Cover`).
- El buscador y «Añadir».
- La plantilla de la home y el ancho de sus columnas.
- Paginación o un botón «Ver más».

## Requirements — observable behaviour

### Cantidad

- Cada pestaña (Libros, Ediciones y Copias) muestra los 12 registros más recientes que el
  usuario puede ver, con el mismo orden que hoy: del más nuevo al más antiguo.
- Con menos de 12, muestra los que haya, sin huecos reservados ni errores. Sin ninguno, sale
  el mismo texto que hoy.

### Rejilla

- Las portadas por fila dependen del ancho interior de la tarjeta (sin borde ni relleno), no
  del ancho de la pantalla:

  | Ancho interior            | Portadas por fila | Filas con 12 |
  | ------------------------- | ----------------- | ------------ |
  | 760px o más               | 6                 | 2            |
  | De 500px a menos de 760px | 4                 | 3            |
  | De 370px a menos de 500px | 3                 | 4            |
  | Menos de 370px            | 2                 | 6            |

- Nunca hay más de 6 por fila, ni otro número que no sea 6, 4, 3 o 2.
- Si cambia el ancho de la tarjeta (al redimensionar la ventana o girar el móvil), las
  columnas se recalculan solas, sin recargar.
- Las columnas son iguales y llenan todo el ancho interior: las portadas crecen o encogen con
  ellas. Con 3 columnas o más, ninguna portada baja de 110px de ancho.
- Con menos de 12 elementos, una fila incompleta mantiene el ancho de columna de las demás y
  se alinea a la izquierda.
- Separación: 24px entre filas y 20px entre columnas.
- En móvil, las portadas no se salen de la tarjeta.

## Constraints

- La tabla de «Rejilla» sustituye a la fórmula y al mínimo de 132px de la issue #45: decisión
  del dueño, para que con 12 elementos no queden filas incompletas.
- No hay metadata nueva: se cambian `latestAdditions` y `LatestAdditionsController`.
- Jest no mide anchos: la rejilla se da por buena si el deploy pasa.

## Impact on existing behaviour

- `Book__c`, `Edition__c`, `Copy__c` — solo se leen. Ningún comportamiento documentado de
  guardado o borrado se dispara ni cambia.
- Spec 018 — fijaba 10 elementos por pestaña → pasa a 12. El resto sigue vigente.

## Acceptance (feature-level)

- Con 12 o más registros, cada pestaña muestra 12.
- Con menos de 12, cada pestaña muestra los que haya.
- La rejilla cumple lo descrito en «Rejilla».
- Tests de Apex y Jest en verde con 12.
- Desplegado en la org.

## Open questions

Ninguna.
