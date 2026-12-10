# Task 01 — Four reusable Global Value Sets

Branch: feat/catalog-base-objects
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create the four Global Value Sets `EditionType`, `Tag`, `Language` and `ReadingStatus` in
`force-app/` and deploy them to `biblioteca`, with exactly the values, order and defaults
below.

## Context (spec slice)

The library's future objects `Book__c` and `Edition__c` will reuse four picklist value
lists. They are defined now, without the objects that will use them.

- Each of the four lists is a **Global Value Set** (owner-imposed). Consequences accepted
  by the owner: a field using it only accepts the listed values (restricted); values are
  maintained in one place and changes propagate to every field that uses the set.
- Global Value Set API names and labels (owner-confirmed):

  | List           | API name        | Label             |
  | -------------- | --------------- | ----------------- |
  | Edition type   | `EditionType`   | Tipo de edición   |
  | Tag            | `Tag`           | Etiqueta          |
  | Language       | `Language`      | Idioma            |
  | Reading status | `ReadingStatus` | Estado de lectura |

- Value naming rule (owner-confirmed): value API name in English, PascalCase, no spaces,
  no accents; value label in Spanish with correct accents, in Title Case. The tables below
  already apply it — copy them exactly, do not re-derive or "fix" anything.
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

- `EditionType` values, in this order; **no default value**:

  | API name        | Label           |
  | --------------- | --------------- |
  | `Hardcover`     | Tapa Dura       |
  | `Cartone`       | Cartoné         |
  | `Pocket`        | Bolsillo        |
  | `DeluxeEdition` | Edición de Lujo |
  | `Ebook`         | Digital         |

- `Tag` values: 117 values, in **exactly the order of this table** (alphabetical by label,
  accents ignored). **No default value.**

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

## Work order

1. `force-app/` contains no Global Value Sets today (verify: `force-app/main/default/globalValueSets/`
   must not exist or be empty). If any exists, stop and ask the owner.
2. There is no `sf` generator for Global Value Sets. Per the owner's Phase 2 decision,
   write each one by hand as
   `force-app/main/default/globalValueSets/<ApiName>.globalValueSet-meta.xml` (four files:
   `EditionType`, `Tag`, `Language`, `ReadingStatus`), each containing:
   - `<masterLabel>` = the Spanish label from the first table.
   - `<sorted>false</sorted>` (order is the listed order, not alphabetical by Salesforce).
   - One `<customValue>` per value, in table order, with `<fullName>` = API name,
     `<label>` = Spanish label, `<default>true</default>` only on `Language.Spanish` and
     `ReadingStatus.Pending`, `<default>false</default>` on every other value.
   - No `<description>` elements.
3. Save the files as UTF-8 so accents survive (Español, Cartoné, Edición de Lujo, …).
4. Deploy only these four files:
   `sf project deploy start --source-dir force-app/main/default/globalValueSets --target-org biblioteca`
   (announce it and get owner approval before running).
5. Verify in the org: retrieve the four sets into the session scratchpad
   (`sf project retrieve start --metadata GlobalValueSet:EditionType GlobalValueSet:Tag GlobalValueSet:Language GlobalValueSet:ReadingStatus --target-org biblioteca --output-dir <scratchpad>/gvs`)
   and compare them with the local files (value API names, labels, order, defaults). Any
   difference is a failure.
6. No Apex is involved in this task. If `scripts/gates/run-tests.sh` fails because there are
   no Apex tests/classes to run, **stop and report it to the owner** — do not work around the
   gate and do not add Apex to make it pass.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given the deployed org, when the four sets are retrieved, then their API names and
      master labels are exactly `EditionType`/"Tipo de edición", `Tag`/"Etiqueta",
      `Language`/"Idioma", `ReadingStatus`/"Estado de lectura".
- [ ] Given the retrieved sets, then they hold exactly 5 (`EditionType`), 117 (`Tag`),
      5 (`Language`) and 3 (`ReadingStatus`) values, with API names, labels and order
      identical to the tables above (diff against local files is empty in those elements).
- [ ] Given the retrieved sets, then the only defaults are `Language.Spanish` and
      `ReadingStatus.Pending`; `EditionType` and `Tag` have no default.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. (Everything is machine-checkable by retrieve + diff.)

## Out of scope for this task

- Any object or field that uses these sets (`Book__c`, `Edition__c` and their fields).
- Objects `Collection__c`, `Saga__c`, `Universe__c`, tabs, layouts, permission set (tasks 02–04).
- Any value not listed above; merging or renaming tags.
