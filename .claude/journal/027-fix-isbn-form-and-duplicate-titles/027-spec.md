# Spec — 027 fix/isbn-form-and-duplicate-titles

Status: In progress

Origen: issues #47, #33, #34 y #35.

## Goal (the destination)

Que buscar otro ISBN no deje en el formulario datos del libro anterior, que un autor nunca
acabe con dos libros con el mismo título sea cual sea el orden de una carga, que el mensaje de
títulos duplicados ordene bien a los autores con tilde, y que los tests de `TextNormalizer`
detecten los fallos que hoy se les escapan.

## In scope

- #47: vaciar el formulario al volver a buscar por ISBN.
- #33: título duplicado de un autor al actualizar varios libros en la misma carga.
- #34: orden de los autores en el mensaje de títulos duplicados.
- #35: casos que faltan en los tests de `TextNormalizer`.

## Out of scope

- #44, la galería de libros y ediciones.
- Cambiar el comportamiento de `TextNormalizer`.
- La comprobación de duplicados al vincular autores (`Book_Author__c`).

## Requirements — observable behaviour

### Vaciar el formulario al buscar por ISBN (#47)

- Al buscar con algo escrito en el campo del ISBN, el formulario se vacía en ese momento, antes
  de que llegue la respuesta y sea cual sea esta:
  - Si encuentra el libro, el formulario se rellena solo con lo que trae la búsqueda.
  - Si no conoce el ISBN, o si la búsqueda falla, el formulario se queda vacío, con el mismo
    mensaje que hoy en cada caso.
- En «Nuevo libro», vaciar deja todo como al abrir la pantalla, también lo elegido a mano:
  - Libro: título, subtítulo, sinopsis, etiquetas, saga, nº en la saga y universo, vacíos; estado
    de lectura en «Pendiente»; la marca de cómic, desmarcada.
  - Autores: una sola fila vacía, con el rol «Autor».
  - Edición: nombre, portada, ISBN, páginas, tipo, colección y nº en la colección, vacíos; idioma
    en «Castellano»; «Añadir una edición con su copia», marcada.
  - Ubicación: casa, habitación, estantería y balda, sin elegir.
  - Avisos: desaparecen los errores de los campos y el mensaje de la barra.
- En «Nueva edición», vaciar también deja todo como al abrir la pantalla:
  - Edición y ubicación: igual que en «Nuevo libro».
  - Libros: se quitan los elegidos, el texto del buscador de libros y sus resultados.
  - Avisos: desaparecen los errores y el mensaje de la barra.
  - Si la búsqueda encuentra la edición, después se propone su título en el buscador de libros,
    como hoy.
- Lo creado con «Nuevo» o «Nueva» durante el alta (autores, sagas, universos, colecciones,
  ubicaciones) no se borra y sigue disponible en sus listas.
- El ISBN buscado se conserva en el campo del buscador en los tres casos.
- Una búsqueda con el campo del ISBN vacío o solo con espacios no es una búsqueda real: no
  vacía nada y sigue mostrando «Escribe un ISBN para buscar.».

### Título duplicado en una misma carga (#33)

- Si en una misma actualización un libro se renombra al título de otro libro del mismo autor
  que también va en la carga y conserva su título, se rechaza el renombrado con el mensaje de
  título duplicado que ya existe, sea cual sea el orden de los dos en la carga. El que conserva
  su título se guarda.
- Ejemplo: Ana Pérez tiene «La Isla» y «El Faro». En una carga van, en este orden, «El Faro»
  renombrado a «La Isla» y «La Isla» con otro campo cambiado. Se rechaza el primero y se guarda
  el segundo.
- Si los dos se renombran al mismo título, sigue como hoy: se guarda el primero y se rechaza el
  siguiente.

### Orden de los autores en el mensaje (#34)

- Cuando un título choca con libros de varios autores, el mensaje los nombra por orden de su
  nombre normalizado (`Author__c.Normalized_Name__c`), como el resto de listas de la app: no
  cuentan las tildes, las diéresis ni las mayúsculas, y el artículo inicial va al final.
- Ejemplo: con Álvaro Ruiz y Luis Gil, Álvaro Ruiz sale primero.
- El texto del mensaje no cambia.

### Tests de `TextNormalizer` (#35)

- Se añaden estos casos:

| Mutante | Excepciones del test                           | Entrada              | Resultado            |
| ------- | ---------------------------------------------- | -------------------- | -------------------- |
| 1       | –                                              | `fin. el regreso`    | `Fin. El Regreso`    |
| 3       | –                                              | `dune ¿el mesías?`   | `Dune ¿El Mesías?`   |
| 3       | –                                              | `dune ¡el mesías!`   | `Dune ¡El Mesías!`   |
| 6       | –                                              | `3.er asalto`        | `3.er Asalto`        |
| 11      | `EE. UU.`                                      | `viaje a ee. uu.`    | `Viaje a EE. UU.`    |
| 12      | `NY vs LA`                                     | `ny vs la`           | `NY vs LA`           |
| 12      | `NY vs LA`                                     | `ny con la`          | `Ny con la`          |
| 13      | `EE. UU.`, `EE. UU. de América` (en ese orden) | `ee. uu. de américa` | `EE. UU. de América` |
| 14      | `EE. UU.`                                      | `(ee. uu.)`          | `(EE. UU.)`          |

- Los tests pasan a la primera. Si alguno falla, hay un fallo en el código: se para y se avisa
  al dueño, sin ajustar el resultado esperado.

## Constraints

- `TextNormalizer` no se toca.
- Los tests de Apex los escribe solo `test-writer`.

## Impact on existing behaviour

- `Book__c` — «Un autor no puede tener dos libros con el mismo título» → cambia: el orden de la
  carga deja de importar cuando uno de los libros conserva su título, y el orden alfabético del
  mensaje pasa a ignorar las tildes.
- `Book_Author__c` — la misma regla al vincular autores → no cambia.
- `Book__c` y `Edition__c` — altas desde «Nuevo libro» y «Nueva edición» → no cambia lo que se
  guarda, solo lo que el formulario trae relleno.

## Acceptance (feature-level)

- En «Nuevo libro» y «Nueva edición», buscar un ISBN con el formulario relleno no deja nada de
  lo anterior, tanto si se encuentra como si no se conoce o la búsqueda falla.
- Los ejemplos de #33 y #34 se comportan como se describe.
- Todos los tests de Apex y Jest pasan.
- Al relanzar el mutation testing sobre `TextNormalizer`, mueren los 14 mutantes.

## Open questions

Ninguna.
