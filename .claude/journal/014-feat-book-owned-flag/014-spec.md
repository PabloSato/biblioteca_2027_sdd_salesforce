# Spec — 014 feat/book-owned-flag

Status: In progress

## Goal (the destination)

Cada libro sabe por sí solo si tengo algún ejemplar suyo: un campo «Lo tengo» en `Book__c`
que el sistema mantiene siempre al día, sin que nadie lo rellene a mano, y que se ve en la
ficha del libro y sirve para filtrar en búsquedas y listas.

## In scope

- Un campo Checkbox «Lo tengo» en `Book__c`, false por defecto, de solo lectura para el
  usuario.
- Su recálculo automático en Apex, siguiendo el patrón de triggers y handlers del repo, en
  los libros afectados por cambios en `Copy__c` y `Book_Edition__c`.
- Un script de Apex anónimo, guardado en el repo, que calcula el campo en los libros que ya
  existen, reutilizando la misma clase que los triggers.
- Lectura sin edición del campo en los permission sets `LibraryManager` y `LibraryReader`.
- El campo en la página Lightning de Libro, en el page layout `Book Layout` y como columna
  de la list view «Todos los registros».

## Out of scope

- Restaurar desde la papelera copias, ediciones, Libro-Edición o libros: no se usa, y no
  recalcula el campo.
- Roll-up summary y record-triggered flows: descartados (Libro-Edición hacia Libro es un
  lookup; un flow no se ejecuta después de un borrado).
- Contar ejemplares: el campo solo dice sí o no.
- List views nuevas de Libro: solo se añade la columna a «Todos los registros».

## Requirements — observable behaviour

### Modelo que interviene (estado actual)

- `Book__c` (Libro): la obra. Puede existir sin ediciones ni copias.
- `Edition__c` (Edición): una publicación concreta. Solo existe mientras tenga al menos una
  copia (se borra sola al quedarse sin copias).
- `Copy__c` (Copia): el ejemplar físico. Lookup obligatorio `Edition__c` a Edición, que no
  permite borrar una edición con copias.
- `Book_Edition__c` (Libro-Edición): vínculo N:M entre libro y edición. `Edition__c` es
  master-detail sin reparenting (borrar la edición borra sus vínculos); `Book__c` es un
  lookup obligatorio que no permite borrar un libro con ediciones.
- Antología: una edición vinculada a varios libros.

### Campo «Lo tengo»

- `Book__c.Is_Owned__c`: Checkbox, etiqueta «Lo tengo», false por defecto.
- Vale true si existe al menos una copia (`Copy__c`) de alguna edición vinculada al libro
  por un Libro-Edición; false en caso contrario.
- Solo lo escribe el sistema. En `LibraryManager` y `LibraryReader` es de lectura sin
  edición.
- En la página Lightning de Libro se muestra en la sección «Información», justo después de
  «Estado de lectura» (`Reading_Status__c`) y antes de «Etiquetas», como solo lectura.
- En el page layout `Book Layout` de Libro se añade igual: sección «Información», después de
  «Estado de lectura», como solo lectura, para que layout y página Lightning sigan iguales.
- En la list view «Todos los registros» (`All`) de Libro se añade como columna, después de
  «Estado de lectura». No se crean list views nuevas: para filtrar se usan los filtros
  normales de list views e informes.

### Cuándo se recalcula

Se recalcula en los libros afectados, en la misma transacción, al:

- crear una copia: los libros de su edición;
- cambiar una copia de edición: los libros de la edición antigua y los de la nueva;
- borrar una copia: los libros de su edición;
- crear o borrar un Libro-Edición: su libro;
- cambiar el libro (`Book__c`) de un Libro-Edición: el libro antiguo y el nuevo.

Reglas que valen en todos los casos:

- Cuando la edición de origen se queda sin copias y se borra sola (con sus Libro-Edición en
  cascada), sus libros también se recalculan, aunque Salesforce no lance los triggers de
  Libro-Edición en ese borrado.
- Perder una copia no implica pasar a false: un libro que conserva copias por la misma u
  otra edición sigue en true.
- Una misma operación puede afectar a varios libros (antologías): todos quedan bien.
- Al terminar un alta con `BookService` (edición, sus vínculos y una copia en una sola
  transacción), el campo queda en true en todos los libros vinculados.
- Solo se actualizan los libros cuyo valor cambia.
- Si el recálculo falla, falla la operación entera (crear, mover o borrar la copia; crear,
  cambiar o borrar el Libro-Edición; el alta con `BookService`) con el mensaje de la
  plataforma, sin texto propio, como en la autolimpieza: el campo nunca queda desfasado.
- Funciona con lotes de 200 registros sin superar los límites de Apex.

### Cálculo inicial

- Un script de Apex anónimo, guardado en el repo, que calcula el campo en todos los libros
  existentes. Se lanza una vez con `sf apex run`.
- Reutiliza la misma clase que los triggers, sin duplicar la lógica.
- Se puede relanzar sin efectos secundarios: corrige tanto libros que deberían estar en
  true como libros que deberían estar en false, y no toca los que ya están bien.

## Constraints

- API names en inglés, etiquetas en español.
- Patrón de triggers y handlers del repo.
- Recálculo en Apex: ni roll-up summary ni flow.
- El campo es de solo lectura para el usuario, pero las operaciones de un usuario con
  `LibraryManager` (crear, mover o borrar copias, crear, cambiar o borrar Libro-Edición, el alta con
  `BookService`) deben poder actualizarlo.

## Impact on existing behaviour

- `Copy__c` — «Al borrar o mover la última copia se borra su edición» (`CopyHandler`, after
  update / after delete): borra la edición vaciada y, en cascada, sus Libro-Edición, sin
  triggers de Libro-Edición. → El recálculo tiene que saber qué libros estaban vinculados a
  esa edición antes de que los vínculos desaparezcan, y encajar con este borrado.
- `Edition__c` — «Al borrarla … se borra la colección si queda vacía»: se dispara en el
  mismo borrado; no cambia el campo, pero forma parte de la misma transacción.
- `Edition__c` — «Alta de ediciones (`BookService.createEdition`)» y `Book__c` — «Alta de
  libros (`BookService.createBook`)»: todo o nada; el recálculo forma parte de la misma
  transacción y, si falla, el alta falla.
- `Book_Edition__c` — «Un libro solo una vez en cada edición» (before insert/update): el
  trigger de Libro-Edición hoy solo tiene eventos before; el recálculo se añade sin cambiar
  esa regla.
- `Book__c` — «No se puede borrar si tiene ediciones»: un libro con Libro-Edición no se
  borra, así que borrar libros no afecta al cálculo.

## Acceptance (feature-level)

- Un libro sin copias tiene false. Al crear una copia de una de sus ediciones, pasa a true.
- Al borrar una copia cuando quedan otras, de la misma edición o de otra del libro, sigue en
  true.
- Al borrar la última copia del libro, la edición se borra sola y el libro pasa a false.
- Al mover una copia a otra edición, quedan bien los libros de ambas, también si la edición
  de origen se queda sin copias y se borra.
- En una antología, el alta y la baja se reflejan en todos sus libros. Los que tienen copia
  en otra edición siguen en true.
- Al vincular un libro a una edición con copias, pasa a true. Al borrar ese vínculo, pasa a
  false si no tiene copias por otra edición.
- Al cambiar el libro de un Libro-Edición cuya edición tiene copias, el libro nuevo pasa a
  true y el antiguo pasa a false, salvo que tenga copias por otra edición.
- El alta y el borrado de 200 copias funcionan, con ediciones y libros distintos.
- El cálculo inicial corrige tanto libros que deberían estar en true como libros que
  deberían estar en false.
- Un usuario con `LibraryManager` o `LibraryReader` ve el campo y no puede editarlo.

## Open questions
