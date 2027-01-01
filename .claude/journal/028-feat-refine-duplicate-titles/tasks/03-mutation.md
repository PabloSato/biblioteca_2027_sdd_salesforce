# Task 03 — Mutación

Branch: feat/refine-duplicate-titles
Depends on: 02
Next: 04

## Objective

Comprobar con `mutation-tester` que los tests de Apex de la rama detectan fallos.

## Context

Se ejecuta como describe `ejecutar` § Mutation task.

## Files to read

- `.claude/journal/028-feat-refine-duplicate-titles/028-spec.md` — juzgar los supervivientes.
- `.claude/journal/028-feat-refine-duplicate-titles/028-decisions.md` — juzgar los supervivientes.
- `.claude/rules/testing.md` — qué casos llevan test.

## Work order

- Mutantes asignados a `mutation-tester`.
- El ejecutor añade aquí los tests y arreglos aprobados tras su Gate A.

### Supervivientes (aprobado en Gate A)

26 mutantes, 25 detectados, 1 superviviente, 0 dudosos, 0 fallos en el código.

| Id  | Dónde                       | Qué deja de funcionar                                                                                     | Decisión      |
| --- | --------------------------- | --------------------------------------------------------------------------------------------------------- | ------------- |
| 17  | `BookAuthorHandler.cls:550` | Al vincular un autor a dos libros iguales en la misma carga, el error no muestra el subtítulo del primero | Falta un test |

### Tests

Assigned to `test-writer`. Un solo test nuevo, en la clase que ya existe
`force-app/main/default/classes/BookAuthorTriggerTest.cls`. No se cambia ningún otro test. No hay
metadatos ni stubs que crear: el código ya está implementado.

## Acceptance criteria

- **AC1** — `Expected green` (test que faltaba; debe detectar el mutante 17).
  - Entrada: existe VV.AA.; la autora «Ana Pérez»; dos libros con `Is_Comic__c = false` y título
    «Inventario Uno», el primero con subtítulo «La Búsqueda» y el segundo con «la busqueda». Ana no
    está vinculada a ninguno. Se insertan en una sola carga, con guardado parcial, los dos vínculos
    de Ana: primero el del primer libro y después el del segundo.
  - Resultado: el primer vínculo se guarda. El segundo se rechaza con un único error, de registro
    (sin campo), con este texto exacto:
    `Ana Pérez ya tiene otro libro con este título y subtítulo: «Inventario Uno: La Búsqueda».`
    Ana queda con un solo vínculo, el del primer libro.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [x] Todos los supervivientes tienen una decisión del propietario.
- [x] Si hay tests o arreglos: los mutantes relanzados mueren, y `scripts/gates/run-lint.sh` y
      `scripts/gates/run-deploy.sh` green.

## Out of scope for this task

- Escribir un test o un arreglo que el propietario no haya aprobado.
