# Spec — 001 feat/catalog-base-objects

Status: In progress

## Goal (the destination)

Lay the first, dependency-free layer of the library's data catalog in the `biblioteca` org:
the picklist value lists that future objects (`Book__c`, `Edition__c`) will reuse, and the
three standalone grouping objects — Collection (editorial series), Saga and Universe — with
a required, unique name, plus the optional link from Saga to Universe that prevents
deleting a Universe that still has Sagas.

## In scope

- Four reusable picklist value lists, defined now without the objects that will use them:
  - Edition type ("Tipo de edición") — for a future required field on `Edition__c`.
  - Tag ("Etiqueta") — for a future optional multi-select field on `Book__c`.
  - Language ("Idioma") — for a future required field on `Edition__c`.
  - Reading status ("Estado de lectura") — for a future field on `Book__c`.
- Object `Collection__c` — label "Colección" (an editorial series, e.g. "Clásicos del
  Pensamiento"). Name required and unique.
- Object `Saga__c` — label "Saga". Name required and unique.
- Object `Universe__c` — label "Universo". Name required and unique.
- Optional lookup from `Saga__c` to `Universe__c`; a Universe that has at least one Saga
  cannot be deleted (custom Spanish message).
- One tab per object, a standard page layout per object, and a permission set granting
  access to the three objects and their fields, assigned to the owner's user.

## Out of scope

<!-- Explicit non-goals, so the plan cannot drift into building them. -->

- Objects `Book__c` and `Edition__c` and the fields that will use the value lists (only the
  value lists are created now).
- Automatic cleanup ("autolimpieza") — to be done later in Apex.
- Text normalization of names, beyond removing leading/trailing spaces (comparison rules
  for uniqueness are in scope, see Requirements).
- Any other object, and any field not listed in this spec.
- The future fields on `Book__c` / `Edition__c` that will use the value sets.
- A custom Lightning app ("Biblioteca") — deferred until `Book__c` / `Edition__c` exist.
- Reorganising / merging the owner's tags.

## Requirements — observable behaviour

### Reusable picklist value lists

- Each of the four lists is a Global Value Set (owner-imposed). Consequences accepted by
  the owner: a field using it only accepts the listed values (restricted — no ad-hoc
  values from records or data loads); values are maintained in one place and changes
  propagate to every field that uses the set.
- Global Value Set API names and labels (owner-confirmed):

  | List           | API name        | Label             |
  | -------------- | --------------- | ----------------- |
  | Edition type   | `EditionType`   | Tipo de edición   |
  | Tag            | `Tag`           | Etiqueta          |
  | Language       | `Language`      | Idioma            |
  | Reading status | `ReadingStatus` | Estado de lectura |

- Intended use of each set (recorded for the future feature, NOT built now):
  `EditionType` → required field on `Edition__c`; `Tag` → optional multi-select
  on `Book__c`; `Language` → required multi-select on `Edition__c` (bilingual editions
  exist); `ReadingStatus` → field on `Book__c`.
- The API names of the future fields on `Book__c` / `Edition__c` that use these sets are
  NOT decided here; they belong to the feature that creates those objects.
- Value naming rule (owner-confirmed, applies to every value of every set): value API name
  in English, PascalCase, no spaces, no accents; value label in Spanish, with correct
  accents, in Title Case: every word capitalised except articles, prepositions and
  conjunctions after the first word (e.g. "Siglo de Oro", "Edición de Lujo"); Roman
  numerals in upper case ("Siglo XX").
- `Language` values, in this order; `Spanish` is the default value:

  | API name     | Label     |
  | ------------ | --------- |
  | `Spanish`    | Español   |
  | `English`    | Inglés    |
  | `French`     | Francés   |
  | `Latin`      | Latín     |
  | `Portuguese` | Portugués |

- `ReadingStatus` values, in this order; `Pending` is the default value:

  | API name     | Label       |
  | ------------ | ----------- |
  | `Read`       | Leído       |
  | `InProgress` | En Progreso |
  | `Pending`    | Pendiente   |

- `EditionType` values, in this order; no default value (the future field is required and
  must be chosen deliberately):

  | API name        | Label           |
  | --------------- | --------------- |
  | `Hardcover`     | Tapa Dura       |
  | `Cartone`       | Cartoné         |
  | `Pocket`        | Bolsillo        |
  | `DeluxeEdition` | Edición de Lujo |
  | `Ebook`         | Digital         |

  "Bolsillo" is the owner's single soft-cover value (it covers what publishers call
  "rústica"); there are no separate "Rústica" values. No audiobook value.

- `Tag` values: the owner's 117 existing tags, all of them, none merged or dropped (1:1
  with the owner's current catalogue to ease a later migration). Ordered alphabetically by
  label (accents ignored when sorting). Labels normalised from the owner's list: Title
  Case, spelling fixed ("paródia" → Parodia, "africa" → África, "comic" → Cómic,
  "post-apocalíptico" → Postapocalíptico, "no-ficción" → No Ficción), "wwi"/"wwii" →
  Primera/Segunda Guerra Mundial, "unv.historia" → Universidad Historia (the owner's
  university History degree books). No default value.

  | Label                  | API name               |
  | ---------------------- | ---------------------- |
  | Actual                 | `CurrentAffairs`       |
  | África                 | `Africa`               |
  | Antigua Roma           | `AncientRome`          |
  | Antiguo Egipto         | `AncientEgypt`         |
  | Antología              | `Anthology`            |
  | Apocalíptico           | `Apocalyptic`          |
  | Arabia                 | `Arabia`               |
  | Arte                   | `Art`                  |
  | Artículos de Prensa    | `PressArticles`        |
  | Atlas                  | `Atlas`                |
  | Aventuras              | `Adventure`            |
  | Bélica                 | `War`                  |
  | Biografía              | `Biography`            |
  | Canciones              | `Songs`                |
  | Ciclo Artúrico         | `ArthurianCycle`       |
  | Ciencia Ficción        | `ScienceFiction`       |
  | Cine                   | `Film`                 |
  | Civilizaciones         | `Civilizations`        |
  | Clásicos               | `Classics`             |
  | Cocina                 | `Cooking`              |
  | Cómic                  | `Comic`                |
  | Cómic Americano        | `AmericanComic`        |
  | Cómic Europeo          | `EuropeanComic`        |
  | Compilación            | `Compilation`          |
  | Contemporáneo          | `Contemporary`         |
  | Crimen                 | `Crime`                |
  | Cuentos                | `Tales`                |
  | Curiosidades           | `Curiosities`          |
  | Deporte                | `Sport`                |
  | Diarios                | `Diaries`              |
  | Diccionario            | `Dictionary`           |
  | Distopía               | `Dystopia`             |
  | Drama                  | `Drama`                |
  | Economía               | `Economics`            |
  | Edad Media             | `MiddleAges`           |
  | Edad Moderna           | `EarlyModernAge`       |
  | Ensayo                 | `Essay`                |
  | Ensayo Económico       | `EconomicEssay`        |
  | Ensayo Histórico       | `HistoricalEssay`      |
  | Ensayo Político        | `PoliticalEssay`       |
  | Ensayo Social          | `SocialEssay`          |
  | Erótico                | `Erotic`               |
  | Escalada               | `Climbing`             |
  | Fábulas                | `Fables`               |
  | Fantasía               | `Fantasy`              |
  | Fantasía Épica         | `EpicFantasy`          |
  | Ficción                | `Fiction`              |
  | Filosofía              | `Philosophy`           |
  | Gótico                 | `Gothic`               |
  | Grecia Clásica         | `ClassicalGreece`      |
  | Guerra Civil Española  | `SpanishCivilWar`      |
  | Guía                   | `Guide`                |
  | Guía de Lectura        | `ReadingGuide`         |
  | Historia Antigua       | `AncientHistory`       |
  | Historia Contemporánea | `ContemporaryHistory`  |
  | Holocausto             | `Holocaust`            |
  | Horror                 | `Horror`               |
  | Humor                  | `Humor`                |
  | India                  | `India`                |
  | Infantil               | `Children`             |
  | Investigación          | `Research`             |
  | Japón                  | `Japan`                |
  | Latinoamérica          | `LatinAmerica`         |
  | Leyendas               | `Legends`              |
  | Libro de Fotografías   | `PhotoBook`            |
  | Literatura             | `Literature`           |
  | Manual de Estudio      | `StudyManual`          |
  | Manuales               | `Manuals`              |
  | Manuales Software      | `SoftwareManuals`      |
  | Memorias               | `Memoirs`              |
  | Mesopotamia            | `Mesopotamia`          |
  | Misterio               | `Mystery`              |
  | Mitología              | `Mythology`            |
  | Mitología Ficticia     | `FictionalMythology`   |
  | Música                 | `Music`                |
  | Músicos                | `Musicians`            |
  | Narrativa              | `Narrative`            |
  | Naval                  | `Naval`                |
  | No Ficción             | `NonFiction`           |
  | Novela                 | `Novel`                |
  | Novela Gráfica         | `GraphicNovel`         |
  | Novela Histórica       | `HistoricalNovel`      |
  | Novela Negra           | `NoirNovel`            |
  | Obra Clásica           | `ClassicWork`          |
  | Obra Medieval          | `MedievalWork`         |
  | Parodia                | `Parody`               |
  | Periodismo             | `Journalism`           |
  | Piratas                | `Pirates`              |
  | Poesía                 | `Poetry`               |
  | Política               | `Politics`             |
  | Postapocalíptico       | `PostApocalyptic`      |
  | Prehistoria            | `Prehistory`           |
  | Primera Guerra Mundial | `WorldWarI`            |
  | Protohistoria Europea  | `EuropeanProtohistory` |
  | Realismo Mágico        | `MagicalRealism`       |
  | Referencia             | `Reference`            |
  | Relatos Breves         | `ShortStories`         |
  | Religión               | `Religion`             |
  | Revistas               | `Magazines`            |
  | Revolución Francesa    | `FrenchRevolution`     |
  | Romance                | `Romance`              |
  | Rusia                  | `Russia`               |
  | Saber                  | `Knowledge`            |
  | Segunda Guerra Mundial | `WorldWarII`           |
  | Siglo de Oro           | `SpanishGoldenAge`     |
  | Siglo XIX              | `NineteenthCentury`    |
  | Siglo XX               | `TwentiethCentury`     |
  | Sociología             | `Sociology`            |
  | Sonido                 | `Sound`                |
  | Surrealismo            | `Surrealism`           |
  | Suspense               | `Suspense`             |
  | Teatro                 | `Theatre`              |
  | Teoría                 | `Theory`               |
  | Thriller               | `Thriller`             |
  | Universidad Historia   | `UniversityHistory`    |
  | Viajes                 | `Travel`               |
  | Western                | `Western`              |

### Collection, Saga, Universe

- Labels (owner-confirmed):

  | API name        | Singular  | Plural      | Gender    | Name field label |
  | --------------- | --------- | ----------- | --------- | ---------------- |
  | `Collection__c` | Colección | Colecciones | feminine  | Nombre           |
  | `Saga__c`       | Saga      | Sagas       | feminine  | Nombre           |
  | `Universe__c`   | Universo  | Universos   | masculine | Nombre           |

- No custom fields other than those listed in this spec: Collection and Universe have only
  their name; Saga has its name plus `Universe__c`.
- The name is the standard record name: free text typed by the user, up to 80 characters
  (not auto-number).
- A record cannot be saved without a name.
- A record cannot be saved with a name already used by another record of the **same**
  object. Uniqueness is per object: a Collection and a Saga may share a name.
- Duplicate comparison ignores upper/lower case AND accents: "Clásicos del Pensamiento",
  "clasicos del pensamiento" and "CLÁSICOS DEL PENSAMIENTO" are the same name. The name is
  stored as typed except that leading/trailing spaces are removed (no other normalization
  of the stored value).
- Leading/trailing spaces are ignored: " Saga X " and "Saga X" are the same name.
  Inner spaces DO count (owner accepts this): "Saga X" (two spaces) and "Saga X" are
  different names.
- Checked on create and on rename, both from the UI and from data loads/API. If a single
  load contains two records with the same name (per the comparison above), the first is
  saved and the later one is rejected.
- Error message, shown on the Name field:
  - Collection: "Ya existe una colección con ese nombre."
  - Saga: "Ya existe una saga con ese nombre."
  - Universe: "Ya existe un universo con ese nombre."

### Saga → Universe

- `Saga__c` has the field `Universe__c`, label "Universo", a lookup to `Universe__c`.
  Optional: a Saga may have no Universe.
- On a Universe record, its Sagas appear in a related list labelled "Sagas" (relationship
  name `Sagas`).
- Deleting a Universe that has at least one Saga is blocked, from the UI and from
  data loads/API. The owner sees a clear, custom message in Spanish (NOT Salesforce's
  standard technical message). Exact text (no count of sagas): "No se puede borrar este
  universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo
  antes de borrarlo."
- Deleting a Universe with no Sagas is allowed.

### UI and access

- Tabs: one per object, labelled with the plural ("Colecciones", "Sagas", "Universos"),
  reachable from the App Launcher. No custom app.
- Tab icons (owner-verified in the org), each taken from Salesforce's standard custom-tab
  icon set: Collection → `Custom55: Books`; Saga → `Custom8: Diamond` (owner's choice,
  replacing the earlier `Custom67: Gears`; the standard set has no chain-links icon);
  Universe → `Custom68: Globe`.
- Page layouts: the standard single layout per object. Collection and Universe show
  "Nombre"; Saga shows "Nombre" and "Universo"; Universe shows the "Sagas" related list.
- Permission set: API name `LibraryManager`, label "Gestor de Biblioteca". Grants read,
  create, edit and delete on `Collection__c`, `Saga__c`, `Universe__c`, read/edit on every
  custom field of them, and visibility of the three tabs. It will be extended by future
  features. It is assigned to the owner's user in `biblioteca` with `sf` (the assignment
  is not metadata).

## Constraints

- API names in English, labels in Spanish.
- Object API names fixed by the owner: `Collection__c`, `Saga__c`, `Universe__c`.
- Everything as metadata in `force-app/`; `force-app/` is empty today (nothing to reuse).
- Global Value Sets are the owner-imposed mechanism for the four value lists.
- All user-facing messages are in Spanish, clear and non-technical (no API names).

## Acceptance (feature-level)

- The four Global Value Sets exist in `biblioteca` with exactly the API names, labels,
  values, order and defaults in this spec (5 Language, 3 ReadingStatus, 5 EditionType,
  117 Tag).
- Creating a Collection/Saga/Universe without a name fails.
- Creating or renaming a record to a name that matches an existing one of the same object
  (ignoring case, accents and leading/trailing spaces) fails with the object's exact
  message; the same name in a different object succeeds; a name differing only in inner
  spaces succeeds. In a single multi-record load with two matching names, the first is
  saved and the later one rejected.
- A name saved with leading/trailing spaces is stored without them.
- A Saga can be saved with or without a Universe.
- Deleting a Universe with Sagas fails with the exact custom message; deleting one without
  Sagas succeeds.
- Tabs, icons, page layouts, the "Sagas" related list and the labels look as specified in
  the org. (owner-verified)
- The `LibraryManager` permission set is assigned to the owner and gives full access to
  the three objects. (owner-verified)

## Open questions
