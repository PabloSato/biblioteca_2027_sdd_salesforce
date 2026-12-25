# Task 03 — filters

Branch: feat/home-book-search
Depends on: 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Los desplegables Etiqueta e Idioma del buscador filtran los resultados, solos o junto con
el texto, y lanzan la búsqueda en el momento al cambiarlos.

## Context (spec slice)

Copiado del spec (`016-spec.md`). El ejecutor no necesita abrir el spec.

### Filtros

- Etiqueta: si no está en «Todas», el libro tiene que tener ese valor entre sus etiquetas
  (`Book__c.Tags__c`, multiselección, global value set `Tag`).
- Idioma: si no está en «Todos», al menos una de las ediciones del libro tiene que tener ese
  valor entre sus idiomas (`Edition__c.Languages__c`, multiselección, global value set
  `Language`). Un libro sin ediciones no lo cumple.
- Texto, Etiqueta e Idioma se combinan: el libro tiene que cumplir todo lo que esté puesto.
  Se puede buscar solo con los desplegables, sin texto.

### Zona de resultados y cuándo se busca

- Hay un criterio activo cuando hay al menos una palabra de búsqueda, o cuando Etiqueta no
  está en «Todas», o cuando Idioma no está en «Todos».
- Sin ningún criterio activo, debajo de los controles no se ve nada.
- Si el usuario quita a mano el último criterio activo (borra el texto o vuelve a «Todas» /
  «Todos»), la zona de resultados desaparece.
- Al escribir, la búsqueda se lanza 300 ms después de la última pulsación (ya hecho en la
  tarea 02).
- Al cambiar Etiqueta o Idioma, la búsqueda se lanza en el momento, sin espera.
- Solo cuenta la última búsqueda lanzada: la respuesta de una anterior que llegue después
  se descarta. Si se quita el último criterio activo mientras algo carga, la zona
  desaparece y la respuesta que llegue se descarta.
- «Borrar búsqueda» vacía la caja, pone Etiqueta en «Todas» e Idioma en «Todos», y la zona
  desaparece (ya hecho en la tarea 02).

### Diseño (impuesto por el dueño, aprobado)

- Después de las consultas por palabra (tarea 02), una consulta con los filtros de etiqueta
  e idioma que trae los 50 primeros ordenados con la portada de su edición por defecto, y
  otra que cuenta el total. 3·N + 2 consultas.
- SOQL: máximo dos semi-joins por consulta y no se pueden combinar con OR.

### Lo que ya existe (tareas 01 y 02)

- `BookSearchController.search(String text, String tag, String language)`: calcula las
  palabras; sin palabras devuelve `SearchResult` vacío sin consultas; con palabras, 3
  consultas por palabra y la intersección en `candidates`; después la consulta de los 50 y
  la de `COUNT()`, con el `WHERE` construido en un solo método privado
  (`Id IN :candidates`). `tag` y `language` aún no se usan.
- LWC `bookSearch`: desplegables con centinela `__all__` para «Todas» / «Todos»;
  `countSearchWords(text)`; criterio activo = `countSearchWords(text) > 0`; búsqueda con
  `search({ text, tag: null, language: null })`, contador de peticiones `requestId`,
  espera de 300 ms en la caja; «Borrar búsqueda» ya resetea los desplegables.
- `BookSearchControllerTest` con O1 y S1–S20.

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata ni stub
nuevos: la firma ya existe y los permisos ya están.

### 1. Tests — `test-writer`

Delegar en `test-writer`: se amplía **`BookSearchControllerTest`** con F1–F3, una prueba
por criterio de la «Definition of done», llamando a `BookSearchController.search`
directamente.

Indicaciones para `test-writer`:

- Mismas reglas de datos que S1–S20: libros con `Skip_Author_Guard__c = true` tras
  `TestDataFactory.insertDefaultAuthor()`; ediciones con `Skip_Copy_Guard__c = true`,
  `Pages__c`, `Edition_Type__c` y `Languages__c` SIEMPRE explícito (el valor por defecto
  del picklist es `Spanish`).
- Valores reales de los global value sets: etiquetas, por ejemplo, `Africa` y
  `AncientRome`; idiomas `Spanish`, `English`, `French`.
- Se comprueban `total` y los Ids de `books`.

### Existing tests to adjust

Ninguno: S1–S20 pasan `tag` y `language` nulos, que siguen significando «Todas» / «Todos».

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                        |
| --------------- | ------------------- | ------------------------------------------------------------------------------ |
| F1              | Rojo en la aserción | Sin palabras, la implementación de la tarea 02 devuelve vacío: no sale A.      |
| F2              | Rojo en la aserción | Ídem: no sale A.                                                               |
| F3              | Rojo en la aserción | Sin filtros salen A, B y C, que cumplen el texto, no solo A (`total` 3, no 1). |

No probado:

- Que un cambio de desplegable busque sin espera, la zona y el descarte de respuestas: LWC
  sin Jest, fuera del alcance.
- Valor vacío o en blanco de `tag` / `language` = «Todas» / «Todos»: es el mismo camino que
  los nulos de S1–S20.

### 3. Implementación — agente principal

**`BookSearchController.search`**:

- `tag` y `language`: en blanco (`String.isBlank`) cuentan como nulos («Todas» / «Todos»).
- Criterio activo = hay palabras, o `tag` no nulo, o `language` no nulo. Sin criterio
  activo, `SearchResult` vacío sin consultas (como ahora).
- Las consultas por palabra no cambian. Si no hay palabras, no se hacen y no hay
  restricción a candidatos.
- El método privado del `WHERE` de las dos consultas finales une con `AND` las condiciones
  que tocan, en este orden:
  - con palabras: `Id IN :candidates`;
  - con etiqueta: `Tags__c INCLUDES (:tag)`;
  - con idioma: `Id IN (SELECT Book__c FROM Book_Edition__c WHERE
Edition__r.Languages__c INCLUDES (:language))` (un solo semi-join).
    Siempre hay al menos una, porque hay criterio activo. Todo como binds, en modo usuario,
    igual que en la tarea 02. Si la plataforma rechaza alguna de estas condiciones tal cual,
    parar y avisar al dueño.

**LWC `bookSearch`**:

- Criterio activo = `countSearchWords(text) > 0` o Etiqueta distinta de `__all__` o Idioma
  distinto de `__all__`.
- La búsqueda envía `tag` = Etiqueta y `language` = Idioma, o `null` cuando están en
  `__all__`.
- Al cambiar Etiqueta o Idioma (`onchange` de `lightning-combobox`): se guarda el valor, se
  cancela la espera pendiente de la caja y, si hay criterio activo, se busca en el momento
  (con el texto actual); si no lo hay, se invalida la búsqueda en curso, se oculta la zona y
  se vacían resultado y error, igual que al vaciar la caja.
- Al cambiar la caja, el criterio activo se calcula con la nueva regla (un filtro puesto
  mantiene la zona aunque se vacíe el texto, y la búsqueda se relanza a los 300 ms).

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`BookSearchControllerTest`):

- [ ] F1 — Etiqueta sola: A con etiquetas `Africa;AncientRome`, B con `AncientRome`, C sin
      etiquetas. `search(null, 'Africa', null)` → solo A; `total` 1.
- [ ] F2 — Idioma solo: A con dos ediciones, una `Spanish` y otra `English;French`; B con
      una edición `Spanish`; C sin ediciones. `search(null, null, 'French')` → solo A;
      `search(null, null, 'Spanish')` → A y B, no C.
- [ ] F3 — Combinados: A, B y C cumplen la palabra «prueba»: A con etiqueta `Africa` y una
      edición `English`; B con `Africa` y una edición `Spanish`; C sin etiquetas y una
      edición `English`. D no cumple la palabra y tiene `Africa` y una edición `English`.
      `search('prueba', 'Africa', 'English')` → solo A; `total` 1.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Las consultas por palabra, la normalización, la portada, el orden y el tope de 50
  (tarea 02).
- Metadata y permission sets; `TextNormalizer`; tests de Jest; `docs/behaviour/`
  (tarea 04).
