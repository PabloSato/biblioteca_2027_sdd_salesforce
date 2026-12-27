# Task 01 — google-books-credentials

Branch: feat/google-books-isbn-lookup
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Dejar en el org, como metadata, la External Credential `GoogleBooksApi`, la Named Credential
`GoogleBooks` y los permisos de `LibraryManager` para usarlas. La tarea termina `On review`
hasta que el dueño ponga la clave de la API a mano.

## Context (spec slice)

Copiado del spec (`020-spec.md`). El ejecutor no necesita abrir el spec.

- Todo como metadata en `force-app/`:
  - **External Credential** que guarda la clave: protocolo de autenticación Custom, un
    principal de tipo Named Principal con la clave como parámetro de autenticación, y la
    cabecera `x-goog-api-key` definida con la fórmula `{!$Credential.GoogleBooksApi.ApiKey}`.
  - **Named Credential** de tipo Secured Endpoint que guarda la URL, enlazada a la External
    Credential, con fórmulas permitidas en las cabeceras.
  - **Permission Set `LibraryManager`**: acceso al principal `GoogleBooksKey` y lectura del
    objeto User External Credential. (El acceso a la clase `GoogleBooksService` es de la
    tarea 02.)
  - **`LibraryReader`** no recibe nada.
- La clave va en la cabecera `x-goog-api-key`, NUNCA en la URL.
- La Named Credential guarda `https://www.googleapis.com/books/v1`; el servicio (tarea 02)
  le añade `/volumes?q=isbn:<ISBN>`.
- Nombres decididos por el dueño:

  | Elemento                    | API name         | Etiqueta              |
  | --------------------------- | ---------------- | --------------------- |
  | External Credential         | `GoogleBooksApi` | `API de Google Books` |
  | Principal (Named Principal) | `GoogleBooksKey` | —                     |
  | Parámetro de autenticación  | `ApiKey`         | —                     |
  | Named Credential            | `GoogleBooks`    | `Google Books`        |

- El dueño introduce el valor de la clave a mano en el org. No va en el repo: el agente
  nunca la pide ni escribe un valor de ejemplo o de relleno.
- **Excepción manual (no puede ser metadata):** el valor de `ApiKey` en el principal
  `GoogleBooksKey` de `GoogleBooksApi`. Se registra en `020-decisions.md`. Esta tarea
  termina `On review` con la ruta exacta de Setup para el dueño; no se marca ni se empieza
  la siguiente hasta que el dueño confirme que la clave está puesta.

## Files to read

- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia.
- `force-app/main/default/cspTrustedSites/Google_Books.cspTrustedSite-meta.xml` — modelo de
  formato XML de metadata de configuración (no hay External ni Named Credential en el
  proyecto). No se toca.

## Work order

Todo lo escribe el agente principal, a mano (no hay generador `sf` no interactivo para
estos tipos). No es trabajo de `sf-admin`: no hay objetos ni campos.

### 1. External Credential `GoogleBooksApi`

- Fichero nuevo en `force-app/main/default/externalCredentials/`.
- Etiqueta `API de Google Books`, protocolo Custom.
- Un principal Named Principal `GoogleBooksKey`.
- Una cabecera de autenticación `x-goog-api-key` con valor
  `{!$Credential.GoogleBooksApi.ApiKey}`.
- Ningún valor de clave en el fichero. El parámetro `ApiKey` del principal lo crea el dueño
  con su valor (paso 4).

### 2. Named Credential `GoogleBooks`

- Fichero nuevo en `force-app/main/default/namedCredentials/`.
- Etiqueta `Google Books`, tipo Secured Endpoint, URL `https://www.googleapis.com/books/v1`,
  enlazada a `GoogleBooksApi`, llamadas habilitadas, fórmulas permitidas en cabeceras, sin
  fórmulas en el cuerpo y sin generar cabecera `Authorization`.

### 3. `LibraryManager`

- Acceso al principal `GoogleBooksKey` de `GoogleBooksApi`.
- Lectura (solo lectura) del objeto `UserExternalCredential`.
- Nada más cambia en el permission set. `LibraryReader` no se toca.

### Detalle técnico (excepción a «qué, no cómo»)

No hay ningún fichero de estos tipos en el proyecto ni en el org que sirva de modelo, así
que se dan los nombres de elementos de la Metadata API. **UNVERIFIED**: de la
documentación de la Metadata API, sin comprobar en este org; el deploy lo verifica.

| Pieza               | Elementos                                                                                                                                                                                                                                                                                                          |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| External Credential | `authenticationProtocol` = `Custom`; `label`; un `externalCredentialParameters` con `parameterType` `NamedPrincipal`, `parameterName` y `parameterGroup` `GoogleBooksKey`; otro con `parameterType` `AuthHeader`, `parameterName` `x-goog-api-key`, `parameterValue` con la fórmula.                               |
| Named Credential    | `namedCredentialType` = `SecuredEndpoint`; `allowMergeFieldsInHeader` = `true`; `allowMergeFieldsInBody` = `false`; `generateAuthorizationHeader` = `false`; `calloutStatus` = `Enabled`; `namedCredentialParameters` de tipo `Url` (la URL) y de tipo `Authentication` (`externalCredential` = `GoogleBooksApi`). |
| `LibraryManager`    | `externalCredentialPrincipalAccesses` con `externalCredentialPrincipal` = `GoogleBooksApi-GoogleBooksKey`, `enabled` = `true`; `objectPermissions` de `UserExternalCredential` con solo `allowRead` = `true`.                                                                                                      |

Si el deploy rechaza un elemento, corregir según el mensaje de error. Si la corrección
obliga a cambiar un nombre, una etiqueta o un valor de los decididos, parar y preguntar al
dueño. Cada corrección se anota en `020-decisions.md`.

### 4. Paso manual del dueño → `On review`

Tras el deploy en verde y el commit, poner `status.md` en `On review` con esta tarea como
`Current task`, anotar la excepción manual en `020-decisions.md` y dar al dueño la ruta:

Setup → Named Credentials → pestaña External Credentials → `API de Google Books` →
Principals → `GoogleBooksKey` → Edit → Authentication Parameters → Add: nombre `ApiKey`,
valor: su clave → Save.

El agente no pide la clave ni comprueba su valor. Cuando el dueño confirme que está puesta,
se marca `[x]` y `status.md` pasa a la tarea 02.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Revisión del diff: `GoogleBooksApi` y `GoogleBooks` como se describen; en
      `LibraryManager` solo el acceso al principal y la lectura de `UserExternalCredential`;
      ninguna clave ni valor de ejemplo en ningún fichero.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Paso del dueño (`On review`):**

- [ ] El dueño confirma que ha puesto `ApiKey` en el principal `GoogleBooksKey`.

No probado:

- Que Salesforce añada la cabecera `x-goog-api-key` a partir de la credencial: plataforma;
  se da por bueno con el deploy de la metadata.

## Out of scope for this task

- La clase `GoogleBooksService`, sus tests y su acceso en `LibraryManager` (tarea 02).
- El `CspTrustedSite` `Google_Books`, que ya existe y es para las portadas.
- Remote Site Settings: no hacen falta con una Named Credential.
- Cualquier llamada real a Google.
- `docs/behaviour/` (tarea 03).
