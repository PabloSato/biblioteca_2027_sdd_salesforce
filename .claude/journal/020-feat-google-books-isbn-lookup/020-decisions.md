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
