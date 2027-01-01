# Journal 028 — feat/refine-duplicate-titles — Decisions

Branch: feat/refine-duplicate-titles

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2027-01-01 — Tarea 01: regla de título duplicado

- La clave de la combinación y los textos de los mensajes viven en `BookAuthorHandler`
  (`combinationKey`, `titleKey`, `displayTitle`, `duplicateTitleMessage`,
  `duplicateTitlesMessage`) y `BookHandler` los usa, para que no puedan divergir. No se crea
  una clase nueva.
- La clave se serializa con `JSON.serialize`, para que un `|` dentro de un título no confunda
  dos combinaciones.
- No hay campo de subtítulo normalizado: las consultas siguen filtrando por
  `Normalized_Name__c` y el subtítulo y la casilla se comparan en Apex.
- Con varios choques, el primero en orden alfabético se elige por el texto que se muestra
  («Título» o «Título: Subtítulo»).

### 2027-01-01 — Tarea 02: revisión

Hallazgos que no se arreglan en código:

- La documentación de `Book__c`, `Book_Author__c` y `Author__c` se actualiza en la tarea 04.
- En cargas de más de 200 libros, ocupar una combinación que otro libro libera en un bloque
  posterior, o intercambiarla entre bloques, puede rechazarse. Aceptado; se documenta en la
  tarea 04.
- `Is_Comic__c = null` por Apex o API: la plataforma lo rechaza («Cómic: value not of required
  type») y no se guarda nada. Comprobado con un test que después se retiró (AC4), porque es
  comportamiento de la plataforma.
- Variantes de los mensajes con varios autores, «Nuevo libro» con cómic o subtítulo, «existe sin
  subtítulo y se añade con él» y libro y cómic con el mismo subtítulo relleno: sin test propio.
  Son casos simétricos, ejes que se deciden por separado o lógica compartida ya probada.
- Sin test: editar otro campo no comprueba la regla, subtítulo solo con espacios y añadir o
  quitar el subtítulo al editar. No se añaden en la revisión; la tarea 03 (mutación) sirve para
  detectar los huecos que importen.
- Si el libro que iba a liberar una combinación se rechaza en la misma carga, que otro no la
  ocupe depende del reintento de Salesforce en las cargas parciales. Sin test.
- Si chocan a la vez un libro guardado y otro de la carga, se nombra el guardado sin comparar
  alfabéticamente. La rama no cambia ese comportamiento.
- La skill `tickets` aparece en el diff sin estar en la spec: es una herramienta de trabajo.
- Que la suite completa esté en verde se comprueba en el pre-push.

### 2027-01-01 — Tarea 03: mutación

- 26 mutantes en `BookAuthorHandler` y `BookHandler`: 25 detectados, 1 superviviente (id 17),
  0 fallos en el código.
- Superviviente 17 (`BookAuthorHandler.cls:550`): al vincular un autor a dos libros iguales en la
  misma carga, ningún test comprobaba que el mensaje muestre el subtítulo del primero. Se añade
  `BookAuthorTriggerTest.sameLoadDuplicateNamesFirstBookTitleAndSubtitle`, que lo detecta.
- No queda ningún superviviente sin test.

### 2027-01-01 — Tarea 04: documentación

- Se mantiene en `Book__c.md` la frase «si son varios, el primero en orden alfabético», aprobada
  por el propietario. Al cambiar un libro solo se ordenan así los que no van en la carga; si todos
  van en ella, se nombra el primero de la carga.
- Cierre de la rama: `Key decisions` estaba vacío, así que no se mueve ninguna lección.
