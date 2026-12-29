# Task 01 — Portada de Open Library al buscar un ISBN

Branch: feat/open-library-covers
Depends on: none
Next: 02

## Objective

Cuando Google Books encuentra el libro sin portada, «Nuevo libro» y «Nueva edición» la
rellenan con la de Open Library.

## Context

- Contrato de Open Library:
  - `GET https://openlibrary.org/api/books?bibkeys=ISBN:<ISBN>&format=json&jscmd=data`, sin
    clave. La URL base vive solo en la Named Credential; el Apex no escribe el host.
  - La respuesta es un objeto con la clave `ISBN:<ISBN>`. La portada es su `cover.large`, tal
    como llega (`https://covers.openlibrary.org/b/id/…`). Nunca se construye una URL de
    portada a partir del ISBN.
  - Un libro sin portada llega sin `cover`; uno desconocido devuelve `{}`.
- Cada petición a Open Library tiene un límite de 5 segundos. No se puede comprobar con un
  mock: se revisa en el diff.
- «No contesta» es: la llamada falla o agota el tiempo, HTTP distinto de 200, o un cuerpo que
  no es un objeto JSON. La tarea 02 necesita distinguirlo de «contesta que no hay portada».
- El resto de datos sigue saliendo de Google. Las pantallas no cambian: ni textos, ni el
  botón, ni el aviso; tampoco dicen de dónde sale la portada ni que Open Library falló. Sin
  portada, «URL de portada» se queda como estaba: los LWC ya lo hacen con `coverUrl` null.
- Las portadas redirigen: `covers.openlibrary.org` → `archive.org` → un servidor como
  `ia801400.us.archive.org`. Por eso hacen falta tres Trusted URLs.
- Nombres decididos por el propietario:

  | Elemento                              | Nombre API                 | Etiqueta / URL                   |
  | ------------------------------------- | -------------------------- | -------------------------------- |
  | External Credential sin autenticación | `OpenLibraryApi`           | `API de Open Library`            |
  | Principal de esa credencial           | `OpenLibraryAccess`        | —                                |
  | Named Credential                      | `OpenLibrary`              | `Open Library`                   |
  | Trusted URL, solo imágenes            | `Open_Library_Covers`      | `https://covers.openlibrary.org` |
  | Trusted URL, solo imágenes            | `Internet_Archive`         | `https://archive.org`            |
  | Trusted URL, solo imágenes            | `Internet_Archive_Servers` | `https://*.archive.org`          |

## Files to read

- `force-app/main/default/externalCredentials/GoogleBooksApi.externalCredential-meta.xml` — modelo.
- `force-app/main/default/namedCredentials/GoogleBooks.namedCredential-meta.xml` — modelo.
- `force-app/main/default/cspTrustedSites/Google_Books.cspTrustedSite-meta.xml` — modelo.
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia.
- `force-app/main/default/classes/GoogleBooksService.cls` y su `-meta.xml` — modelo del servicio.
- `force-app/main/default/classes/GoogleBooksServiceTest.cls` — modelo de tests con mock.
- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — `test-writer` le añade tests.

## Work order

Orden: metadata → stub → tests (`test-writer`) → implementación.

- **Metadata:** las piezas de la tabla y, en `LibraryManager`, el acceso al principal
  `OpenLibraryApi-OpenLibraryAccess`. No hay clave ni nada que configurar a mano.
- Detalle técnico que no se deduce de los modelos: el protocolo es `Custom`, sin parámetros
  de autenticación, y lleva un `NamedPrincipal` (Salesforce rechaza `NoAuthentication`).
  `UNVERIFIED`: que una llamada real funcione así; se comprueba después del deploy.
- **`OpenLibraryService`** (clase nueva, `public with sharing`), que nunca lanza:
  - `public class Result { public String coverUrl; public Boolean answered; }`
  - `public static Result findCover(String isbn)`
  - Stub: devuelve un `Result` con los dos campos a `null`.
- **`NewBookController.searchIsbn`**: C7–C10. Su firma e `IsbnResult` no cambian. Lo usan las
  dos pantallas.

### Tests — `test-writer`

- `OpenLibraryServiceTest` (nueva): C1–C6, llamando a `findCover`.
- `NewBookControllerTest` (métodos nuevos): C7–C10, con un mock que responde según el
  endpoint y guarda las peticiones.

### Existing tests to adjust

Ninguno. Los tests de `searchIsbn` sin portada hacen ahora una segunda llamada, que su mock
contesta con el JSON de Google: cuenta como «sin portada» y su resultado no cambia.

### Expected red

Fallan en su aserción C1–C6 y C8. Pasan ya, como guardas negativas:

- C7 y C10: hoy no se llama a Open Library.
- C9: hoy la portada ya queda a `null`; detecta que un fallo de Open Library tire la búsqueda.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — ISBN `9788401462238` y respuesta 200 con
      `{"ISBN:9788401462238":{"cover":{"large":"https://covers.openlibrary.org/b/id/1046541-L.jpg"}}}`:
      `coverUrl` es esa URL y `answered` true. Hay una sola petición, `GET`, a
      `callout:OpenLibrary/api/books?bibkeys=ISBN:9788401462238&format=json&jscmd=data`.
- [ ] C2 — 200 con el libro sin `cover`: `coverUrl` null, `answered` true.
- [ ] C3 — 200 con `{}`: `coverUrl` null, `answered` true.
- [ ] C4 — HTTP 503: `coverUrl` null, `answered` false.
- [ ] C5 — La llamada lanza `CalloutException`: `coverUrl` null, `answered` false, sin
      excepción hacia quien llama.
- [ ] C6 — 200 con `<html>error</html>`: `coverUrl` null, `answered` false.
- [ ] C7 — `searchIsbn`, Google con portada: `coverUrl` es la de Google y la única petición
      es a Google.
- [ ] C8 — `searchIsbn` con `978-84-01-46223-8`, Google con título y páginas y sin portada, y
      Open Library con ella: `status` `FOUND`, título y páginas de Google y `coverUrl` la de
      Open Library, preguntada con `ISBN:9788401462238`.
- [ ] C9 — `searchIsbn`, Google sin portada y Open Library con HTTP 503: `status` `FOUND`,
      los datos de Google y `coverUrl` null.
- [ ] C10 — `searchIsbn`, Google responde `totalItems` 0 en una búsqueda y HTTP 503 en otra:
      `NOT_FOUND` y `KO`, y Open Library no recibe ninguna petición.
- [ ] Diff: límite de 5 segundos en la petición; el host de Open Library no aparece en Apex.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Los LWC `isbnLookup`, `editionFields`, `newBook` y `newEdition`.
- El botón «Buscar portadas» (02) y el script (03).
- Triggers y guardado de ediciones.
