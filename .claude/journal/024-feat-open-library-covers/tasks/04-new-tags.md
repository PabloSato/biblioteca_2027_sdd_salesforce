# Task 04 — Cuatro etiquetas nuevas

Branch: feat/open-library-covers
Depends on: none
Next: 05

## Objective

Los libros tienen cuatro etiquetas más para elegir.

## Context

- `Book__c.Tags__c` toma sus valores del global value set `Tag`, y «Nuevo libro» los lee en el
  orden de la metadata: no hay que tocar nada más para que se puedan elegir.
- Sin tests: que un valor de picklist exista y se pueda guardar es comportamiento de la
  plataforma («not tested — platform»).

## Files to read

- `force-app/main/default/globalValueSets/Tag.globalValueSet-meta.xml` — lo cambia.

## Work order

Cuatro valores nuevos en `Tag`, ninguno predeterminado:

| Etiqueta              | Nombre API               | Posición                                                            |
| --------------------- | ------------------------ | ------------------------------------------------------------------- |
| Feminismo             | `Feminism`               | entre «Fantasía Épica» (`EpicFantasy`) y «Ficción» (`Fiction`)      |
| IA                    | `ArtificialIntelligence` | entre «Humor» (`Humor`) e «India» (`India`)                         |
| Nuevas Tecnologías    | `NewTechnologies`        | entre «Novela Negra» (`NoirNovel`) y «Obra Clásica» (`ClassicWork`) |
| Poema/Cantar de Gesta | `EpicPoem`               | entre «Piratas» (`Pirates`) y «Poesía» (`Poetry`)                   |

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El diff de `force-app/` solo añade esos cuatro valores, en esas posiciones.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Los demás valores de `Tag` y su orden.
