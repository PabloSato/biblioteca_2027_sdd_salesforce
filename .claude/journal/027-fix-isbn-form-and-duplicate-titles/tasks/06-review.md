# Task 06 — Revisión

Branch: fix/isbn-form-and-duplicate-titles
Depends on: 01, 02, 03, 04, 05
Next: 07

## Objective

Revisar la rama terminada con `spec-reviewer` y `code-reviewer`.

## Context

Se ejecuta como describe `ejecutar` § Review task.

## Files to read

- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-spec.md` — contrastar los hallazgos.
- `.claude/journal/027-fix-isbn-form-and-duplicate-titles/027-decisions.md` — contrastar los hallazgos.

## Work order

- Revisión asignada a `spec-reviewer` y `code-reviewer`.
- El ejecutor añade aquí los arreglos aprobados tras su Gate A.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Todos los hallazgos tienen una decisión del propietario.
- [ ] Si hay arreglos: Jest de los LWC tocados, `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Arreglar algo que el propietario no haya aprobado.
