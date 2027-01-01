# Task 02 — Revisión

Branch: feat/refine-duplicate-titles
Depends on: 01
Next: 03

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/028-feat-refine-duplicate-titles/028-spec.md` — contrastar los hallazgos.
- `.claude/journal/028-feat-refine-duplicate-titles/028-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Todos los hallazgos tienen una decisión del propietario.
- [ ] Si hay arreglos: `scripts/gates/run-lint.sh` y `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
