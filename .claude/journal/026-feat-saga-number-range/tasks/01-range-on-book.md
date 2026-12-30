# Task 01 — Rango en el número de la saga del libro

Branch: feat/saga-number-range
Depends on: none
Next: 02

## Objective

Un libro puede guardar un rango («1-3») como número en la saga, con sus reglas, y el rango se ve
en la ficha y en las listas.

## Context

- Un tomo que reúne varios números de una saga se registra como un solo libro. El primer número
  va en `Saga_Number__c`, que no cambia, y el último en el campo nuevo. Un libro con un solo
  número deja el campo nuevo vacío.
- Los textos de los mensajes que ya existen no cambian.
- Reglas sin criterio propio:
  - Con saga y sin primer número, aunque esté el último, sale solo el error que ya existe en
    `Saga_Number__c`.
  - Sin saga, el error va en cada uno de los dos números que esté relleno, y el rango no se
    comprueba.
  - Un rango mal formado (C1) no se comprueba además como repetido.
  - Si una misma carga trae dos libros de una saga con el mismo rango, se guarda el primero y se
    rechaza el siguiente, como hoy con el número.
  - Los solapes no se avisan ni se impiden.
- `Unique_Key__c` de un libro con un solo número conserva su formato de hoy, para que los libros
  ya guardados sigan protegidos sin volver a guardarlos.
- Dónde se ve:
  - Ficha del libro (página y layout): «Nº en la saga (hasta)», editable, justo después de «Nº en
    la saga». «Números en la saga» no sale en la ficha.
  - Lista de libros de la ficha de la saga y vista `All` de libros: la columna «Números en la
    saga» sustituye a «Nº en la saga», en su mismo sitio. La lista de la saga sigue ordenada por
    `Saga_Number__c`.
  - Cambio aprobado al ejecutar: la lista de la saga conserva la columna «Nº en la saga» y añade
    justo después «Números en la saga», porque la plataforma no ordena por un campo que no es
    columna. En la vista `All` sí se sustituye.
- `LibraryReader` no necesita entradas: tiene `viewAllFields` en `Book__c`.

## Files to read

- `.claude/skills/custom-object-metadata/SKILL.md` — reglas para campos y permisos.
- `force-app/main/default/objects/Book__c/fields/Saga_Number__c.field-meta.xml` — modelo del
  campo numérico.
- `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml` — modelo de
  la fórmula de texto.
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia.
- `force-app/main/default/flexipages/Book_Record_Page.flexipage-meta.xml` — lo cambia.
- `force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml` — lo cambia.
- `force-app/main/default/layouts/Saga__c-Saga Layout.layout-meta.xml` — lo cambia.
- `force-app/main/default/objects/Book__c/listViews/All.listView-meta.xml` — lo cambia.
- `force-app/main/default/classes/BookHandler.cls` — lo cambia.
- `force-app/main/default/classes/BookService.cls` — lo cambia.
- `force-app/main/default/classes/BookTriggerTest.cls` — recibe C1–C7.
- `force-app/main/default/classes/BookServiceTest.cls` — recibe C8.

## Work order

1. Campos nuevos en `Book__c`:
   - `Saga_Number_End__c`, «Nº en la saga (hasta)»: numérico, opcional, con la misma precisión y
     escala que `Saga_Number__c`.
   - `Saga_Number_Range__c`, «Números en la saga»: fórmula de texto (C7).
2. `LibraryManager`: `Saga_Number_End__c` editable, `Saga_Number_Range__c` de solo lectura.
3. Página, layouts y vista, según «Dónde se ve». `UNVERIFIED`: que la lista relacionada admita
   ordenar por un campo que ya no es columna. Si el deploy lo rechaza, parar y avisar al
   propietario.
4. Tests, asignados a `test-writer`.
5. `BookHandler.enforceSagaRules`: reglas del rango y clave única (C1–C6).
6. `BookService.createBook`: guarda también `Saga_Number_End__c` (C8).

### Tests — `test-writer`

- `BookTriggerTest`: C1–C7. `BookServiceTest`: C8. Un test por criterio.
- Los libros de prueba se crean como en los tests de saga que ya hay en cada clase.
- El ayudante `assertErrors` indexa por mensaje y no sirve para C2, que espera el mismo mensaje
  en dos campos.

### Existing tests to adjust

Ninguno: el comportamiento de los libros con un solo número no cambia.

### Expected red

Con la metadata creada y sin el Apex nuevo, todos fallan en su aserción salvo:

- C3 pasa: hoy ya sale solo ese error. Vigila que la regla del rango no añada otro.
- C5 pasa: hoy el primer número ya choca. Vigila que la clave nueva no deje repetir rangos.
- C7 pasa: la fórmula es metadata y ya existe. `UNVERIFIED`: que la plataforma convierta 0.5 y
  2.50 en texto como `0.5` y `2.5`. Si C7 falla, se corrige la fórmula, no el test.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — En una saga, un libro con `Saga_Number__c` 3 y `Saga_Number_End__c` 1, y otro con 3 y 3,
      se rechazan con un único error, en `Saga_Number_End__c`: «El último número del rango debe ser
      mayor que el primero.».
- [ ] C2 — Un libro sin saga con `Saga_Number__c` 1 y `Saga_Number_End__c` 3 se rechaza con dos
      errores, uno en cada campo, los dos con «El número en la saga solo se puede indicar si el
      libro pertenece a una saga.».
- [ ] C3 — En una saga, un libro con `Saga_Number__c` -1 y `Saga_Number_End__c` -2 se rechaza con
      un único error, en `Saga_Number__c`: «El número en la saga no puede ser negativo.».
- [ ] C4 — Con un libro 1-3 ya guardado en una saga, se guardan en esa misma saga los libros 1, 2,
      3, 1-2 y 2-4.
- [ ] C5 — Con un libro 1-3 ya guardado en una saga, otro 1-3 en la misma saga se rechaza con un
      único error, en `Saga_Number__c`: «Ya existe un libro con ese número en esta saga.».
- [ ] C6 — Los números se redondean a 2 decimales (la mitad hacia arriba) antes de comprobar las
      reglas: un libro con 1 y 2.555 se guarda con `Saga_Number_End__c` 2.56 y `Unique_Key__c`
      `<Id de la saga, 18 caracteres>|1.00|2.56`; un libro con 1 y 1.004 se rechaza con el error de
      C1.
- [ ] C7 — `Saga_Number_Range__c` según los dos números guardados (en sagas distintas o sin
      choques entre ellos):

      | `Saga_Number__c` | `Saga_Number_End__c` | `Saga_Number_Range__c` |
      | ---------------- | -------------------- | ---------------------- |
      | 2                | vacío                | `2`                    |
      | 1                | 3                    | `1-3`                  |
      | 2.5              | vacío                | `2,5`                  |
      | 0.5              | 10                   | `0,5-10`               |
      | 0                | vacío                | `0`                    |
      | vacío (sin saga) | vacío                | vacío                  |

- [ ] C8 — `BookService.createBook` con un libro con saga, `Saga_Number__c` 1 y
      `Saga_Number_End__c` 3 crea el libro con los dos números.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- La pantalla «Nuevo libro» (tarea 02).
- `Saga_Number__c` y los libros ya guardados.
- `docs/behaviour/` (tarea 05).
