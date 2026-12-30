# Task 07 — Documentación

Branch: fix/isbn-form-and-duplicate-titles
Depends on: 06
Next: none

## Objective

`docs/behaviour/` describe la regla de títulos duplicados como queda tras la rama.

## Context

- Solo cambia una entrada de `Book__c.md`. El resumen de `Author__c.md` y la entrada de
  `Book_Author__c.md` siguen siendo ciertos: no hablan del orden de la carga de libros ni del orden de
  los autores en el mensaje.
- Vaciar el formulario no lleva entrada: no ocurre al guardar ni al borrar.
- Los tests de `TextNormalizer` tampoco: no cambian el comportamiento.

## Files to read

- `docs/behaviour/Book__c.md` — lo cambia.
- `.claude/templates/behaviour-template.md` — formato de las entradas.
- `force-app/main/default/classes/BookHandler.cls` — comprobar la entrada.

## Work order

Antes de escribir, comprobar cada frase contra el código. Si no coinciden, parar y avisar.

### `Book__c.md` — «Un autor no puede tener dos libros con el mismo título»

- En «Hace», cambiar «que los enumera por orden alfabético, separados por «; »:» por:

  > que los enumera por orden de su nombre normalizado (`Author__c.Normalized_Name__c`: no cuentan las
  > tildes ni las mayúsculas, y el artículo inicial va al final), separados por «; »:

- En «Hace», justo antes de «Si una misma carga renombra dos libros», añadir:

  > Si una misma carga renombra un libro al título de otro libro del mismo autor que también va en la
  > carga y conserva su título normalizado, se rechaza el renombrado, sea cual sea el orden de los dos,
  > y el otro se guarda.

- «Desde» termina además en «; cambia en 027-fix-isbn-form-and-duplicate-titles».

Cada texto se escribe en la misma línea que el resto de «Hace», sin saltos.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] La entrada está escrita y coincide con el código que cita.
- [ ] Su título no cambia, así que los enlaces entre documentos siguen valiendo.

## Out of scope for this task

- `force-app/`.
- Entradas de otros comportamientos.
