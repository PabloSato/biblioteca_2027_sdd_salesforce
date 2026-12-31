# Task 03 — Título duplicado en una misma carga y orden de los autores

Branch: fix/isbn-form-and-duplicate-titles
Depends on: none
Next: 04

## Objective

Al actualizar libros, un autor no acaba con dos títulos iguales por el orden de la carga, y el mensaje
con varios autores los ordena sin contar las tildes.

## Context

- Un libro **conserva su título** si su título normalizado no cambia. Cambiar solo mayúsculas o tildes
  es conservarlo.
- El orden de los dos libros en la carga no importa: el rechazado es siempre el renombrado.
- `{Título}` en el mensaje es el título del libro que lo conserva.
- Sigue como hoy:
  - Si dos libros de la carga se renombran al mismo título, se guarda el primero y se rechaza el
    siguiente.
  - Si un libro de la carga deja libre un título y otro lo toma, se guardan los dos.
  - VV.AA. no cuenta, y los textos de los mensajes no cambian.
- El orden de los autores es el de `Author__c.Normalized_Name__c`: no cuentan tildes, diéresis ni
  mayúsculas, y el artículo inicial va al final. `LibraryManager` ya puede leer ese campo.

## Files to read

- `force-app/main/default/classes/BookHandler.cls` — lo cambia.
- `force-app/main/default/classes/BookTriggerTest.cls` — recibe C1 y C2.
- `.claude/rules/apex-lessons.md` — comportamiento de la plataforma.

## Work order

1. Tests, asignados a `test-writer`.
2. `BookHandler.blockDuplicateTitlesPerAuthor`: las dos reglas. Su firma no cambia.

### Tests — `test-writer`

- En `BookTriggerTest`, sección «Libros duplicados por autor», con los ayudantes que ya usa. Un test
  por criterio.

### Existing tests to adjust

Ninguno.

### Expected red

Los dos tests fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — Ana Pérez tiene «La Isla» y «El Faro»; «El Faro» se crea **antes** que «La Isla». En una
      actualización parcial (`allOrNone = false`)
      van, en este orden, «El Faro» con `Name` «La Isla» y «La Isla» con solo `Subtitle__c` cambiado.
      El primero se rechaza con un único error, en `Name`: «Ana Pérez ya tiene otro libro con este
      título: «La Isla».», y sigue llamándose «El Faro». El segundo se guarda con su subtítulo nuevo.
- [ ] C2 — Álvaro Ruiz y Luis Gil tienen cada uno un libro «La Isla» y comparten «El Faro». Al
      renombrar «El Faro» a «La Isla», se rechaza con un único error, en `Name`: «Ya hay otros libros
      con este título: Álvaro Ruiz («La Isla»); Luis Gil («La Isla»).».
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- La misma regla al vincular autores (`BookAuthorHandler`).
- `docs/behaviour/` (tarea 08).
