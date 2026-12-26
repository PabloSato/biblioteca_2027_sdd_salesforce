# Spec — 020 feat/google-books-isbn-lookup

Status: In progress

## Goal (the destination)

An Apex service that receives an ISBN, looks it up in the Google Books API and returns
Google's data as Google sends it, telling the caller whether the book was found, not found
or the lookup failed. It is the base that the add-book and edit-book forms will later use
to prefill their data.

## In scope

- An Apex service that looks up one ISBN in Google Books and returns the result.
- The Salesforce metadata the call needs, all of it as metadata in the repo: External
  Credential, Named Credential, and the `LibraryManager` permission set entries.
- Apex tests with `HttpCalloutMock`, written by `test-writer`.

## Out of scope

- Searching by anything other than ISBN (title, author, free text).
- Adapting, mapping or translating Google's data to the library's objects or fields.
- Saving anything: no records are created or updated.
- Any screen or LWC, including the add-book and edit-book forms that will use the service.
- The API key value: it never goes in the repo, nor as an example or placeholder.

## Requirements — observable behaviour

### Lookup

- Lookups are by ISBN only.
- The service calls `https://www.googleapis.com/books/v1/volumes?q=isbn:<ISBN>`.
- The API key travels in the `x-goog-api-key` request header, NEVER in the URL.
- Without an ISBN, Google is not called.
- Before calling, spaces and hyphens are removed from the ISBN
  (`978-84-376-0494-7` → `9788437604947`).
- "No ISBN" means: null, empty, only whitespace, or nothing left after removing spaces
  and hyphens (e.g. `" - "`).
- The ISBN format is NOT validated (no length or check-digit check): whatever remains
  after cleaning is sent to Google, which decides.
- The cleaned value is URL-encoded, so unusual characters cannot break the query nor add
  other filters to `q=`.

### Outcomes

The caller can always tell which of these happened:

- **Found** — Google answers HTTP 200 with `totalItems` > 0.
- **Not Found** — Google answers HTTP 200 with `totalItems` = 0.
- **KO** — Google answers any HTTP status other than 200, or the call itself fails
  (`CalloutException`).
- **No ISBN** — also `KO`: Google is not called, `body` and `httpStatusCode` are empty,
  and `errorMessage` is exactly `ISBN vacío`. There is no fourth status.
- **Invalid 200** — also `KO`: Google answers HTTP 200 but the body is not valid JSON or
  has no `totalItems`. `httpStatusCode` is 200 and `body` is what arrived.

### Error messages (exact)

| Case                                      | `errorMessage`                         |
| ----------------------------------------- | -------------------------------------- |
| No ISBN                                   | `ISBN vacío`                           |
| HTTP status other than 200                | `HTTP <code>`, e.g. `HTTP 503`         |
| HTTP 200, invalid JSON or no `totalItems` | `Respuesta de Google no válida`        |
| `CalloutException`                        | the exception's own message, unchanged |

### Callers

- The service can be called from Apex and from an LWC (`@AuraEnabled`, not cacheable:
  every lookup goes to Google). All four result values are visible to the LWC. No LWC
  is built in this branch.

### Result

- The service always returns one result and never throws an exception to the caller.
- The result carries:
  - `status`: exactly one of `FOUND`, `NOT_FOUND`, `KO`.
  - `body`: Google's response JSON as text, unparsed and unchanged.
    - `FOUND`: the full response, including `items[]`.
    - `NOT_FOUND`: Google's response (with `totalItems: 0`).
    - `KO`: what Google answered, if it answered; empty if the call failed with
      `CalloutException`.
  - `httpStatusCode`: the HTTP status Google returned; empty if Google did not answer.
  - `errorMessage`: only on `KO`, a text explaining the failure (for example the
    `CalloutException` message, or `HTTP 503`); empty on `FOUND` and `NOT_FOUND`.

### Returned data

- Google's data is returned without adapting it.
- The fields of interest Google returns are in `items[].volumeInfo`: `title`, `subtitle`,
  `authors[]`, `publisher`, `description`, `industryIdentifiers[]`, `pageCount`,
  `language`, `categories[]` and `imageLinks`. Any of them may be missing.

## Constraints

- Names decided by the owner (API names in English, labels in Spanish):

  | Element                     | API name                    | Label                 |
  | --------------------------- | --------------------------- | --------------------- |
  | Apex class                  | `GoogleBooksService`        | —                     |
  | Method                      | `searchByIsbn(String isbn)` | —                     |
  | Result type                 | `GoogleBooksService.Result` | —                     |
  | External Credential         | `GoogleBooksApi`            | `API de Google Books` |
  | Principal (Named Principal) | `GoogleBooksKey`            | —                     |
  | Authentication parameter    | `ApiKey`                    | —                     |
  | Named Credential            | `GoogleBooks`               | `Google Books`        |

- The header formula is `{!$Credential.GoogleBooksApi.ApiKey}`.
- The Named Credential stores `https://www.googleapis.com/books/v1`; the service appends
  `/volumes?q=isbn:<ISBN>`, so the final URL is exactly the one in Lookup.
- Everything as metadata in `force-app/`:
  - **External Credential** that stores the key: Custom authentication protocol, one
    principal of type Named Principal with the key as an authentication parameter, and
    the `x-goog-api-key` header defined with the formula above.
  - **Named Credential** of type Secured Endpoint that stores the URL, linked to the
    External Credential, with formulas allowed in headers.
  - **Permission Set `LibraryManager`**: access to the principal `GoogleBooksKey`, read
    access to the User External Credential object, and Apex class access to
    `GoogleBooksService`.
  - **`LibraryReader`** gets nothing: its license does not allow Apex class access.
- The owner enters the key value by hand in the org. It is not in the repo; the agent
  never asks for it nor writes an example value.
- **Manual exception (cannot be metadata):** the value of `ApiKey` in principal
  `GoogleBooksKey` of External Credential `GoogleBooksApi`. Recorded here and in
  `020-decisions.md`. The task that deploys the credentials ends `On review`, with the
  exact Setup path for the owner; it is not ticked nor the next task started until the
  owner confirms the key is set. Deploy and tests do not depend on the key (tests use the
  mock).
- Tests use `HttpCalloutMock` and never call Google.

## Impact on existing behaviour

Partial analysis: metadata alone does not show everything that depends on it.

- No object is created, changed or deleted, so no `docs/behaviour/` file applies. None
  documented.
- `force-app/` already has the CSP Trusted Site `Google_Books` (`https://books.google.com`,
  images only, for covers). It is not a callout endpoint and this feature does not touch
  it.

## Acceptance (feature-level)

- The `test-writer` Apex tests (with `HttpCalloutMock`) pass and cover:
  - `FOUND`, with `body` identical to the mock's response;
  - `NOT_FOUND`;
  - `KO` for an HTTP status other than 200;
  - `KO` for an invalid 200;
  - `KO` for `CalloutException`;
  - `KO` for no ISBN, with no HTTP call made;
  - cleaning of spaces and hyphens;
  - the request goes to Named Credential `GoogleBooks` at `/volumes?q=isbn:<cleaned
ISBN>`, and neither the URL nor the service carries the key.
- `GoogleBooksApi`, `GoogleBooks` and the `LibraryManager` changes deploy from
  `force-app/`, and no key is in the repo.
- The owner confirms the key is set in the org.
- Known limit: the `x-goog-api-key` header is added by Salesforce from the credential and
  cannot be checked with a mock; it is covered by the metadata deploy, not by a test.

## Open questions
