# Task 04 — Casos que faltan en los tests de `TextNormalizer`

Branch: fix/isbn-form-and-duplicate-titles
Depends on: none
Next: 05

## Objective

Los tests de `TextNormalizer` detectan los 7 fallos que hoy se les escapan.

## Context

- Una prueba con 14 mutantes (fallos puestos a propósito en una copia del código) dejó 7 vivos: el 1,
  3, 6, 11, 12, 13 y 14. Los otros 7 ya los detectan los tests que existen, que no cambian.
- El código está bien. Si un test nuevo falla, hay un fallo en `TextNormalizer`: parar y avisar al
  propietario, sin ajustar el resultado esperado.
- La lista original de mutantes no se guardó. La tabla de abajo los reconstruye a partir del
  comportamiento que describe el ticket 35.

## Files to read

- `force-app/main/default/classes/TextNormalizerTest.cls` — recibe C1–C7.
- `force-app/main/default/classes/TextNormalizer.cls` — líneas de los mutantes; no se cambia.
- `.claude/agents/mutation-tester.md` — formato de `.mutation/mutants.json` y uso del script.

## Work order

1. Tests, asignados a `test-writer`.
2. Relanzar los mutantes de la tabla: escribir `.mutation/mutants.json` con ellos (clase
   `TextNormalizer`, test `TextNormalizerTest`) y lanzar `scripts/gates/run-mutation.sh` con un tiempo
   límite de 600000 ms. Sustituye el contenido anterior del archivo, que es de otra rama y no está en
   git.

### Tests — `test-writer`

- En `TextNormalizerTest`, sección «Title case», sobre `TextNormalizer.titleCase(String)`. Un test por
  criterio, con todas las entradas de su criterio.
- Las excepciones del criterio se asignan a `TextNormalizer.spellings`, en el orden dado. «–» es sin
  asignarlas.
- Todos los criterios son **Expected green**, como en `test-writer` § Mutation task: no se lanza
  `run-red.sh`. El verde lo comprueba el deploy, y que sirven, los mutantes.

### Mutantes

Se fijan aquí porque el ejecutor no puede deducir de los archivos cuáles sobrevivieron. Líneas y
código comprobados contra `TextNormalizer.cls`. Todos son `expression`.

| `id` | Línea | `original`                                                    | `mutated`                                             | Criterio |
| ---- | ----- | ------------------------------------------------------------- | ----------------------------------------------------- | -------- |
| 1    | 227   | `token.endsWith('.')`                                         | `false`                                               | C1       |
| 3    | 160   | `parts[p].startsWith('¿')`                                    | `false`                                               | C2       |
| 15   | 161   | `parts[p].startsWith('¡')`                                    | `false`                                               | C2       |
| 6    | 205   | `lower.substring(0, 1).isNumeric()`                           | `false`                                               | C3       |
| 11   | 312   | `start + candidate.words.size() <= tokens.size()`             | `start + candidate.words.size() < tokens.size()`      | C4       |
| 12   | 329   | `tokens[start + k].toLowerCase(LOCALE) != candidate.words[k]` | `false`                                               | C5       |
| 16   | 329   | `tokens[start + k].toLowerCase(LOCALE) != candidate.words[k]` | `true`                                                | C5       |
| 13   | 373   | `((MultiSpelling) other).words.size() - words.size()`         | `words.size() - ((MultiSpelling) other).words.size()` | C6       |
| 14   | 354   | `first.substring(0, a)`                                       | `''`                                                  | C7       |

El 15 y el 16 son la otra mitad del 3 y del 12.

### Existing tests to adjust

Ninguno.

### Expected red

Ninguno: todos pasan a la primera.

## Definition of done

**Automatic checks (agent verifies, in order):**

| Criterio | Excepciones                     | Entrada              | Resultado            |
| -------- | ------------------------------- | -------------------- | -------------------- |
| C1       | –                               | `fin. el regreso`    | `Fin. El Regreso`    |
| C2       | –                               | `dune ¿el mesías?`   | `Dune ¿El Mesías?`   |
| C2       | –                               | `dune ¡el mesías!`   | `Dune ¡El Mesías!`   |
| C3       | –                               | `3.er asalto`        | `3.er Asalto`        |
| C4       | `EE. UU.`                       | `viaje a ee. uu.`    | `Viaje a EE. UU.`    |
| C5       | `NY vs LA`                      | `ny vs la`           | `NY vs LA`           |
| C5       | `NY vs LA`                      | `ny con la`          | `Ny con la`          |
| C6       | `EE. UU.`, `EE. UU. de América` | `ee. uu. de américa` | `EE. UU. de América` |
| C7       | `EE. UU.`                       | `(ee. uu.)`          | `(EE. UU.)`          |

- [ ] C1–C7 — Cada entrada da exactamente su resultado, comparado con mayúsculas y tildes.
- [ ] Mutantes: el control sale verde y mueren los 9. Si alguno sobrevive, parar y avisar.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `TextNormalizer.cls`.
- Los tests que ya existen en `TextNormalizerTest`.
