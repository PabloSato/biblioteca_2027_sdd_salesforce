# Spec — 028 feat/refine-duplicate-titles

Status: In progress

Origen: issues #51 y #54.

## Goal (the destination)

Que la regla que impide a un autor tener dos libros con el mismo título no bloquee casos
legítimos: un libro y un cómic con el mismo título (#51), y los tomos de una
misma obra que solo se distinguen por el subtítulo (#54).

## In scope

- #51: un autor puede tener un libro y un cómic con el mismo título.
- #54: el subtítulo distingue dos libros, o dos cómics, con el mismo título.

## Out of scope

- #44, la galería de libros y ediciones.
- Comprobar la regla al restaurar un libro desde la papelera: sigue sin comprobarse.
- Revisar los libros ya guardados: el criterio nuevo es más permisivo que el actual.
- Relacionar la casilla «Cómic» con las etiquetas: siguen siendo independientes.

## Requirements — observable behaviour

### Libro y cómic con el mismo título (#51)

- Es cómic el que tiene marcada la casilla «Cómic» (`Is_Comic__c`), y libro el que no la tiene
  marcada. Las etiquetas («Cómic», «Cómic Americano», «Cómic Europeo», «Novela Gráfica»…) no
  cuentan para esta regla.
- Un autor puede tener un libro y un cómic con el mismo título.
- Un autor no puede tener dos libros con el mismo título y subtítulo, ni dos cómics con el mismo
  título y subtítulo.

### Mismo título y distinto subtítulo (#54)

Con el mismo autor, el mismo título y siendo los dos libros o los dos cómics:

- Con subtítulos distintos («Primera Parte» y «Segunda Parte»), se permite.
- Con el mismo subtítulo, se bloquea.
- Los dos sin subtítulo, se bloquea.
- Uno sin subtítulo y el otro con él, se permite, sea cual sea el que ya existía.

Los subtítulos se comparan con el mismo criterio que los títulos: no cuentan las mayúsculas, las
tildes, las diéresis ni los espacios de más. «Primera Parte» y «primera parte» son el mismo;
«La Búsqueda» y «La Busqueda», también. «Primera Parte» y «Parte Primera», o «Primera Parte» y
«1ª Parte», son distintos. Un subtítulo solo con espacios es como no tener subtítulo. El
subtítulo se sigue guardando y mostrando como hasta ahora.

### Cuándo se comprueba

- Al editar un libro que ya tiene autores, se comprueba si cambia el título, el subtítulo o la
  casilla «Cómic». Un cambio solo de mayúsculas, tildes, diéresis o espacios en el título o el
  subtítulo no cuenta como cambio. Editar cualquier otro campo no la comprueba.
- Si choca, el libro no se guarda y el error sale en el campo Título, aunque lo que haya
  cambiado sea el subtítulo o la casilla.
- Al vincular un autor a un libro o cambiar el autor de un vínculo, se comprueba como hoy, con
  el nuevo criterio y el error en el registro.

### Mensajes de error

- Con un autor, según lo que se guarda:
  - Libro sin subtítulo: «{Autor} ya tiene otro libro con este título: «{Título}».» (como hoy).
  - Libro con subtítulo: «{Autor} ya tiene otro libro con este título y subtítulo:
    «{Título}: {Subtítulo}».»
  - Cómic sin subtítulo: «{Autor} ya tiene otro cómic con este título: «{Título}».»
  - Cómic con subtítulo: «{Autor} ya tiene otro cómic con este título y subtítulo:
    «{Título}: {Subtítulo}».»
- Al editar un libro que choca con varios autores sale un solo mensaje, con los autores en el
  mismo orden que hoy y separados por «; »: «Ya hay otros libros con este título: Ana Pérez
  («La Isla»); Luis Gil («La Isla»).». Con cómics, «otros cómics». Con subtítulo, «con este
  título y subtítulo», y cada paréntesis lleva «{Título}: {Subtítulo}».
- El título y el subtítulo que se muestran son los del libro que ya existe, como están guardados;
  si son varios, el primero en orden alfabético, como hoy.
- Son los mismos textos al editar un libro, al vincular un autor y en «Nuevo libro».

### Varios libros en la misma carga

Se aplica a la combinación de título, subtítulo y casilla «Cómic», para un mismo autor:

- Si un libro cambia y pasa a coincidir con otro de la carga que conserva su combinación, se
  rechaza el que cambia y se guarda el otro, sea cual sea el orden de los dos.
- Si cambian los dos y acaban iguales, se guarda el primero y se rechaza el segundo.
- Si se vincula un autor a dos libros iguales, se guarda el primer vínculo y se rechaza el segundo.
- Si un libro deja libre su combinación y otro la ocupa en la misma carga, se guardan los dos.
  También si se intercambian: el cómic «La Isla» pasa a libro y el libro «La Isla», a cómic.

## Constraints

- VV.AA. sigue sin contar para la regla.

## Impact on existing behaviour

- Book__c — «Un autor no puede tener dos libros con el mismo título» → cambia qué se considera
  repetido. Hoy solo se comprueba al cambiar el título normalizado.
- Book_Author__c — «Un autor no puede tener dos libros con el mismo título» → cambia igual, al
  vincular un autor o cambiarlo.
- Book__c — «Alta de libros» → se deshace entera si un autor choca por esta regla; hereda el
  nuevo criterio.
- Book__c — «Título y subtítulo en formato título; título normalizado» → el subtítulo se guarda
  en formato título y no tiene normalizado.
- Book__c — «Limitación conocida: restaurar un libro desde la papelera» → la regla no se
  comprueba al restaurar.

## Acceptance (feature-level)

- Un autor puede tener un libro y un cómic con el mismo título y subtítulo.
- Un autor puede tener «Inventario Uno: Primera Parte» e «Inventario Uno: Segunda Parte».
- Dos libros, o dos cómics, del mismo autor con el mismo título y subtítulo se bloquean al editar
  un libro, al vincular un autor y en «Nuevo libro», con los mensajes de esta spec.
- Los tests cubren cada regla de esta spec, cargas incluidas, y están en verde.
- La documentación de comportamiento de `Book__c` y `Book_Author__c` describe la regla nueva.

## Open questions

Ninguna.
