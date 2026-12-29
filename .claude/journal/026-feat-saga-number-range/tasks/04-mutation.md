# Task 04 — Mutación

Branch: feat/saga-number-range
Depends on: 03
Next: 05

## Objective

Comprobar con `mutation-tester` que los tests de Apex de la rama detectan fallos.

## Context

Se ejecuta como describe `ejecutar` § Mutation task.

## Files to read

- `.claude/journal/026-feat-saga-number-range/026-spec.md` — juzgar los supervivientes.
- `.claude/journal/026-feat-saga-number-range/026-decisions.md` — juzgar los supervivientes.
- `.claude/rules/testing.md` — qué casos llevan test.

## Work order

- Mutantes asignados a `mutation-tester`.
- El ejecutor añade aquí los tests y arreglos aprobados tras su Gate A.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Todos los supervivientes tienen una decisión del propietario.
- [ ] Si hay tests o arreglos: los mutantes relanzados mueren, y `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Escribir un test o un arreglo que el propietario no haya aprobado.
