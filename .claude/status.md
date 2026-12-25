# Status

Status: Complete
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/name-normalization
Journal: .claude/journal/012-feat-name-normalization/
Current task:
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Las 7 tareas están cerradas y confirmadas por el owner (`TextNormalizer`,
`Spelling_Exception__mdt`, nombres únicos en toda la app y dentro de su padre, títulos de libro
y edición, libros duplicados por autor, recálculo en la org y documentación en
`docs/behaviour/`). Falta que el owner haga push y abra la PR.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Spec approved by the owner on 2026-12-22; all behaviour, API names and lengths are in
  `012-spec.md`.
- Las reglas de texto están documentadas una vez en
  `docs/behaviour/Spelling_Exception__mdt.md` y enlazadas desde los 14 objetos con nombre.
  Restaurar desde la papelera no recalcula los campos ni comprueba la unicidad ni el libro
  duplicado.
- `TextNormalizer` (`titleCase`, `normalize`, `normalizeSearch`) está desplegado; los tests
  fijan excepciones propias con `TextNormalizer.spellings`.
- `run-deploy.sh` despliega solo los ficheros de `force-app` que cambian y ejecuta los tests
  que cambian más `<Class>Test` de cada clase cambiada: una clase cubierta solo por un test con
  otro nombre falla el 75 % por clase si ese test no cambia también.
- `test-writer` no puede listar ni buscar en el repo: los tests existentes afectados por un
  cambio los detecta la suite completa del pre-push.
- El owner añadió `pmd-biblioteca.xml` y cambió `code-analyzer.yml`; está documentado en
  `docs/quality-gates.md` (sección del 25 de diciembre).

## Next steps

- El owner hace push de la rama (pre-push corre la suite completa) y abre la PR.
