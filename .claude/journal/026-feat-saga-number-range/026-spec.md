# Spec — 026 feat/saga-number-range

Status: In progress

Origen: issue #48.

## Goal (the destination)

Un libro que reúne varios números de una saga (por ejemplo, un único tomo con una trilogía)
puede indicar un rango, «1-3», como su número en la saga, y el número se sigue comportando
como un número.

## In scope

- Dos campos nuevos en `Book__c`: el último número del rango y el texto que muestra el rango.
- Pantalla «Nuevo libro»: una sola casilla que admite un número o un rango.
- Reglas al guardar un libro para que el rango sea coherente, y cambio de la regla de número
  único dentro de la saga.
- Ficha del libro, lista de libros de la saga y lista general de libros.

## Out of scope

- Cambiar el tipo, el nombre o la etiqueta de `Saga_Number__c`, o los números ya guardados.
- Avisar de los solapes entre libros de una saga (el 1-3 y el 2, por ejemplo).
- Relacionar el tomo con los libros sueltos que reúne.
- La edición con varios libros, que sigue igual.
- El nº en la colección de las ediciones.

## Requirements — observable behaviour

### Datos

- Un tomo que reúne varios números de una saga se puede registrar como un solo libro, con un
  rango como número en la saga. Tiene un único título y un único estado de lectura.
- Campo nuevo `Saga_Number_End__c`, etiqueta «Nº en la saga (hasta)», numérico y opcional, con
  las mismas cifras que `Saga_Number__c` (4 enteras y 2 decimales).
- Un libro con un solo número guarda ese número en `Saga_Number__c` y deja vacío
  `Saga_Number_End__c`. Un libro con rango guarda el primero en `Saga_Number__c` y el último en
  `Saga_Number_End__c`.
- Campo de fórmula nuevo `Saga_Number_Range__c`, etiqueta «Números en la saga», de texto y solo
  lectura. Muestra `1-3` si el libro tiene rango, `2` si tiene un solo número y nada si no tiene
  número. Los decimales van con coma, sin espacios y sin ceros de más: `2,5`, `1-2,5`, `0,5`.
- El orden dentro de la saga sigue siendo numérico, por `Saga_Number__c`.
- Los dos campos nuevos tienen los mismos permisos que `Saga_Number__c` en `LibraryManager` y
  `LibraryReader`, salvo que `Saga_Number_Range__c` es de solo lectura.

### Dónde se ve

- Lista de libros en la ficha de la saga: la columna «Números en la saga» sustituye a «Nº en la
  saga». El orden sigue siendo el numérico de hoy, por `Saga_Number__c`.
- Lista general de libros (vista `All`): la columna «Números en la saga» sustituye a «Nº en la
  saga». Al ordenar por esa columna el orden es de texto (el 10 antes que el 2): aceptado por el
  propietario.
- Ficha del libro: se ven y se editan las dos casillas, «Nº en la saga» y, a continuación, «Nº en
  la saga (hasta)». «Números en la saga» no sale en la ficha.

### Casilla «Nº en la saga» en «Nuevo libro»

- Es una sola casilla, de texto (pierde las flechas de subir y bajar). Conserva su etiqueta, y
  sigue desactivada cuando el libro no tiene saga y obligatoria cuando la tiene.
- Admite un número (`2`) o dos números separados por un guion (`1-3`). Al guardar, el rango se
  reparte entre los dos campos.
- Cada número admite hasta 4 cifras enteras y hasta 2 decimales, con coma o con punto: `2,5`,
  `2.5` y `1-2,5` valen; `2,555` es un error (hoy se redondea). El 0 vale: `0`, `0-3`.
- Se ignoran los espacios al principio, al final y alrededor del guion: `1 - 3` vale como `1-3`.
- Solo vale el guion normal del teclado: `1–3`, con guion largo, es un error.
- Al pulsar «Guardar», si la casilla está mal no se guarda nada y el mensaje sale en la casilla y
  en la barra de avisos, igual que hoy el del número negativo:

  | Caso                                                | Mensaje                                                     |
  | --------------------------------------------------- | ----------------------------------------------------------- |
  | Formato incorrecto (`1-`, `-1`, `1-2-3`, `1 a 3`)   | «Escribe un número (2) o un rango (1-3).»                   |
  | El último no es mayor que el primero (`3-1`, `3-3`) | «El último número del rango debe ser mayor que el primero.» |

- El mensaje de número negativo deja de salir en esta pantalla: `-1` es un error de formato.
- Con la casilla vacía y saga elegida, sigue saliendo lo mismo que hoy: «Falta el nº en la saga.»
  en la casilla y «nº en la saga» en la lista de lo que falta de la barra.

### Reglas al guardar un libro

Se aplican siempre, desde la interfaz o por API/cargas de datos:

| Caso                                                         | Campo con el error                   | Mensaje                                                                        |
| ------------------------------------------------------------ | ------------------------------------ | ------------------------------------------------------------------------------ |
| Hay saga y falta el primer número, aunque esté el «hasta»    | `Saga_Number__c`                     | «Si el libro pertenece a una saga, indica su número en la saga.»               |
| No hay saga y hay alguno de los dos números                  | Cada uno de los dos que esté relleno | «El número en la saga solo se puede indicar si el libro pertenece a una saga.» |
| Hay saga y el primer número es negativo                      | `Saga_Number__c`                     | «El número en la saga no puede ser negativo.»                                  |
| Hay saga y los dos números, y el último no es mayor          | `Saga_Number_End__c`                 | «El último número del rango debe ser mayor que el primero.»                    |
| Otro libro de la saga tiene el mismo número o el mismo rango | `Saga_Number__c`                     | «Ya existe un libro con ese número en esta saga.»                              |

- En una misma saga no puede haber dos libros con exactamente el mismo número o el mismo rango:
  ni dos con el 1, ni dos con el 1-3. Todo lo demás se permite, aunque se solape: el 1-3 convive
  con el 1, el 2 y el 3 sueltos, y también con el 1-2 o el 2-4. En sagas distintas se puede
  repetir todo.
- `Saga_Number_End__c` se redondea a 2 decimales al guardar, como `Saga_Number__c`, y las reglas
  se comprueban con los números ya redondeados.
- Si el primer número es negativo, sale solo ese error y no el del rango.
- Si una misma carga trae dos libros de la misma saga con el mismo rango, se guarda el primero y
  se rechaza el siguiente, como hoy con el número.

## Constraints

- El rango se guarda en dos campos numéricos y el formato de la casilla se valida con una
  expresión regular (decisiones del propietario).
- API names y etiquetas decididos por el propietario: `Saga_Number_End__c` «Nº en la saga
  (hasta)» y `Saga_Number_Range__c` «Números en la saga».

## Impact on existing behaviour

- `Book__c` — «Saga, número en la saga y universo: reglas al guardar» → se amplía con
  `Saga_Number_End__c`. Las reglas actuales de `Saga_Number__c` y del universo no cambian.
- `Book__c` — «Número único dentro de la saga» → cambia: se compara el número junto con el último
  del rango, así que el 1-3 y el 1 no chocan. Entre libros con un solo número queda como está,
  y los libros ya guardados siguen protegidos sin tener que volver a guardarlos.
- `Book__c` — «Alta de libros» → el alta guarda también `Saga_Number_End__c`.
- `Book__c` — «Limitación conocida: restaurar un libro desde la papelera» → vale igual para los
  rangos: las reglas no se comprueban al restaurar.
- `Saga__c` — resumen de la regla de número único → cambia igual que la de `Book__c`.
- `Book_Edition__c` — una edición puede tener varios libros, y así ya se puede registrar un tomo
  con una trilogía → sigue igual; el rango es otra forma de hacerlo.

## Acceptance (feature-level)

- En «Nuevo libro» se guarda un libro con `1-3`, y en la lista de libros de su saga se ve `1-3`,
  colocado por su primer número.
- En la misma saga se pueden guardar además los libros 1, 2 y 3, pero no otro 1-3 ni otro 1.
- `3-1` y `1 a 3` se rechazan con su mensaje.
- Los libros que ya existían conservan su número y se ven igual que antes.
- Tests de Apex y Jest en verde y todo desplegado en la org.

## Open questions

Ninguna.
