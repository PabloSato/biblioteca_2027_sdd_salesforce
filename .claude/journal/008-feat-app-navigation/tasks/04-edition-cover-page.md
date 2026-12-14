# Task 04 — «Portada» (`Edition__c.Cover__c`) and record page of Edición (`Edition_Record_Page`), org default

Branch: feat/app-navigation
Depends on: none
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Add the formula field `Cover__c` («Portada») to `Edition__c` and create the Dynamic Forms
record page `Edition_Record_Page` («Página de Edición»), with «Portada» on top, as the org
default record page for desktop and phone.

## Context (spec slice)

- New field `Cover__c` (API name decided by the owner), label «Portada», description
  «Imagen de la portada: la URL de portada o, si está vacía, la portada por defecto.»: text
  formula with IMAGE() that shows the image at the URL in `Cover_URL__c` or, if it is
  empty, the static resource `Default_Cover` (path `/resource/Default_Cover`). Fixed size:
  200 px high × 130 px wide. Read-only entry in `LibraryManager`.
- Owner decision (Phase 2): the IMAGE() alternative text is the fixed text «Portada».
- Lightning record page, default page of the object **for the whole org** (owner decision),
  with «Portada» on top, the rest of the fields and its related lists.
- Owner decision (Phase 2): API name `Edition_Record_Page`, label «Página de Edición»;
  default on desktop AND phone.
- Layout (owner decision):
  - Top, full width: the standard record header panel.
  - Main column, top to bottom:
    - a section without a title holding only `Cover__c` («Portada»), with its label;
    - the section «Información», one column, with the same fields and order as the
      Edición page layout: `Name` (required), `ISBN__c`, `Pages__c` (required),
      `Edition_Type__c` (required), `Languages__c`, `Cover_URL__c`, `Collection__c`,
      `Collection_Number__c`.
  - Right column: the two related lists, stacked and without tabs, in this order:
    `Book_Edition__c`, `Copy__c`.
  - No system fields on the page.
- `Cover__c` is NOT added to the Edición page layout (the org page replaces it).
- Each related list shows the same columns as in the page layout (owner decision): the
  single related list component takes its columns from the layout, which is not changed.
- Child relationship names (from `force-app/`): `Book_Edition__c.Edition__c` →
  `Book_Editions__r`; `Copy__c.Edition__c` → `Copies__r`.
- Existing: static resource `Default_Cover` (`image/png`, cache `Public`) in
  `force-app/main/default/staticresources/`.
- Impact (spec): no documented `Edition__c` behaviour involves «Portada» (read-only formula,
  plays no part on save).
- Constraints: everything as metadata in git; the org has no source tracking. No
  `On review` in this branch. Lightning caches pages (hard reload if anyone looks).
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes the field and
  its permission (field generator is interactive: hand-written XML at the standard path,
  validated by deploy — owner decision).
- There is no non-interactive `sf` generator for FlexiPages → the main agent hand-writes
  it. Editing `Edition__c.object-meta.xml` triggers the `custom-object-metadata` skill:
  follow it.
- An optional field the page reads needs its `LibraryManager` field permission in the same
  deploy (already part of the sf-admin assignment).
- Platform fact (re-plan 2026-12-14, task 03): no region of a new FlexiPage may carry
  `<mode>`; `Replace` is rejected («specifies mode 'REPLACE' but a parent region enabling
  that mode doesn't exist»). If a visibility rule is ever needed on a lookup, it cannot use
  the lookup itself (`EQUAL`/`NE` rejected on reference fields) — not the case here: this
  page has no visibility rules.
- Retrieve-to-verify: use `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`), and never copy retrieved files into the project.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

No Apex and no tests (a formula field is not Apex; no task here for `test-writer`).

### 1. Field and permission — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create one custom field on `Edition__c` and its permission in `LibraryManager`. Nothing
> else: no layouts, no other fields, no validation rules.
>
> 1. `force-app/main/default/objects/Edition__c/fields/Cover__c.field-meta.xml`, with
>    exactly these elements, in this order, following the style of
>    `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`:
>    - `fullName` `Cover__c`
>    - `description` `Imagen de la portada: la URL de portada o, si está vacía, la portada por defecto.`
>    - `externalId` `false`
>    - `formula` (XML-escaped like the model file):
>      `IMAGE(IF(ISBLANK(Cover_URL__c), "/resource/Default_Cover", Cover_URL__c), "Portada", 200, 130)`
>    - `formulaTreatBlanksAs` `BlankAsBlank`
>    - `label` `Portada`
>    - `required` `false`
>    - `trackTrending` `false`
>    - `type` `Text`
>    - `unique` `false`
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
>    `fieldPermissions` block with `editable` `false`, `field` `Edition__c.Cover__c`,
>    `readable` `true`, placed right after the block for `Edition__c.Cover_URL__c` (before
>    `Edition__c.ISBN__c`). Nothing else in the file changes.
>
> Do not touch `Edition__c-Edition Layout`. Do not deploy.

### 2. Record page — main agent

Create `force-app/main/default/flexipages/Edition_Record_Page.flexipage-meta.xml` with the
same structure, element names and property values as the model below. Template
`flexipage:recordHomeTemplateDesktop` (regions `header`, `main`, `sidebar` = «Header and
Right Sidebar»).

Field behaviour (`uiBehavior`): `readonly` for `Cover__c`; `required` for `Name`,
`Pages__c` and `Edition_Type__c`; `none` for `ISBN__c`, `Languages__c`, `Cover_URL__c`,
`Collection__c`, `Collection_Number__c`. No `visibilityRule` anywhere.

Exact content, in this order of `flexiPageRegions`:

1. Facet `Facet-edition-cover-column` (`type` Facet, no `mode`): one `fieldInstance`
   `Record.Cover__c`, `uiBehavior` `readonly`, identifier `RecordCover_cField`.
2. Facet `Facet-edition-cover-columns`: one `componentInstance` `flexipage:column`,
   identifier `flexipage_column_edition_cover`, property `body` =
   `Facet-edition-cover-column`.
3. Facet `Facet-edition-info-column`: eight `fieldInstance`, in this order, identifier
   `Record<FieldApiName with __c written _c>Field`:
   `Record.Name` (required, `RecordNameField`), `Record.ISBN__c` (none,
   `RecordISBN_cField`), `Record.Pages__c` (required, `RecordPages_cField`),
   `Record.Edition_Type__c` (required, `RecordEdition_Type_cField`),
   `Record.Languages__c` (none, `RecordLanguages_cField`), `Record.Cover_URL__c` (none,
   `RecordCover_URL_cField`), `Record.Collection__c` (none, `RecordCollection_cField`),
   `Record.Collection_Number__c` (none, `RecordCollection_Number_cField`).
4. Facet `Facet-edition-info-columns`: one `componentInstance` `flexipage:column`,
   identifier `flexipage_column_edition_info`, property `body` =
   `Facet-edition-info-column`.
5. Region `header` (`type` Region): `force:highlightsPanel`, identifier
   `force_highlightsPanel`, properties `collapsed` `false`, `numVisibleActions` `3`.
6. Region `main`, two `flexipage:fieldSection`, in this order:
   - identifier `flexipage_fieldSection_edition_cover`, properties `columns` =
     `Facet-edition-cover-columns`, `horizontalAlignment` `false`, and **no `label`
     property** (section without a title);
   - identifier `flexipage_fieldSection_edition_info`, properties `columns` =
     `Facet-edition-info-columns`, `horizontalAlignment` `false`, `label` `Información`.
7. Region `sidebar`, two `force:relatedListSingleContainer`, in this order, each with the
   properties `parentFieldApiName` `Edition__c.Id`, `relatedListApiName` (below),
   `relatedListComponentOverride` `NONE`, `rowsToDisplay` `10`, `showActionBar` `true`:
   - identifier `relatedList_Book_Editions`, `relatedListApiName` `Book_Editions__r`;
   - identifier `relatedList_Copies`, `relatedListApiName` `Copies__r`.

Then `masterLabel` `Página de Edición`, `sobjectType` `Edition__c`, `template` → `name`
`flexipage:recordHomeTemplateDesktop`, `type` `RecordPage`. No comments in the file.

XML shapes to follow (fragments; `<!-- … -->` marks where the rest of items 1–7 goes —
the final file has no comments). Root:
`<?xml version="1.0" encoding="UTF-8" ?>` +
`<FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">`, 4-space indentation.

```xml
<flexiPageRegions>
    <itemInstances>
        <fieldInstance>
            <fieldInstanceProperties>
                <name>uiBehavior</name>
                <value>readonly</value>
            </fieldInstanceProperties>
            <fieldItem>Record.Cover__c</fieldItem>
            <identifier>RecordCover_cField</identifier>
        </fieldInstance>
    </itemInstances>
    <name>Facet-edition-cover-column</name>
    <type>Facet</type>
</flexiPageRegions>
<flexiPageRegions>
    <itemInstances>
        <componentInstance>
            <componentInstanceProperties>
                <name>body</name>
                <value>Facet-edition-cover-column</value>
            </componentInstanceProperties>
            <componentName>flexipage:column</componentName>
            <identifier>flexipage_column_edition_cover</identifier>
        </componentInstance>
    </itemInstances>
    <name>Facet-edition-cover-columns</name>
    <type>Facet</type>
</flexiPageRegions>
<!-- … -->
<flexiPageRegions>
    <itemInstances>
        <componentInstance>
            <componentInstanceProperties>
                <name>columns</name>
                <value>Facet-edition-cover-columns</value>
            </componentInstanceProperties>
            <componentInstanceProperties>
                <name>horizontalAlignment</name>
                <value>false</value>
            </componentInstanceProperties>
            <componentName>flexipage:fieldSection</componentName>
            <identifier>flexipage_fieldSection_edition_cover</identifier>
        </componentInstance>
    </itemInstances>
    <!-- second fieldSection with label Información -->
    <name>main</name>
    <type>Region</type>
</flexiPageRegions>
<flexiPageRegions>
    <itemInstances>
        <componentInstance>
            <componentInstanceProperties>
                <name>collapsed</name>
                <value>false</value>
            </componentInstanceProperties>
            <componentInstanceProperties>
                <name>numVisibleActions</name>
                <value>3</value>
            </componentInstanceProperties>
            <componentName>force:highlightsPanel</componentName>
            <identifier>force_highlightsPanel</identifier>
        </componentInstance>
    </itemInstances>
    <name>header</name>
    <type>Region</type>
</flexiPageRegions>
<!-- one related list item inside the sidebar region (item 7): -->
<itemInstances>
    <componentInstance>
        <componentInstanceProperties>
            <name>parentFieldApiName</name>
            <value>Edition__c.Id</value>
        </componentInstanceProperties>
        <componentInstanceProperties>
            <name>relatedListApiName</name>
            <value>Book_Editions__r</value>
        </componentInstanceProperties>
        <componentInstanceProperties>
            <name>relatedListComponentOverride</name>
            <value>NONE</value>
        </componentInstanceProperties>
        <componentInstanceProperties>
            <name>rowsToDisplay</name>
            <value>10</value>
        </componentInstanceProperties>
        <componentInstanceProperties>
            <name>showActionBar</name>
            <value>true</value>
        </componentInstanceProperties>
        <componentName>force:relatedListSingleContainer</componentName>
        <identifier>relatedList_Book_Editions</identifier>
    </componentInstance>
</itemInstances>
<!-- … after the last region: -->
<masterLabel>Página de Edición</masterLabel>
<sobjectType>Edition__c</sobjectType>
<template>
    <name>flexipage:recordHomeTemplateDesktop</name>
</template>
<type>RecordPage</type>
```

Field order inside a `fieldInstance`: `fieldInstanceProperties`, `fieldItem`,
`identifier`. Inside a `componentInstance`: `componentInstanceProperties` (alphabetical by
`name`), `componentName`, `identifier`. Inside a region: `itemInstances`, `name`,
`type`.

### 3. Org default

In `force-app/main/default/objects/Edition__c/Edition__c.object-meta.xml`, add as the first
children of `<CustomObject>` (before `<deploymentStatus>`), and change nothing else:

```xml
<actionOverrides>
    <actionName>View</actionName>
    <content>Edition_Record_Page</content>
    <formFactor>Large</formFactor>
    <skipRecordTypeSelect>false</skipRecordTypeSelect>
    <type>Flexipage</type>
</actionOverrides>
<actionOverrides>
    <actionName>View</actionName>
    <content>Edition_Record_Page</content>
    <formFactor>Small</formFactor>
    <skipRecordTypeSelect>false</skipRecordTypeSelect>
    <type>Flexipage</type>
</actionOverrides>
```

### 4. Gates

`scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh` — both green. If
`run-tests.sh` fails on the field, the FlexiPage or the object (validation, not tests),
treat it like a deploy rejection (step 5).

### 5. Deploy

Owner approves: `sf project deploy start --source-dir force-app --target-org biblioteca`

If the platform rejects anything (the formula, the section without `label`, a property, the
template on the `Small` form factor), STOP and report the full error to the owner. Do not
change the formula, structure, template, components or labels on your own: each one is an
owner decision.

### 6. Verify in the org

Retrieve into the scratchpad and compare:

- `sf project retrieve start --metadata CustomField:Edition__c.Cover__c --target-org biblioteca --target-metadata-dir <scratchpad>/008-04-field --unzip`
  → formula, label, description, type as in step 1.
- `sf project retrieve start --metadata FlexiPage:Edition_Record_Page --target-org biblioteca --target-metadata-dir <scratchpad>/008-04-page --unzip`
  → regions, fields, `uiBehavior`, sections and related lists as in step 2. The platform
  may add default properties (list them at Gate B); a missing or changed field, section or
  component is a failure → STOP.
- `sf project retrieve start --metadata CustomObject:Edition__c --target-org biblioteca --target-metadata-dir <scratchpad>/008-04-object --unzip`
  → `actionOverrides` `View` → `Edition_Record_Page` for `Large` and `Small`.
- `sf project retrieve start --metadata PermissionSet:LibraryManager --target-org biblioteca --target-metadata-dir <scratchpad>/008-04-permset --unzip`
  → `Edition__c.Cover__c` readable `true`, editable `false`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given an edition with `Cover_URL__c` filled, `Cover__c` renders `IMAGE(Cover_URL__c,
  "Portada", 200, 130)`; given it empty, `IMAGE("/resource/Default_Cover", "Portada",
  200, 130)` — checked in the formula of the retrieved field.
- [ ] Given an Edición record page, the first section has no title and holds only
      `Cover__c`; «Información» holds the eight fields in the stated order with the stated
      `uiBehavior`; no system fields; sidebar `Book_Editions__r` then `Copies__r`; highlights
      panel in `header` — checked in the retrieved FlexiPage.
- [ ] `Edition__c-Edition Layout` unchanged (`git diff` shows nothing for it).
- [ ] `Edition__c.object-meta.xml` diff is exactly the two `actionOverrides` of step 3; the
      retrieved object has them.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner decision for branch 008: no `On review`).

## Out of scope for this task

- `Edition__c-Edition Layout` (no `Cover__c`, related lists unchanged).
- Triggers, validation rules and other fields of `Edition__c`; `Default_Cover`.
- App, tabs, `Book__c` page (task 03).
