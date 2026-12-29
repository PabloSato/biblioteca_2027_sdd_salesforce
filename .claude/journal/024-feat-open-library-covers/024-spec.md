# Spec — 024 feat/open-library-covers

Status: In progress

## Goal (the destination)

When a book is looked up by ISBN and Google Books knows it but brings no cover, the cover
is taken from Open Library, so fewer books end up with the default cover. The editions
already saved without a cover can get theirs too. When Google Books does not find the book
or fails, its data are taken from Open Library as well, so fewer books are typed by hand.
Source: ticket #46, which also answers ticket #38; the data backup was added by the owner on
2026-12-29.

## In scope

- ISBN lookup in the «Nuevo libro» and «Nueva edición» screens: cover from Open Library
  when Google Books finds the book without a cover.
- The same lookup: book data and cover from Open Library when Google Books does not find the
  book or fails.
- The metadata it needs: access to `https://openlibrary.org` and permission to show its
  cover images in the org.
- A script that looks up the cover of the editions already saved without one. The ticket
  left this out of scope; the owner added it on 2026-12-29.
- A button on the book page that retries the cover of that book's editions.
- Four new book tags, «Feminismo», «IA», «Nuevas Tecnologías» and «Poema/Cantar de Gesta»
  (unrelated to the covers, added by the owner).

## Out of scope

- Completing with Open Library any data other than the cover when Google Books does find the
  book.
- Taking from Open Library anything other than the cover in the script and in the button.
- Any change to triggers or to what happens when an edition is saved or edited. The owner
  may look at it later: filling the saved editions is a one-off need.

## Requirements — observable behaviour

### ISBN lookup

- Google Books is asked first, as today. If it brings a cover, that one is used and Open
  Library is not called.
- If Google Books finds the book without a cover, Open Library is asked with the same ISBN
  and its cover fills «URL de portada», with the preview shown as today.
- When Google Books finds the book, all other data still comes from Google Books.
- If Google Books does not find the book or fails (it does not answer, or its answer is an
  error or cannot be read), Open Library is asked with the same ISBN. If it knows the book,
  the form is filled with its title, subtitle, authors, pages and cover, plus the ISBN
  searched, in the same fields and with the same rules as Google's data: what it does not
  bring leaves the field as it was, and its authors are matched to those of the library in
  the same way. It gives neither description nor language, so those fields stay as they were.
- If Open Library does not give the book either, nothing is filled in and a warning is shown.
  In «Nueva edición» the texts say «la edición» instead of «el libro»:

  | Case                                                   | Message in «Nuevo libro»                                                                        |
  | ------------------------------------------------------ | ----------------------------------------------------------------------------------------------- |
  | Both answered and neither knows the ISBN               | «Ni Google Books ni Open Library conocen este ISBN. Rellena el libro a mano.»                   |
  | Neither gives the book and at least one of them failed | «No se ha podido completar la búsqueda. Puedes intentarlo otra vez o rellenar el libro a mano.» |

- Nothing is saved until the user saves.
- When Google Books finds the book without a cover and Open Library does not know it, has no
  cover for it, fails or takes more than 5 seconds to answer, the lookup does not fail: the
  form is filled with Google's data and no cover.
- When neither brings a cover, «URL de portada» stays as it was, as today: a value already
  there (typed or from an earlier lookup) is neither emptied nor replaced.
- The form is filled in once Open Library has answered or the 5 seconds have run out;
  until then the button says «Buscando…», as today.
- When Google Books finds the book, the screen does not say that the cover came from Open
  Library, nor that Open Library failed. The button and the message of a book found stay as
  they are.
- Two texts stop naming Google, wherever the data come from:

  | Where                                                | New text                                                                                            |
  | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
  | Label of the lookup field, both screens              | «Rellenar con el ISBN»                                                                              |
  | Proposed author not in the library, in «Nuevo libro» | «Autor propuesto: «<name>», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige otro.» |

### Script for editions already saved

- It takes the editions with `Cover_URL__c` empty and `ISBN__c` filled in, asks Open Library
  for each ISBN and saves the cover it returns in `Cover_URL__c`. Google Books is not
  called.
- An edition that already has a cover is never touched. One without an ISBN is skipped. One
  whose cover Open Library does not have stays as it was.
- If one edition fails, the rest go on and are saved. It reports nothing at the end.
- It is run by hand, when the owner asks for it; nothing launches it automatically.
- On 2026-12-29 the org has 48 editions without a cover, 45 of them with an ISBN.

### Button on the book page

- It takes the editions of the book that have an ISBN and an empty `Cover_URL__c`. For each
  one it asks Google Books first, in case it has added the cover since, and then Open
  Library if Google Books brings none. It saves the first cover found.
- Editions with a cover, or without an ISBN, are not touched. Only the cover is saved: no
  other data from Google Books is used.
- Open Library is also asked when Google Books does not know the ISBN or does not answer, as
  in the forms' lookup, but only for the cover.
- The button is «Buscar portadas», at the top of the book page, next to Salesforce's own
  buttons.
- When it ends, a notice that closes by itself tells the result, because the book page
  shows no cover:

  | Case                                             | Message                                                              |
  | ------------------------------------------------ | -------------------------------------------------------------------- |
  | At least one cover found (N found of M searched) | «Portadas encontradas: N de M.»                                      |
  | None found, and every service answered           | «No se ha encontrado portada para las ediciones de este libro.»      |
  | No edition with an ISBN and without a cover      | «Este libro no tiene ediciones con ISBN y sin portada.»              |
  | None found, and some service did not answer      | «No se ha podido completar la búsqueda. Puedes intentarlo otra vez.» |

### Tags

- Four more values of `Book__c.Tags__c`, available wherever the tags are chosen. The
  existing ones stay as they are.

  | Label                 | API name                 | Position in the list                      |
  | --------------------- | ------------------------ | ----------------------------------------- |
  | Feminismo             | `Feminism`               | between «Fantasía Épica» and «Ficción»    |
  | IA                    | `ArtificialIntelligence` | between «Humor» and «India»               |
  | Nuevas Tecnologías    | `NewTechnologies`        | between «Novela Negra» and «Obra Clásica» |
  | Poema/Cantar de Gesta | `EpicPoem`               | right before «Poesía»                     |

### Open Library contract

- Request: `GET https://openlibrary.org/api/books?bibkeys=ISBN:<ISBN>&format=json&jscmd=data`,
  with no key.
- The answer is an object keyed by `ISBN:<ISBN>`. The cover is its `cover.large`, saved as
  returned (`https://covers.openlibrary.org/b/id/…`). A cover URL is never built from the
  ISBN (`/b/isbn/`): those are limited to 100 requests every 5 minutes per IP.
- The 5-second limit applies to every request to Open Library: lookup, script and button.
- A book without a cover comes without `cover`. An unknown book returns `{}`.
- The book data used are `title`, `subtitle`, `authors[].name` and `number_of_pages`. Any of
  them may be missing. Checked by the owner on 2026-12-29 with 9788401462238 and
  9780140328721: both bring title, authors, pages and cover, and neither brings subtitle,
  description or language.

## Constraints

- Everything as metadata in `force-app/`.
- Names decided by the owner:

  | Element                       | API name                   | Label / URL                      |
  | ----------------------------- | -------------------------- | -------------------------------- |
  | Apex class                    | `OpenLibraryService`       | —                                |
  | External Credential (no auth) | `OpenLibraryApi`           | `API de Open Library`            |
  | Principal of that credential  | `OpenLibraryAccess`        | —                                |
  | Named Credential              | `OpenLibrary`              | `Open Library`                   |
  | Book page action              | `Book__c.Find_Covers`      | `Buscar portadas`                |
  | LWC of the action             | `findCovers`               | —                                |
  | Its Apex controller           | `FindCoversController`     | —                                |
  | Trusted URL, images only      | `Open_Library_Covers`      | `https://covers.openlibrary.org` |
  | Trusted URL, images only      | `Internet_Archive`         | `https://archive.org`            |
  | Trusted URL, images only      | `Internet_Archive_Servers` | `https://*.archive.org`          |

- The covers redirect: `covers.openlibrary.org` → `archive.org` → a server such as
  `ia801400.us.archive.org` (checked by the owner on 2026-12-29 with cover 1046541). That
  is why the three Trusted URLs are needed.
- The Open Library host is never written in Apex: the code calls through the Named
  Credential `OpenLibrary`, whose metadata in the repo holds the URL, as for Google Books.
  The owner has nothing to set by hand.
- `LibraryManager` gets access to the principal `OpenLibraryAccess` and to
  `FindCoversController`. There is no key.

## Impact on existing behaviour

Partial analysis: metadata alone does not show everything that depends on it.

- `Edition__c` — no documented save or delete behaviour involves `Cover_URL__c`. The lookup
  saves nothing, so it triggers none of them.
- `Edition__c` — the script and the button do save editions, so what already runs on every
  edit runs too: `Name` is put in title case, `Normalized_Name__c` is recalculated and the validation
  rules are checked. None of it changes.
- `Edition__c.Cover__c` (formula) shows `Cover_URL__c`, or the default cover if it is empty
  → an Open Library cover shows there with no change to the formula.
- `Book__c` — no documented behaviour involves `Tags__c`, and the button does not save the
  book, so none is triggered.

## Acceptance (feature-level)

- Looking up 9788401462238 («Contacto») fills the form with Google's data and Open
  Library's cover.
- That cover is seen in the org, in the form and once the book is saved.
- Tests with `HttpCalloutMock`: Google with cover (Open Library not called); Google without
  cover and Open Library with it; neither has it; Open Library does not know the book; Open
  Library fails; Google does not find the book or fails and Open Library gives its data;
  neither gives the book, both answering or with one of them failing.
- After running the script, every edition that had an ISBN and no cover, and whose cover
  Open Library has, shows it.
- «Buscar portadas» on a book saves the missing covers of its editions, from Google Books or
  Open Library, and shows the message of each case above.
- «Feminismo», «IA», «Nuevas Tecnologías» and «Poema/Cantar de Gesta» can be chosen as tags
  of a book.

## Open questions

None.
