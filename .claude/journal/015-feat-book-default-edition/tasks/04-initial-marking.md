# Task 04 — initial-marking

Branch: feat/book-default-edition
Depends on: 01, 02, 03
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Un script de Apex anónimo, guardado en el repo, deja con un vínculo marcado «Por defecto»
(`Book_Edition__c.Is_Default__c`) cada libro que ya tiene ediciones en `biblioteca`, y se
lanza una vez.

## Context (spec slice)

Copiado del spec (`015-spec.md`). El ejecutor no necesita abrir el spec.

### Datos que ya existen

- Cada libro que ya tenga ediciones queda con un vínculo marcado: el más antiguo.
- Se hace con un script de Apex anónimo, guardado en el repo, que se lanza una vez con
  `sf apex run`. Reutiliza la misma clase que los triggers, sin duplicar la lógica.
- Recorre todos los libros con vínculos: si un libro no tiene ninguno marcado, marca el más
  antiguo; si tiene varios marcados, deja solo el más antiguo de los marcados. No toca los
  libros con exactamente uno marcado ni los libros sin ediciones, así que se puede relanzar
  sin efectos secundarios.
- Si hay más de 10 000 libros, falla sin cambiar nada y avisa, como el script de la 014.
- «El más antiguo» es el vínculo con la `CreatedDate` del propio vínculo más antigua; a igual
  fecha, gana el de Id menor.

### Lo que ya existe (tareas 01–03)

- `BookDefaultEdition.apply(Set<Id> bookIds)`: para cada libro con vínculos, si tiene alguno
  marcado deja solo el más antiguo de los marcados; si no, marca el más antiguo de todos;
  guarda solo los vínculos que cambian y devuelve cuántos guardó. Lo prueba
  `BookDefaultEditionTest` (D1, tarea 01): corrige libros sin marca y con varias, no toca los
  que están bien ni los libros sin vínculos, y una segunda llamada devuelve 0.
- Desplegado en `biblioteca` por `run-deploy.sh` en las tareas 01–03, junto con los
  triggers: desde entonces cada cambio nuevo ya mantiene la marca.
- Precedente: `scripts/apex/book-owned-initial-calculation.apex` (rama 014).

## Work order

Sin cambios en `force-app/`, sin tests (Apex anónimo).

### 1. Script — agente principal

`scripts/apex/book-default-edition-initial-marking.apex`, con exactamente esta lógica:

```apex
// Branch 015: one-off marking of Book_Edition__c.Is_Default__c for every book with editions.
// Safe to run again: BookDefaultEdition.apply only saves links whose value changes.
List<Book__c> books = [
  SELECT Id
  FROM Book__c
  WHERE Id IN (SELECT Book__c FROM Book_Edition__c)
  WITH USER_MODE
  LIMIT 10001
];
Assert.isTrue(
  books.size() <= 10000,
  'More than 10000 books with editions: this script does not cover them all.'
);
Integer updated = BookDefaultEdition.apply(new Map<Id, Book__c>(books).keySet());
System.debug(
  LoggingLevel.ERROR,
  'Is_Default__c updated on ' + updated + ' links of ' + books.size() + ' books.'
);
```

El tope de 10000 es el límite de filas DML de una transacción: con más libros, el script
falla en la aserción sin guardar nada. `LoggingLevel.ERROR` para que la línea salga en el log
por defecto de `sf apex run`.

### 2. Lanzarlo en `biblioteca`

Solo después de que el script pase el lint. Anunciar y lanzar, solo en su llamada, y
esperar la aprobación del owner:

`sf apex run --file scripts/apex/book-default-edition-initial-marking.apex --target-org biblioteca`

Leer la salida entera. Correcto: `Compiled successfully.`, `Executed successfully.` y la
línea `Is_Default__c updated on N links of M books.`. Anotar N y M en `015-decisions.md`.

Si falla (la aserción de los 10000 libros, o un error al guardar), no se guarda nada:
parar, copiar el error al owner y no reintentar. No relanzarlo para comprobar que el segundo
pase da 0: el spec pide un solo lanzamiento.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El script existe en `scripts/apex/book-default-edition-initial-marking.apex` con la
      lógica de arriba, y solo llama a `BookDefaultEdition.apply` para decidir la marca (sin
      repetir la regla).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `sf apex run` en `biblioteca` termina con `Executed successfully.` y la línea con N y
      M, anotados en `015-decisions.md`.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Cualquier cambio bajo `force-app/`.
- Relanzar el script o verificar a mano los vínculos en la org.
- `docs/behaviour/`: tarea 05.
