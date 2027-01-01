# Task 04 — Documentación

Branch: feat/refine-duplicate-titles
Depends on: 03
Next: none

## Objective

`docs/behaviour/` describe la regla de títulos duplicados por título, subtítulo y «Cómic».

## Context

- Los títulos de las entradas no cambian, para que los enlaces entre documentos sigan valiendo.
- Cada texto va en la misma línea que el resto de su apartado, sin saltos.

## Files to read

- `docs/behaviour/Book__c.md` — lo cambia.
- `docs/behaviour/Book_Author__c.md` — lo cambia.
- `docs/behaviour/Author__c.md` — lo cambia.
- `.claude/templates/behaviour-template.md` — formato de las entradas.
- `force-app/main/default/classes/BookHandler.cls` — comprobar las entradas.
- `force-app/main/default/classes/BookAuthorHandler.cls` — comprobar las entradas.
- `force-app/main/default/classes/BookService.cls` — comprobar el alta.

## Work order

Antes de escribir, comprobar cada frase contra el código. Si no coinciden, parar y avisar. Si la tarea
01 creó una clase compartida, leerla también y añadirla en «Código» de las entradas 1, 2 y 3.

### 1. `Book__c.md` — «Un autor no puede tener dos libros con el mismo título»

- «Se dispara» pasa a ser:

  > al cambiar el título, el subtítulo (`Subtitle__c`) o la casilla «Cómic» (`Is_Comic__c`) de un libro que ya tiene autores, desde la interfaz o por API/cargas de datos. Un cambio solo de mayúsculas, tildes o espacios en el título o el subtítulo no se comprueba. Un título vacío tampoco (ya lleva «El título es obligatorio.»).

- «Hace» pasa a ser:

  > si alguno de sus autores, salvo VV.AA., ya tiene otro libro con la misma combinación de título normalizado, subtítulo y casilla «Cómic», impide guardar con un error en el campo Título, aunque lo cambiado sea el subtítulo o la casilla. Un libro y un cómic pueden llamarse igual, y también dos tomos con distinto subtítulo. El subtítulo se compara con el mismo criterio que el título; no tener subtítulo es distinto de tener uno. Las etiquetas no cuentan. Con un autor: «{Autor} ya tiene otro libro con este título: «{Título}».»; si es un cómic, «otro cómic»; si tiene subtítulo, «con este título y subtítulo: «{Título}: {Subtítulo}».». Con varios autores, un solo mensaje que los enumera por orden de su nombre normalizado (`Author__c.Normalized_Name__c`: no cuentan las tildes ni las mayúsculas, y el artículo inicial va al final), separados por «; »: «Ya hay otros libros con este título: Ana Pérez («La Isla»); Luis Gil («La Isla»).», con los mismos cambios para cómics («otros cómics») y subtítulo. El título y el subtítulo son los del otro libro (si son varios, el primero en orden alfabético). En una misma carga, si un libro cambia y pasa a coincidir con otro que conserva su combinación, se rechaza el que cambia, sea cual sea el orden de los dos, y el otro se guarda; si cambian los dos y acaban iguales, se guarda el primero y se rechaza el siguiente; si uno deja libre su combinación y otro la ocupa, se guardan los dos. Al crear un libro no se comprueba aquí, sino al vincularle autores (ver [Book_Author__c — Un autor no puede tener dos libros con el mismo título](Book_Author__c.md#un-autor-no-puede-tener-dos-libros-con-el-mismo-título)).

- «Desde» termina además en «; cambia en 028-feat-refine-duplicate-titles».

### 2. `Book_Author__c.md` — «Un autor no puede tener dos libros con el mismo título»

- En «Hace», sustituir desde el principio hasta «se guarda el primero y se rechaza el siguiente.»
  (incluido) por:

  > si el autor, salvo VV.AA., ya está en otro libro con la misma combinación de título normalizado (`Book__c.Normalized_Name__c`), subtítulo (`Book__c.Subtitle__c`, comparado con el mismo criterio que el título) y casilla «Cómic» (`Book__c.Is_Comic__c`), impide guardar con un error del registro (no en el campo Autor): «{Autor} ya tiene otro libro con este título: «{Título}».»; si es un cómic, «otro cómic»; si tiene subtítulo, «con este título y subtítulo: «{Título}: {Subtítulo}».». El título y el subtítulo son los del otro libro (si son varios, el primero en orden alfabético). Un libro y un cómic con el mismo título se permiten, y también dos libros con distinto subtítulo o uno con subtítulo y otro sin él. Si una misma carga vincula el autor a dos libros con la misma combinación, se guarda el primero y se rechaza el siguiente.

- En «Hace», «Al cambiar el título de un libro» pasa a ser «Al cambiar el título, el subtítulo o la
  casilla «Cómic» de un libro».
- «Desde» termina además en «; cambia en 028-feat-refine-duplicate-titles».

### 3. `Author__c.md` — «Sus libros no pueden repetir título (resumen)»

- En «Se dispara» y en «Hace», «al cambiar el título de uno de sus libros» pasa a ser «al cambiar el
  título, el subtítulo o la casilla «Cómic» de uno de sus libros».
- En «Hace», «en dos libros con el mismo título normalizado» pasa a ser «en dos libros, ni en dos
  cómics, con el mismo título y subtítulo».
- «Desde» termina además en «; cambia en 028-feat-refine-duplicate-titles».

### 4. `Book__c.md` — menciones en otras entradas

- «Alta de libros»: «porque su autor ya tiene otro libro con el mismo título» pasa a ser «porque su
  autor ya tiene otro libro con el mismo título, subtítulo y casilla «Cómic»».
- «Limitación conocida: restaurar un libro desde la papelera»: «mientras no cambie su título
  normalizado» pasa a ser «mientras no cambie su título, su subtítulo o su casilla «Cómic»».
- «Desde» de las dos termina además en «; cambia en 028-feat-refine-duplicate-titles».

### 5. `Book__c.md` — límite de las cargas grandes (aceptado en la revisión, tarea 02)

- En «Hace» de «Un autor no puede tener dos libros con el mismo título», después de «si uno deja
  libre su combinación y otro la ocupa, se guardan los dos.», añadir:

  > Esto vale para los libros que Salesforce procesa juntos (bloques de 200 registros): en una carga mayor, si el libro que ocupa una combinación va en un bloque anterior al del libro que la deja libre, se rechaza, y dos libros que la intercambian desde bloques distintos pueden rechazarse.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las entradas están escritas y coinciden con el código que citan.
- [ ] Los títulos de las entradas no han cambiado.

## Out of scope for this task

- `force-app/`.
- Entradas de otros comportamientos.
