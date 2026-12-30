# Task 03 — Revisión

Branch: feat/saga-number-range
Depends on: 01, 02
Next: 04

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/026-feat-saga-number-range/026-spec.md` — contrastar los hallazgos.
- `.claude/journal/026-feat-saga-number-range/026-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

### Hallazgos aprobados en el Gate A (ningún arreglo)

| #   | Revisor               | Qué falla                                                                                  | Decisión        | Motivo                                                                                      |
| --- | --------------------- | ------------------------------------------------------------------------------------------ | --------------- | ------------------------------------------------------------------------------------------- |
| 1   | code (medio)          | Ordenar la vista `All` por «Números en la saga» ordena como texto                          | Falso positivo  | Lo pide la spec: «el orden es de texto (el 10 antes que el 2): aceptado por el propietario» |
| 2   | spec (parcial)        | La lista de la saga añade la columna en vez de sustituirla                                 | Ya aprobado     | Registro de decisiones, tarea 01                                                            |
| 3   | spec (ambiguo)        | Los libros ya guardados se ven en las listas sin ceros de más                              | No se cambia    | La spec pide ese formato en «Datos»                                                         |
| 4   | spec (no verificable) | Tests en verde y desplegado                                                                | No se hace nada | Tareas 01 y 02 desplegadas; la suite completa corre en el pre-push                          |
| 5   | code y spec (nota)    | `docs/behaviour/` describe las reglas sin rango (`Book__c.md:41` y `:49`, `Saga__c.md:57`) | Tarea 05        | Comprobado: la tarea 05 ya cubre las tres líneas                                            |

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Todos los hallazgos tienen una decisión del propietario.
- [ ] Si hay arreglos: Jest de los LWC tocados, `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
