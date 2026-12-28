# Task 05 — Revisión

Branch: feat/new-book-tickets
Depends on: 01, 02, 03, 04
Next: 06

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/023-feat-new-book-tickets/023-spec.md` — contrastar los hallazgos.
- `.claude/journal/023-feat-new-book-tickets/023-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

### Tabla aprobada por el propietario (Gate A)

| #   | Hallazgo                                                                        | Decisión                           |
| --- | ------------------------------------------------------------------------------- | ---------------------------------- |
| 1   | El error de carga se queda al volver (`newBook`, `newEdition`)                  | Arreglar                           |
| 2   | Listas sin recargar al volver a un formulario sin tocar                         | Se deja                            |
| 3   | El aviso «guardado, pero no entero» sigue al volver por el menú                 | Se deja                            |
| 4   | El modal de etiquetas reaparece en «Corregir la edición» y da error al cerrarlo | Arreglar                           |
| 5   | El modal no retiene el foco                                                     | Se deja                            |
| 6   | Se pierde lo movido sin «Aceptar» al salir con el modal abierto                 | Se deja                            |
| 7   | Escape con la página oculta (sin confirmar)                                     | Se deja                            |
| 8   | Sin aviso de Lightning al volver, listas de cuando se limpió (sin confirmar)    | Se deja                            |
| 9   | Conservar lo escrito depende de Lightning                                       | Ya aprobado (decisiones, tarea 01) |
| 10  | Disposición no comparada con la maqueta                                         | Se deja                            |

Arreglos (no cambian Apex; tests de Jest del ejecutor):

- 1: si la carga falló, al volver a la pantalla (reconexión o `CurrentPageReference`) se
  vuelve a cargar y, si responde, aparece el formulario. En las dos pantallas.
- 4: cuando el libro se guarda pero no entero, el modal de etiquetas queda cerrado y no
  reaparece en «Corregir la edición».

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los hallazgos tienen una decisión del propietario.
- [x] Si hay arreglos: Jest de los LWC tocados, `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
