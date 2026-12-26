# Journal 018 — feat/home-latest-additions — Decisions

Branch: feat/home-latest-additions

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-26 — Huecos de la spec rellenados en el plan

Decision: el propietario aprueba el plan con tres decisiones que la spec no fijaba: (1) la plantilla pone las dos columnas solo en pantallas grandes (`largeDeviceSize`); en tableta en vertical y en móvil las regiones se apilan; (2) en `latestAdditions`, una pestaña cuya llamada aún no ha respondido no muestra nada (ni spinner, ni texto de vacío, ni aviso); (3) cada método de `LatestAdditionsController` lanza una excepción si el usuario no puede leer los objetos (consultas en modo usuario, sin `try/catch`), y el LWC muestra el aviso de esa pestaña.
Why: la spec no lo decía y el ejecutor no debe elegir.
Alternatives rejected: un spinner mientras carga; dos columnas también en tableta.
Files touched: `.claude/journal/018-feat-home-latest-additions/tasks/02-home-template.md`, `tasks/03-latest-additions.md`

### 2026-12-26 — Tests existentes afectados por la tarea 01

Decision: `BookEditionTriggerTest.unlinkingOnlyEditionWithCopyClearsBookOwned` y `deletingMarkedLinkMarksOldestByDateNotById` borran el único Libro-Edición de una edición; `test-writer` los ajusta en la tarea 01 dando a esa edición un segundo libro. `scripts/sample-data.js clean` no se rompe: las 3 ediciones de muestra tienen copia y se borran solas, con sus Libro-Edición en cascada.
Why: la regla nueva rechaza ese borrado; lo que comprueban los tests no cambia.
Alternatives rejected: ninguna.
Files touched: `.claude/journal/018-feat-home-latest-additions/tasks/01-edition-keeps-a-book.md`

### 2026-12-26 — Tarea 01 cerrada: una edición nunca se queda sin libros

Decision: `BookEditionTrigger` gana `before delete` y `BookEditionHandler.preventRemovingLastBook` rechaza, con `addError` sin campo, todos los Libro-Edición de una edición que quedaría sin libros en la operación. Usa una sola consulta agregada `WITH USER_MODE` por operación (`total` de la edición menos los que se borran, rechaza si es 0 o menos). Sin desviaciones respecto a la tarea.
Why: cumple D1–D4 de la spec; el borrado en cascada no se ve afectado porque la plataforma no lanza el trigger del hijo.
Alternatives rejected: ninguna (la tarea no dejaba opciones).
Files touched: `force-app/main/default/triggers/BookEditionTrigger.trigger`, `force-app/main/default/classes/BookEditionHandler.cls`, `force-app/main/default/classes/BookEditionTriggerTest.cls` (escrito por `test-writer`)

Resultado: red de `test-writer` con 26 de 28 pasando (D1 y D3 rojos en la aserción, como se esperaba); deploy real `0Affj00000ew0yHCAQ` con 28 de 28 tests pasando; lint sin Critical ni High. Quedan sin probar en esta tarea la cascada, el cambio de libro y la excepción de `Skip_Copy_Guard__c` (los cubre la suite completa del pre-push). Análisis parcial.

### 2026-12-26 — Tarea 02: plantilla propia y `Library_Home` desplegadas

Decision: el primer deploy falló con «The formfactor type 'SMALL' isn't valid» en el `.design` copiado de la tarea. El propietario decide quitar todas las líneas `<flexipage:formfactor>` de las regiones (su `type` solo admite Medium y Large; el móvil se gestiona solo) y dar a cada región `name` y `defaultWidth` (obligatorio): `region1` Xlarge, `region2` Large, `region3` Small. Se mantiene `design:supportedFormFactors` con Large y Small, obligatorio en una App Page. El apilado en móvil lo resuelve el `.cmp` (`size="12"` y `largeDeviceSize` 8/4). Sin `label` en las regiones (no lo tenían y es opcional).
Why: el fallo era de contenido del task file, no de prefijo ni de nombres de región; no hizo falta el plan B.
Alternatives rejected: cambiar `SMALL` por `Small` (en `formfactor` no es válido con ninguna grafía); plan B (desplegar solo la plantilla y cambiar la página por clics).
Files touched: `force-app/main/default/aura/appHomeHeaderTwoColumnsRightSidebar/` (`.cmp`, `.design`, `.cmp-meta.xml`), `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`, `.claude/journal/018-feat-home-latest-additions/tasks/02-home-template.md`

Resultado: los dos supuestos sin documentar quedan confirmados por el deploy real `0Affj00000ew2iLCAQ` (2 de 2 componentes, sin tests de Apex): la plantilla propia se referencia con el prefijo `c:` y los nombres `region1`, `region2` y `region3` de la página coinciden con los de la plantilla. Lint sin Critical ni High (574 violaciones Moderate, Low o Info, todas de código anterior). El primer deploy fallido, `0Affj00000ew1zBCAQ`, no guardó nada. Análisis parcial.

### 2026-12-26 — Tarea 03: «Últimos añadidos» desplegado en `region2` de `Library_Home`

Decision: `LatestAdditionsController` (solo lectura, `with sharing`, `WITH USER_MODE`, sin `try/catch`) y el LWC `latestAdditions` con tres pestañas, desplegados con `LibraryManager` (solo `classAccesses` de la clase nueva) y `Library_Home` (solo `latestAdditions` en `region2`). Sin desviaciones de comportamiento respecto a la tarea. Dos correcciones en `LatestAdditionsControllerTest`, hechas por `test-writer`: (1) los `insert` dentro de bucle de C1, C3 y C5 pasan a un único `insert` de lista, porque `OperationWithLimitsInLoop` es High y bloquea el lint; (2) el test de C6 comparaba con el literal `'Only book'`, pero el proyecto normaliza el título al guardar (`'Only Book'`), así que las aserciones comparan con el `Name` guardado (autorizado por el propietario; el controlador no cambió).
Why: el lint y el deploy real las exigieron; lo que comprueba cada criterio no cambia.
Alternatives rejected: tocar el controlador para que devuelva el literal esperado por el test.
Files touched: `force-app/main/default/classes/LatestAdditionsController.cls`, `force-app/main/default/classes/LatestAdditionsControllerTest.cls` (escrito por `test-writer`), `force-app/main/default/lwc/latestAdditions/`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`

Resultado: red de `test-writer` con 7 de 7 en rojo por aserción; Jest de `latestAdditions` 14 de 14; deploy real `0Affj00000ew5I1CAI` con 7 de 7 tests. El primer deploy, `0Affj00000ew4sDCAQ`, falló en C6 y no guardó nada. Lint sin Critical ni High (585 violaciones Moderate, Low o Info, casi todas de código anterior; las propias son de la misma pauta: ApexDoc `@return`, `RunAs` y el `100%` del `.cover`, idéntico a `bookSearch.css`). La salida del lint se trunca en el harness: la tabla final se leyó del fichero que guarda el harness, con Read. Análisis parcial.

### 2026-12-26 — Tarea 04: «Añadir» desplegado en `region3` de `Library_Home`

Decision: LWC `addRecords` con `lightning-card` «Añadir» y tres botones a todo el ancho: «Nuevo libro» (`brand`) y «Nueva edición» (`neutral`), desactivados y sin `onclick`, `title` ni texto de ayuda; y «Nueva copia», que navega con `NavigationMixin` a `standard__objectPage` (`Copy__c`, `new`) sin valores por defecto. `Library_Home` solo gana `addRecords` en `region3`. Sin desviaciones respecto a la tarea.
Why: cumple A1–A3 de la spec; los botones de libro y edición se activarán en la feature que cree sus pantallas de alta.
Alternatives rejected: ninguna (la tarea no dejaba opciones).
Files touched: `force-app/main/default/lwc/addRecords/` (`.html`, `.js`, `.js-meta.xml`, `__tests__/addRecords.test.js`), `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`

Resultado: Jest de `addRecords` 3 de 3; deploy real `0Affj00000ew6afCAA` (2 de 2 componentes, sin tests de Apex); lint sin Critical ni High (586 violaciones Moderate, Low o Info, casi todas de código anterior; la propia es un Info de `cpd` por el mock de `lightning/navigation`, copiado de `bookSearch.test.js` como pedía la tarea). Análisis parcial.

### 2026-12-26 — Tarea 05: documentación de comportamiento y cierre de la rama

Decision: `docs/behaviour/Book_Edition__c.md` gana «Una edición siempre tiene al menos un libro» y `docs/behaviour/Edition__c.md` gana su resumen «Siempre tiene al menos un libro (resumen)». Antes de escribir se comprobó contra `BookEditionTrigger`, `BookEditionHandler.preventRemovingLastBook` (mensaje exacto) y `LatestAdditionsController` (sin DML), y `git diff develop...HEAD --stat -- force-app` confirmó que no hay otros triggers, handlers, validaciones, campos ni fórmulas nuevos o cambiados. Se compara contra `develop`, que es la rama de referencia según `git.md`; en el Gate A se había anunciado `main` por error. Sin otras desviaciones; no se tocó `force-app/`, así que no hubo lint ni deploy.
Why: la regla nueva de la tarea 01 es lo único de la rama que cambia qué pasa al guardar o borrar un registro.
Alternatives rejected: ninguna.
Files touched: `docs/behaviour/Book_Edition__c.md`, `docs/behaviour/Edition__c.md`

Cierre de rama: el propietario aprueba mover tres lecciones: la del `.design` de plantilla Aura (solo `name` y `defaultWidth` en las regiones) a `.claude/rules/metadata-lessons.md`, y las de «sin `insert` en bucle en los tests» y «`Name` normalizado al guardar» a `.claude/agents/test-writer.md`. El resto de `Key decisions` (prefijo `c:` y regiones `region1`/`region2`/`region3`, huecos del plan, `classAccesses` solo en `LibraryManager`) se queda aquí, en las entradas de las tareas 02 y 03 y en la de los huecos del plan.
Why: son las únicas entradas que valen para cualquier rama.
Alternatives rejected: ninguna.
Files touched: `.claude/rules/metadata-lessons.md`, `.claude/agents/test-writer.md`, `.claude/status.md`
