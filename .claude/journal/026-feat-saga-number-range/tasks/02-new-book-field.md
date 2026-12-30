# Task 02 — Número o rango en «Nuevo libro»

Branch: feat/saga-number-range
Depends on: 01
Next: 03

## Objective

En «Nuevo libro», la casilla «Nº en la saga» admite un número (`2`) o un rango (`1-3`).

## Context

- Sigue siendo una sola casilla, con su etiqueta. Pasa a ser de texto y pierde las flechas de
  subir y bajar. En el móvil no debe pedir el teclado numérico, porque no siempre tiene guion.
- No cambia: cuándo está desactivada, cuándo es obligatoria, cuándo se vacía, que la marca de
  error se quite al escribir, y lo que sale si está vacía. Una casilla solo con espacios cuenta
  como vacía.
- El formato se valida con una expresión regular (decisión del propietario).
- Los dos mensajes nuevos salen en la casilla y en la barra al pulsar «Guardar», y en la barra
  ocupan el sitio que hoy tiene el del número negativo. Ese mensaje deja de existir en esta
  pantalla: un negativo es un error de formato.
- El repetido lo comprueba la org y ya llega a la barra por el camino de hoy.

## Files to read

- `force-app/main/default/lwc/newBook/newBook.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.html` — lo cambia.
- `force-app/main/default/lwc/newBook/__tests__/newBook.test.js` — lo cambia.

## Work order

- `newBook`: la casilla «Nº en la saga» y lo que se envía a `saveBook` (F1–F5). El libro enviado
  lleva siempre `Saga_Number__c` y `Saga_Number_End__c`, como números o `null`.

### Jest — agente principal

Comando: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`

### Existing tests to adjust

En `newBook.test.js`:

- J8 «sends the book and the authors with a filled row only, in order»: el libro enviado lleva
  además `Saga_Number_End__c: null`.
- J18 «does not save a negative number in the saga», J18 «puts the negative sentence after «Falta»
  and before the repeated authors» y J26: donde esperan el mensaje de número negativo, esperan el
  de F3. El orden en la barra no cambia.

### Expected red

Todos los tests nuevos y los ajustados fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] F1 — Con saga elegida, al guardar `1-3` se envía `Saga_Number__c` 1 y `Saga_Number_End__c` 3;
      al guardar `2`, 2 y `null`.
- [ ] F2 — También se admiten, con lo que se envía:

      | Escrito             | `Saga_Number__c` | `Saga_Number_End__c` |
      | ------------------- | ---------------- | -------------------- |
      | `2,5`               | 2.5              | `null`               |
      | `2.5`               | 2.5              | `null`               |
      | `1-2,5`             | 1                | 2.5                  |
      | `1 - 3`, con espacios también al principio y al final | 1 | 3     |
      | `0`                 | 0                | `null`               |
      | `0-3`               | 0                | 3                    |
      | `1234,56`           | 1234.56          | `null`               |

- [ ] F3 — Con `1-`, `-1`, `1-2-3`, `1 a 3`, `1–3` (guion largo), `2,555`, `12345` o `1,` no se
      guarda nada; la casilla queda marcada como errónea y en ella y en la barra sale «Escribe un
      número (2) o un rango (1-3).».
- [ ] F4 — Con `3-1`, `3-3` o `10-9` no se guarda nada; la casilla queda marcada como errónea y en
      ella y en la barra sale «El último número del rango debe ser mayor que el primero.».
- [ ] F5 — Con `2-10` se guarda: los dos números se comparan como números, no como texto.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Apex y metadata de `Book__c`.
- «Nº en la colección» y las demás casillas numéricas.
- Vaciar el formulario al repetir la búsqueda por ISBN (ticket 47).
