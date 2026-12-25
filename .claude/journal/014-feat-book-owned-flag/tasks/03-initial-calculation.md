# Task 03 — initial-calculation

Branch: feat/book-owned-flag
Depends on: 01, 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Un script de Apex anónimo, guardado en el repo, calcula «Lo tengo»
(`Book__c.Is_Owned__c`) en todos los libros que ya existen en `biblioteca`, y se lanza una
vez.

## Context (spec slice)

Copiado del spec (`014-spec.md`). El ejecutor no necesita abrir el spec.

### Cálculo inicial

- Un script de Apex anónimo, guardado en el repo, que calcula el campo en todos los libros
  existentes. Se lanza una vez con `sf apex run`.
- Reutiliza la misma clase que los triggers, sin duplicar la lógica.
- Se puede relanzar sin efectos secundarios: corrige tanto libros que deberían estar en
  true como libros que deberían estar en false, y no toca los que ya están bien.

### Lo que ya existe (tareas 01 y 02)

- `BookOwnership.recalculate(Set<Id> bookIds)`: recalcula `Is_Owned__c` de esos libros
  (true si hay al menos una copia de alguna edición vinculada al libro por un
  Libro-Edición), guarda en modo sistema solo los que cambian y devuelve cuántos guardó.
  Corregir en los dos sentidos y no tocar los que están bien ya lo prueba
  `BookOwnershipTest` (criterio O1 de la tarea 01).
- Desplegado en `biblioteca` por `run-deploy.sh` en las tareas 01 y 02, junto con los
  triggers: a partir de ahí, cada cambio nuevo ya mantiene el campo.

## Work order

Sin cambios en `force-app/`, sin tests (Apex anónimo).

### 1. Script — agente principal

`scripts/apex/book-owned-initial-calculation.apex`, con exactamente esta lógica:

```apex
// Branch 014: one-off calculation of Book__c.Is_Owned__c for every existing book.
// Safe to run again: BookOwnership.recalculate only saves books whose value changes.
List<Book__c> books = [SELECT Id FROM Book__c WITH USER_MODE LIMIT 10001];
Assert.isTrue(
  books.size() <= 10000,
  'More than 10000 books: this script does not cover them all.'
);
Integer updated = BookOwnership.recalculate(
  new Map<Id, Book__c>(books).keySet()
);
System.debug(
  LoggingLevel.ERROR,
  'Is_Owned__c updated on ' + updated + ' of ' + books.size() + ' books.'
);
```

El tope de 10000 es el límite de filas DML de una transacción: con más libros, el script
falla en la aserción en vez de dejar libros sin calcular. `LoggingLevel.ERROR` para que la
línea salga en el log por defecto de `sf apex run`.

### 2. Lanzarlo en `biblioteca`

Solo después de que el script pase el lint. Anunciar y lanzar, solo en su llamada, y
esperar la aprobación del owner:

`sf apex run --file scripts/apex/book-owned-initial-calculation.apex --target-org biblioteca`

Leer la salida entera. Correcto: `Compiled successfully.`, `Executed successfully.` y la
línea `Is_Owned__c updated on N of M books.`. Anotar N y M en `014-decisions.md`.

Si falla (la aserción de los 10000 libros, o un libro que el guardado rechaza por una regla
de `BookTrigger`), no se guarda nada: parar, copiar el error al owner y no reintentar. No
relanzarlo para comprobar que el segundo pase da 0: el spec pide un solo lanzamiento.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El script existe en `scripts/apex/book-owned-initial-calculation.apex` con la lógica
      de arriba, y solo llama a `BookOwnership.recalculate` para calcular (sin repetir la
      regla).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `sf apex run` en `biblioteca` termina con `Executed successfully.` y la línea con N y
      M, anotados en `014-decisions.md`.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio bajo `force-app/`.
- Relanzar el script o verificar a mano los libros en la org.
- `docs/behaviour/`: tarea 04.
