# Task 05 — Documentación

Branch: feat/saga-number-range
Depends on: 04
Next: none

## Objective

`docs/behaviour/` describe el rango en el número de la saga.

## Context

- Solo cambian entradas que ya existen: tres de `Book__c.md` y una de `Saga__c.md`. Lo que no se
  indica abajo se queda como está.
- «Alta de libros» de `Book__c.md` no cambia: no enumera los campos que guarda.
- `Saga_Number_Range__c` no lleva entrada: es una fórmula del propio libro, sin otros objetos.

## Files to read

- `docs/behaviour/Book__c.md` — lo cambia.
- `docs/behaviour/Saga__c.md` — lo cambia.
- `.claude/templates/behaviour-template.md` — formato de las entradas.
- `force-app/main/default/classes/BookHandler.cls` — comprobar las entradas.
- `force-app/main/default/objects/Book__c/fields/Saga_Number_End__c.field-meta.xml` — comprobar
  las entradas.

## Work order

Antes de escribir, comprobar cada frase contra el código. Si no coinciden, parar y avisar.

En las cuatro entradas, «Desde» termina además en «; cambia en 026-feat-saga-number-range».

### `Book__c.md` — «Saga, número en la saga y universo: reglas al guardar»

Al final de «Hace», añadir:

> Un libro que reúne varios números de la saga guarda el primero en `Saga_Number__c` y el último en `Saga_Number_End__c` («Nº en la saga (hasta)»); con un solo número, `Saga_Number_End__c` queda vacío. Con saga, si el último no es mayor que el primero, impide guardar con «El último número del rango debe ser mayor que el primero.» en Nº en la saga (hasta). Sin saga, el aviso de que el número sobra sale en cada uno de los dos campos que esté relleno. Con saga y sin primer número, sale solo el aviso de que falta en Nº en la saga; con el primero negativo, solo el de negativo. El último también se redondea a 2 decimales, y las reglas se comprueban con los números ya redondeados.

### `Book__c.md` — «Número único dentro de la saga»

Sustituir «Hace» por:

> impide guardar si otro libro de la misma saga ya tiene exactamente el mismo número o el mismo rango, con «Ya existe un libro con ese número en esta saga.» en el campo Nº en la saga. Los solapes se permiten: un libro 1-3 convive con el 1, el 2 y el 3 sueltos, y con el 1-2 o el 2-4. En sagas distintas se puede repetir todo. Si una misma carga trae dos libros de la misma saga con el mismo número o el mismo rango, se guarda el primero y se rechaza el siguiente. Un libro con el rango mal puesto no se comprueba como repetido. Para comprobarlo, en cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la saga (18 caracteres), `|` y el número con punto decimal y 2 decimales (por ejemplo, `…|2.50`) y, si hay rango, otro `|` y el último número (`…|1.00|3.00`), o lo deja vacío si el libro no tiene saga; cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad.

### `Book__c.md` — «Limitación conocida: restaurar un libro desde la papelera»

En «Hace», cambiar «ya tiene su número, la marca de único» por «ya tiene su mismo número o rango,
la marca de único».

### `Saga__c.md` — «Número de sus libros único dentro de la saga (resumen)»

En «Hace», cambiar «no pueden tener el mismo Nº en la saga; en sagas distintas sí.» por «no pueden
tener exactamente el mismo número o el mismo rango, aunque sí solaparse (el 1-3 y el 2); en sagas
distintas se puede repetir todo.».

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las cuatro entradas están escritas y coinciden con el código y la metadata que citan.
- [ ] Los títulos de las entradas no cambian, así que los enlaces entre documentos siguen valiendo.

## Out of scope for this task

- `force-app/`.
- Entradas de otros comportamientos.
