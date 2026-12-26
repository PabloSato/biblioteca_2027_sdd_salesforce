# Task 02 — isbn-lookup-service

Branch: feat/google-books-isbn-lookup
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Crear `GoogleBooksService.searchByIsbn`, que busca un ISBN en Google Books a través de la
Named Credential `GoogleBooks` y devuelve la respuesta de Google sin adaptar, con
`FOUND` / `NOT_FOUND` / `KO`. Se puede llamar desde Apex y desde LWC.

## Context (spec slice)

Copiado del spec (`020-spec.md`). El ejecutor no necesita abrir el spec.

### Búsqueda

- Solo por ISBN.
- URL final: `https://www.googleapis.com/books/v1/volumes?q=isbn:<ISBN>`. La Named
  Credential `GoogleBooks` (tarea 01) guarda `https://www.googleapis.com/books/v1`; el
  servicio le añade `/volumes?q=isbn:<ISBN>`.
- La clave va en la cabecera `x-goog-api-key`, NUNCA en la URL. La añade Salesforce desde
  la External Credential `GoogleBooksApi` (tarea 01); el servicio no la pone ni la conoce.
- Sin ISBN no se llama a Google.
- Antes de llamar se quitan del ISBN los espacios y los guiones
  (`978-84-376-0494-7` → `9788437604947`).
- «Sin ISBN» es: nulo, vacío, solo espacios en blanco, o que no quede nada tras quitar
  espacios y guiones (p. ej. `" - "`).
- No se valida el formato del ISBN (ni longitud ni dígito de control): lo que queda tras
  limpiar se manda a Google, que decide.
- El valor limpio se codifica para la URL, para que caracteres raros no rompan la consulta
  ni añadan otros filtros a `q=`.

### Resultados

- **Found**: Google responde HTTP 200 con `totalItems` > 0.
- **Not Found**: HTTP 200 con `totalItems` = 0.
- **KO**: cualquier HTTP distinto de 200, o la llamada falla (`CalloutException`).
- **Sin ISBN**: también `KO`; no se llama a Google, `body` y `httpStatusCode` vacíos,
  `errorMessage` exactamente `ISBN vacío`. No hay un cuarto estado.
- **200 inválido**: también `KO`; HTTP 200 pero el cuerpo no es JSON válido o no tiene
  `totalItems`. `httpStatusCode` 200 y `body` lo que llegó.

### Resultado que recibe quien llama

- El servicio siempre devuelve un resultado y nunca lanza una excepción a quien llama.
- `status`: exactamente uno de `FOUND`, `NOT_FOUND`, `KO`.
- `body`: el JSON de Google como texto, sin parsear ni cambiar. `FOUND`: la respuesta
  completa con `items[]`; `NOT_FOUND`: la respuesta de Google (con `totalItems: 0`); `KO`:
  lo que respondió Google si respondió; vacío si falló con `CalloutException`.
- `httpStatusCode`: el HTTP que devolvió Google; vacío si Google no respondió.
- `errorMessage`: solo en `KO`; vacío en `FOUND` y `NOT_FOUND`.

| Caso                                        | `errorMessage`                              |
| ------------------------------------------- | ------------------------------------------- |
| Sin ISBN                                    | `ISBN vacío`                                |
| HTTP distinto de 200                        | `HTTP <código>`, p. ej. `HTTP 503`          |
| HTTP 200, JSON no válido o sin `totalItems` | `Respuesta de Google no válida`             |
| `CalloutException`                          | el mensaje de la propia excepción, tal cual |

- Los datos de Google no se adaptan. Los campos de interés están en `items[].volumeInfo`
  (`title`, `subtitle`, `authors[]`, `publisher`, `description`, `industryIdentifiers[]`,
  `pageCount`, `language`, `categories[]`, `imageLinks`); cualquiera puede faltar, y al
  servicio le da igual porque no los lee.

### Quién llama

- Desde Apex y desde LWC (`@AuraEnabled`, sin caché: cada búsqueda va a Google). Los cuatro
  valores del resultado son visibles para el LWC. En esta rama no se hace ningún LWC.

### Permisos y nombres

- `LibraryManager`: acceso a la clase `GoogleBooksService`. `LibraryReader` nada (su
  licencia no admite acceso a clases Apex).
- Clase `GoogleBooksService`, método `searchByIsbn(String isbn)`, tipo
  `GoogleBooksService.Result`.
- Los tests usan `HttpCalloutMock` y nunca llaman a Google.

## Files to read

- `.claude/journal/020-feat-google-books-isbn-lookup/tasks/01-google-books-credentials.md` —
  solo la tabla de nombres: `GoogleBooks` es el nombre del endpoint `callout:`.
- `force-app/main/default/classes/BookSearchController.cls` y su `-meta.xml` — modelo de
  clase `with sharing` con clases internas `@AuraEnabled` y de `-meta.xml` (API 68.0).
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia
  (`classAccesses`).

## Work order

Orden obligatorio: stub → metadata → tests (`test-writer`) → red → implementación.

### Decisiones del plan (aprobadas por el dueño con el plan)

- «Vacío» en el resultado es `null` (no cadena vacía) en `body`, `httpStatusCode` y
  `errorMessage`.
- `status` es texto (`String`) con los valores `FOUND`, `NOT_FOUND`, `KO`;
  `httpStatusCode` es `Integer`.
- «Espacios» al limpiar incluye cualquier espacio en blanco (espacio, tabulador, salto de
  línea), además del guion `-`. Ningún otro carácter se quita.
- Codificación: `EncodingUtil.urlEncode(<ISBN limpio>, 'UTF-8')`. Endpoint exacto:
  `callout:GoogleBooks/volumes?q=isbn:<ISBN limpio codificado>`, método `GET`. El servicio
  no pone ninguna cabecera.

### 1. Stub — agente principal

Clase nueva `GoogleBooksService` (`public with sharing`), con su `-meta.xml` (API 68.0):

```apex
public with sharing class GoogleBooksService {
  /** What a lookup returns. Empty values are null. */
  public class Result {
    @AuraEnabled
    public String status;
    @AuraEnabled
    public String body;
    @AuraEnabled
    public Integer httpStatusCode;
    @AuraEnabled
    public String errorMessage;
  }

  /** Looks up one ISBN in Google Books. Never throws. */
  @AuraEnabled
  public static Result searchByIsbn(String isbn) {
    return new Result();
  }
}
```

### 2. Metadata — agente principal

- `LibraryManager`: `classAccesses` de `GoogleBooksService`, `enabled` `true`, en su orden
  alfabético entre las que ya hay. Nada más cambia.

### 3. Tests — `test-writer`

Delegar en `test-writer`: clase nueva **`GoogleBooksServiceTest`**, una prueba por criterio
G1–G9 de la «Definition of done», llamando a `GoogleBooksService.searchByIsbn` directamente.

Indicaciones para `test-writer`:

- Cada test registra su propio `HttpCalloutMock` con `Test.setMock`. El mock guarda las
  peticiones que recibe (para comprobar endpoint, método, cabeceras y número de llamadas) y
  devuelve el código y el cuerpo que diga el test, o lanza `CalloutException` con el mensaje
  que diga el test.
- Ningún test inserta registros: el servicio no consulta ni guarda nada.
- Se comprueban siempre los cuatro valores del resultado, incluidos los `null`.

### Existing tests to adjust

Ninguno: la clase es nueva y ninguna otra la usa. Análisis parcial: el resto de la suite se
comprueba en el pre-push.

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)  | Esperado en red     | Por qué                                                   |
| ---------------- | ------------------- | --------------------------------------------------------- |
| G1 FOUND         | Rojo en la aserción | El stub devuelve `status` `null`.                         |
| G2 NOT_FOUND     | Rojo en la aserción | Ídem.                                                     |
| G3 HTTP 503      | Rojo en la aserción | Ídem.                                                     |
| G4 200 no JSON   | Rojo en la aserción | Ídem.                                                     |
| G5 200 sin total | Rojo en la aserción | Ídem.                                                     |
| G6 Callout       | Rojo en la aserción | Ídem (el stub no llama, así que tampoco lanza).           |
| G7 Sin ISBN      | Rojo en la aserción | `status` y `errorMessage` `null`; «sin llamadas» sí pasa. |
| G8 Limpieza/URL  | Rojo en la aserción | El stub no llama: el mock no registra ninguna petición.   |
| G9 Codificación  | Rojo en la aserción | Ídem.                                                     |

No probado:

- Que Salesforce añada `x-goog-api-key` desde la credencial: plataforma, no se puede ver
  con un mock.
- Sin acceso a la clase o al principal: plataforma.
- `@AuraEnabled` visible para un LWC: plataforma (no hay LWC en esta rama).

### 5. Implementación — agente principal

`searchByIsbn` cumple el Context y las decisiones del plan. Sin SOQL ni DML. No lanza
nunca: captura `CalloutException`, y un cuerpo que no se puede parsear cuenta como 200
inválido.

## Definition of done

**Automatic checks (agent verifies, in order):**

Servicio (`GoogleBooksServiceTest`):

- [ ] G1 — FOUND: mock 200 con un cuerpo JSON con `totalItems` 1 y un `items[]` con un
      `volumeInfo` → `status` `FOUND`, `body` idéntico al del mock, `httpStatusCode` 200,
      `errorMessage` `null`.
- [ ] G2 — NOT_FOUND: mock 200 con `{"kind":"books#volumes","totalItems":0}` → `status`
      `NOT_FOUND`, `body` idéntico, `httpStatusCode` 200, `errorMessage` `null`.
- [ ] G3 — HTTP distinto de 200: mock 503 con un cuerpo cualquiera → `status` `KO`, `body`
      idéntico al del mock, `httpStatusCode` 503, `errorMessage` `HTTP 503`.
- [ ] G4 — 200 no JSON: mock 200 con `<html>error</html>` → `status` `KO`, `body`
      `<html>error</html>`, `httpStatusCode` 200, `errorMessage`
      `Respuesta de Google no válida`.
- [ ] G5 — 200 sin `totalItems`: mock 200 con `{"kind":"books#volumes"}` → `status` `KO`,
      `body` idéntico, `httpStatusCode` 200, `errorMessage` `Respuesta de Google no válida`.
- [ ] G6 — `CalloutException`: el mock lanza `CalloutException` con mensaje
      `Read timed out` → `status` `KO`, `body` `null`, `httpStatusCode` `null`,
      `errorMessage` `Read timed out`, sin excepción hacia el test.
- [ ] G7 — Sin ISBN: con `null`, `''`, `'   '` y `' - '` → cada vez `status` `KO`, `body`
      `null`, `httpStatusCode` `null`, `errorMessage` `ISBN vacío`; el mock no recibe
      ninguna petición.
- [ ] G8 — Limpieza y URL: `' 978-84-376 0494-7 '` → una sola petición, método `GET`,
      endpoint exactamente `callout:GoogleBooks/volumes?q=isbn:9788437604947`; el endpoint
      no contiene `key` (sin distinguir mayúsculas) y la petición no lleva cabecera
      `x-goog-api-key` puesta por Apex.
- [ ] G9 — Codificación: `'abc&q=intitle:x'` → endpoint exactamente
      `callout:GoogleBooks/volumes?q=isbn:abc%26q%3Dintitle%3Ax`.

Metadata (revisión del diff):

- [ ] `LibraryManager`: solo el `classAccesses` de `GoogleBooksService`.
- [ ] `GoogleBooksService` sin SOQL, sin DML y sin ninguna clave.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing (cobertura de `GoogleBooksService` ≥ 90 %).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- External Credential, Named Credential y sus permisos (tarea 01).
- Cualquier LWC, formulario o pantalla; guardar registros; mapear los datos de Google.
- Buscar por otra cosa que no sea ISBN; validar el formato del ISBN.
- Llamadas reales a Google.
- `docs/behaviour/` (tarea 03).
