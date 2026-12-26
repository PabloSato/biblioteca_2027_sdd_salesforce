# Journal 020 — feat/google-books-isbn-lookup — Decisions

Branch: feat/google-books-isbn-lookup

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-26 — Tarea 01: credenciales de Google Books

- **Excepción manual (no puede ser metadata):** el valor del parámetro de autenticación
  `ApiKey` del principal `GoogleBooksKey` de la External Credential `GoogleBooksApi`. Lo
  introduce el dueño a mano en el org. Ruta: Setup → Named Credentials → pestaña External
  Credentials → `API de Google Books` → Principals → `GoogleBooksKey` → Edit →
  Authentication Parameters → Add. La clave nunca está en el repo y el agente no la pide ni
  la comprueba.
- **Metadata escrita a mano:** no hay generador `sf` no interactivo para External ni Named
  Credential. El deploy (`0Affj00000exkarCAA`) la aceptó a la primera, así que los nombres
  de elementos de la Metadata API que dio la tarea quedan verificados.
- **Atributos añadidos que la tarea no fijaba:** `sequenceNumber` `1` en los dos
  `externalCredentialParameters` y `parameterGroup` `DefaultGroup` en la cabecera
  `x-goog-api-key`. El org los aceptó; ningún nombre, etiqueta ni valor decidido cambió.
- **`LibraryManager`:** acceso al principal `GoogleBooksApi-GoogleBooksKey` y lectura de
  `UserExternalCredential` (solo `allowRead`). `LibraryReader` no se toca.
- **Cierre de la tarea 01:** el dueño confirmó el 2026-12-26 que puso `ApiKey` a mano en el
  principal `GoogleBooksKey`. La tarea 01 se marca `[x]` y el puntero pasa a la tarea 02.

### 2026-12-26 — Tarea 02: servicio de búsqueda por ISBN

- **Servicio:** `GoogleBooksService.searchByIsbn(String isbn)` (`public with sharing`,
  `@AuraEnabled`), con `GoogleBooksService.Result` (`status`, `body`, `httpStatusCode`,
  `errorMessage`). Sin SOQL, sin DML y sin clave: la cabecera `x-goog-api-key` la añade
  Salesforce desde la External Credential.
- **Limpieza del ISBN:** `replaceAll('[\\s-]', '')`, es decir, cualquier espacio en blanco y el
  guion. Después `EncodingUtil.urlEncode(<limpio>, 'UTF-8')`. Un ISBN nulo o que queda vacío
  devuelve `KO` / `ISBN vacío` sin llamar a Google.
- **200 inválido:** se parsea con `JSON.deserializeUntyped`. Cuenta como no válido (`KO`,
  `Respuesta de Google no válida`) un cuerpo que no es JSON, que no es un objeto, que no tiene
  `totalItems` o cuyo `totalItems` no es entero. Un cuerpo vacío o en blanco se trata igual,
  con una guarda previa para que el servicio no lance nunca. Ningún test cubre esa guarda de
  forma directa.
- **Tests:** `test-writer` escribió `GoogleBooksServiceTest` (G1–G9). Red: 0 pasan y 9 fallan,
  todas en aserciones. En G7 la comprobación de «sin llamadas» no llega a ejecutarse en el red
  porque el test falla antes en `status`; no cambia el red.
- **Comprobaciones:** `run-lint.sh` sin violaciones Critical ni High (en los ficheros nuevos,
  1 Moderate `ExcessiveParameterList` en el helper de los tests y varias Low de estilo).
  `run-deploy.sh` correcto, deploy `0Affj00000exo9pCAA`, 9/9 tests. La salida del deploy no
  imprime el porcentaje de cobertura de `GoogleBooksService`; el pre-push exige ≥ 90 % por
  clase y es donde se medirá.
- **`LibraryManager`:** solo gana el `classAccesses` de `GoogleBooksService`. `LibraryReader`
  no se toca.

### 2026-12-26 — Tarea 03: documentación

- **Sin cambios en `docs/behaviour/`:** el diff de la rama contra `develop`
  (`git diff develop...HEAD -- force-app`) toca 7 ficheros, todos de las tareas 01 y 02
  (`GoogleBooksService` con su test, External Credential, Named Credential y
  `LibraryManager`). No hay triggers, handlers, validaciones, objetos, campos ni fórmulas, y
  `GoogleBooksService` no tiene DML ni SOQL. La tarea cierra sin tocar ficheros de
  documentación ni `force-app/`, y por eso no hay deploy.
- **Rama base:** la referencia es `develop`, no `main`. Un primer diff contra `main` trajo 35
  ficheros de trabajo anterior que `main` aún no tiene y no valía como comprobación. Se
  repitió contra `develop`.
- **Cierre de rama:** `Status: Complete`. Lecciones propuestas al dueño según
  `.claude/rules/journal.md` § Branch close cleanup.
- **Lecciones movidas (aprobadas por el dueño):** la clave de API nunca va en el repo, ni se
  pide ni se escribe como ejemplo → `.claude/rules/metadata-lessons.md` § Credentials. La
  cobertura de clase no la imprime `run-deploy.sh` y la mide el pre-push →
  `.claude/instructions/sf-cli.md`.
- **Descartadas (solo de esta rama):** existencia de la External y la Named Credential, y de
  `GoogleBooksService.searchByIsbn` con sus accesos en `LibraryManager` (ya en las entradas
  de las tareas 01 y 02). Se añade aquí un dato que faltaba: los valores vacíos de `Result`
  son `null`.
