# Task 03 — Lightning record page of Libro (`Book_Record_Page`), org default

Branch: feat/app-navigation
Depends on: none
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create the Dynamic Forms record page `Book_Record_Page` («Página de Libro») for `Book__c`
and make it the org default record page for desktop and phone, so only one «Universo» shows
at a time.

## Context (spec slice)

- Default record page of the object **for the whole org** (owner decision: shown in any
  app, not only in «Biblioteca»), with Dynamic Forms (fields on the page).
- Owner decision (Phase 2): API name `Book_Record_Page`, label «Página de Libro»; default
  on desktop AND phone.
- Visibility of the two «Universo» fields (owner decision, adjusted for the edit case):
  - `Universe__c` («Universo propio», editable) is visible if `Saga__c` (Saga) is empty
    **or** if `Universe__c` has a value.
  - `Effective_Universe__c` («Universo», read only) is visible if `Saga__c` has a value.
  - Result on a saved book: always one «Universo» visible (no saga → «Universo propio»;
    with saga → «Universo»), because the save rule forbids saga + own universe together.
  - Visibility is computed from the book's **saved** values, not from what is being typed
    in the form (owner decision, re-plan 2026-12-14).
  - Edit case: if a book with «Universo propio» filled gets a saga, during the edit only
    «Universo propio» still shows (saved, the book has no saga). On save the existing error
    «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.»
    appears next to «Universo propio», visible, and the user empties it right there. Once
    saved with a saga, the page shows only «Universo».
- Platform facts (re-plan 2026-12-14, validated in `biblioteca`):
  - Dynamic Forms visibility rules reject a lookup field as `leftValue` («'Saga__c' is a
    reference field, which doesn't support the EQUAL operator», deploy
    `0Affj00000do1gnCAA`). `Saga__c` and `Universe__c` are both lookups, so «has saga» /
    «has own universe» are read through the related record's `Name`:
    `{!Record.Saga__r.Name}` and `{!Record.Universe__r.Name}`. A saved saga or universe always
    has a non-blank `Name`. Dry-run with exactly these rules: `Succeeded`
    (`0Affj00000do37WCAQ`).
  - `<mode>` must NOT appear in any region: on a new page (no parent template to override)
    `Replace` is rejected («specifies mode 'REPLACE' but a parent region enabling that mode
    doesn't exist», deploy `0Affj00000dnXMCCA2`).
- Layout (owner decision):
  - Top, full width: the standard record header panel (title and standard action buttons:
    Editar, Borrar…).
  - Main column: two field sections, one column each, with the same names, fields and
    order as the Libro page layout:
    - «Información»: `Name` (Título, required), `Subtitle__c`, `Is_Comic__c`,
      `Reading_Status__c` (required), `Tags__c`, `Synopsis__c`.
    - «Saga y universo»: `Saga__c`, `Saga_Number__c` and, in the same slot after
      `Saga_Number__c`, whichever «Universo» applies per the rule above.
  - Right column: the three related lists, stacked and without tabs, in this order:
    `Book_Author__c`, `Book_Edition__c`, `Book_List_Item__c`.
  - Not on the page: `Unique_Key__c` nor system fields (Creado por, Última modificación
    por, Propietario).
- Each related list shows the same columns as in the page layout (owner decision): the
  single related list component takes its columns from the layout, which is not changed.
- Child relationship names (from `force-app/`): `Book_Author__c.Book__c` →
  `Book_Authors__r`; `Book_Edition__c.Book__c` → `Book_Editions__r`;
  `Book_List_Item__c.Book__c` → `Book_List_Items__r`.
- Out of scope (spec): no behaviour change on save or delete; the page layout
  `Book__c-Book Layout` is not changed; no other object's record page.
- Constraints: everything as metadata in git; the org has no source tracking. No
  `On review` in this branch. Lightning caches pages (hard reload if anyone looks).
- Metadata: there is no non-interactive `sf` generator for FlexiPages → hand-write the XML
  at its standard path and validate by deploy (owner decision). Editing
  `Book__c.object-meta.xml` triggers the `custom-object-metadata` skill: follow it.
- Retrieve-to-verify: use `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`), and never copy retrieved files into the project.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

No Apex, no tests, no sf-admin. The main agent does every step.

1. **Create** `force-app/main/default/flexipages/Book_Record_Page.flexipage-meta.xml` with
   exactly this structure. Template `flexipage:recordHomeTemplateDesktop` (regions `header`,
   `main`, `sidebar` = «Header and Right Sidebar»).

   Field behaviour (`uiBehavior`): `required` for `Name` and `Reading_Status__c`;
   `readonly` for `Effective_Universe__c`; `none` for every other field.

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">
       <flexiPageRegions>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>required</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Name</fieldItem>
                   <identifier>RecordNameField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Subtitle__c</fieldItem>
                   <identifier>RecordSubtitle_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Is_Comic__c</fieldItem>
                   <identifier>RecordIs_Comic_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>required</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Reading_Status__c</fieldItem>
                   <identifier>RecordReading_Status_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Tags__c</fieldItem>
                   <identifier>RecordTags_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Synopsis__c</fieldItem>
                   <identifier>RecordSynopsis_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <name>Facet-book-info-column</name>
           <type>Facet</type>
       </flexiPageRegions>
       <flexiPageRegions>
           <itemInstances>
               <componentInstance>
                   <componentInstanceProperties>
                       <name>body</name>
                       <value>Facet-book-info-column</value>
                   </componentInstanceProperties>
                   <componentName>flexipage:column</componentName>
                   <identifier>flexipage_column_book_info</identifier>
               </componentInstance>
           </itemInstances>
           <name>Facet-book-info-columns</name>
           <type>Facet</type>
       </flexiPageRegions>
       <flexiPageRegions>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Saga__c</fieldItem>
                   <identifier>RecordSaga_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Saga_Number__c</fieldItem>
                   <identifier>RecordSaga_Number_cField</identifier>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>none</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Universe__c</fieldItem>
                   <identifier>RecordUniverse_cField</identifier>
                   <visibilityRule>
                       <booleanFilter>1 OR 2</booleanFilter>
                       <criteria>
                           <leftValue>{!Record.Saga__r.Name}</leftValue>
                           <operator>EQUAL</operator>
                       </criteria>
                       <criteria>
                           <leftValue>{!Record.Universe__r.Name}</leftValue>
                           <operator>NE</operator>
                       </criteria>
                   </visibilityRule>
               </fieldInstance>
           </itemInstances>
           <itemInstances>
               <fieldInstance>
                   <fieldInstanceProperties>
                       <name>uiBehavior</name>
                       <value>readonly</value>
                   </fieldInstanceProperties>
                   <fieldItem>Record.Effective_Universe__c</fieldItem>
                   <identifier>RecordEffective_Universe_cField</identifier>
                   <visibilityRule>
                       <criteria>
                           <leftValue>{!Record.Saga__r.Name}</leftValue>
                           <operator>NE</operator>
                       </criteria>
                   </visibilityRule>
               </fieldInstance>
           </itemInstances>
           <name>Facet-book-saga-column</name>
           <type>Facet</type>
       </flexiPageRegions>
       <flexiPageRegions>
           <itemInstances>
               <componentInstance>
                   <componentInstanceProperties>
                       <name>body</name>
                       <value>Facet-book-saga-column</value>
                   </componentInstanceProperties>
                   <componentName>flexipage:column</componentName>
                   <identifier>flexipage_column_book_saga</identifier>
               </componentInstance>
           </itemInstances>
           <name>Facet-book-saga-columns</name>
           <type>Facet</type>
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
       <flexiPageRegions>
           <itemInstances>
               <componentInstance>
                   <componentInstanceProperties>
                       <name>columns</name>
                       <value>Facet-book-info-columns</value>
                   </componentInstanceProperties>
                   <componentInstanceProperties>
                       <name>horizontalAlignment</name>
                       <value>false</value>
                   </componentInstanceProperties>
                   <componentInstanceProperties>
                       <name>label</name>
                       <value>Información</value>
                   </componentInstanceProperties>
                   <componentName>flexipage:fieldSection</componentName>
                   <identifier>flexipage_fieldSection_book_info</identifier>
               </componentInstance>
           </itemInstances>
           <itemInstances>
               <componentInstance>
                   <componentInstanceProperties>
                       <name>columns</name>
                       <value>Facet-book-saga-columns</value>
                   </componentInstanceProperties>
                   <componentInstanceProperties>
                       <name>horizontalAlignment</name>
                       <value>false</value>
                   </componentInstanceProperties>
                   <componentInstanceProperties>
                       <name>label</name>
                       <value>Saga y universo</value>
                   </componentInstanceProperties>
                   <componentName>flexipage:fieldSection</componentName>
                   <identifier>flexipage_fieldSection_book_saga</identifier>
               </componentInstance>
           </itemInstances>
           <name>main</name>
           <type>Region</type>
       </flexiPageRegions>
       <flexiPageRegions>
           <itemInstances>
               <componentInstance>
                   <componentInstanceProperties>
                       <name>parentFieldApiName</name>
                       <value>Book__c.Id</value>
                   </componentInstanceProperties>
                   <componentInstanceProperties>
                       <name>relatedListApiName</name>
                       <value>Book_Authors__r</value>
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
                   <componentName
           >force:relatedListSingleContainer</componentName>
                   <identifier>relatedList_Book_Authors</identifier>
               </componentInstance>
           </itemInstances>
           <itemInstances>
               <componentInstance>
                   <!-- same five properties as above, with relatedListApiName Book_Editions__r -->
                   <componentName
           >force:relatedListSingleContainer</componentName>
                   <identifier>relatedList_Book_Editions</identifier>
               </componentInstance>
           </itemInstances>
           <itemInstances>
               <componentInstance>
                   <!-- same five properties as above, with relatedListApiName Book_List_Items__r -->
                   <componentName
           >force:relatedListSingleContainer</componentName>
                   <identifier>relatedList_Book_List_Items</identifier>
               </componentInstance>
           </itemInstances>
           <name>sidebar</name>
           <type>Region</type>
       </flexiPageRegions>
       <masterLabel>Página de Libro</masterLabel>
       <sobjectType>Book__c</sobjectType>
       <template>
           <name>flexipage:recordHomeTemplateDesktop</name>
       </template>
       <type>RecordPage</type>
   </FlexiPage>
   ```

   The two `<!-- same five properties … -->` comments stand for the five
   `componentInstanceProperties` written out in full (`parentFieldApiName` `Book__c.Id`,
   the stated `relatedListApiName`, `relatedListComponentOverride` `NONE`, `rowsToDisplay`
   `10`, `showActionBar` `true`): the file contains no comments.

   A criterion with no `rightValue` means «is blank» with `EQUAL` and «is not blank» with
   `NE`. No region carries a `<mode>` element.

   The working tree may already hold this file and the two `actionOverrides` of step 2 from
   an earlier attempt (uncommitted). If so, make the file match this step exactly (same
   content as above) and keep step 2 as written; do not start from what is on disk.

2. **Org default** — in `force-app/main/default/objects/Book__c/Book__c.object-meta.xml`,
   add as the first children of `<CustomObject>` (before `<deploymentStatus>`), and change
   nothing else:

   ```xml
   <actionOverrides>
       <actionName>View</actionName>
       <content>Book_Record_Page</content>
       <formFactor>Large</formFactor>
       <skipRecordTypeSelect>false</skipRecordTypeSelect>
       <type>Flexipage</type>
   </actionOverrides>
   <actionOverrides>
       <actionName>View</actionName>
       <content>Book_Record_Page</content>
       <formFactor>Small</formFactor>
       <skipRecordTypeSelect>false</skipRecordTypeSelect>
       <type>Flexipage</type>
   </actionOverrides>
   ```

3. **Gates**: `scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh` — both green.
   If `run-tests.sh` fails on the FlexiPage or the object (validation, not tests), treat it
   like a deploy rejection (step 4).

4. **Deploy** (owner approves): `sf project deploy start --source-dir force-app --target-org biblioteca`

   If the platform rejects anything (an element, a property, the visibility criteria
   without `rightValue`, the template on the `Small` form factor), STOP and report the full
   error to the owner. Do not change the structure, the template, the components or the
   rules on your own: each one is an owner decision.

5. **Verify in the org** — retrieve into the scratchpad and compare with steps 1–2:
   - `sf project retrieve start --metadata FlexiPage:Book_Record_Page --target-org biblioteca --target-metadata-dir <scratchpad>/008-03-page --unzip`
     → same regions, fields, `uiBehavior`, identifiers, visibility rules, section labels and
     related lists (order `Book_Authors__r`, `Book_Editions__r`, `Book_List_Items__r`).
     The platform may add default properties (list them at Gate B); a missing or changed
     field, rule or component is a failure → STOP.
   - `sf project retrieve start --metadata CustomObject:Book__c --target-org biblioteca --target-metadata-dir <scratchpad>/008-03-object --unzip`
     → `actionOverrides` `View` → `Book_Record_Page` for `Large` and `Small`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a saved book without saga, the page shows `Universe__c` and not
      `Effective_Universe__c` (rule: `Saga__r.Name` blank → `Universe__c` visible;
      `Effective_Universe__c` needs `Saga__r.Name` not blank) — checked in the retrieved XML.
- [ ] Given a saved book with saga and no own universe, `Effective_Universe__c` is visible
      and `Universe__c` is not (rule `1 OR 2` false) — checked in the retrieved XML.
- [ ] Given a saved book with own universe and no saga that is being edited to add a saga,
      `Universe__c` stays visible (criteria 1 and 2 true on saved values), so the save error
      lands on a visible field — checked in the retrieved XML.
- [ ] No region in the local `Book_Record_Page.flexipage-meta.xml` has `<mode>` (if the
      retrieved one does, list it at Gate B as a platform-added value; do not copy it back).
- [ ] Sections «Información» and «Saga y universo» hold exactly the fields of step 1, in that
      order; no `Unique_Key__c`, no system fields; three related lists in the sidebar in the
      stated order; highlights panel in `header`.
- [ ] `Book__c.object-meta.xml` diff is exactly the two `actionOverrides` of step 2; the
      retrieved object has them.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner decision for branch 008: no `On review`).

## Out of scope for this task

- The page layout `Book__c-Book Layout` (fields, related lists, columns): unchanged.
- Triggers, validation rules, field metadata of `Book__c`: unchanged.
- App, tabs, `LibraryManager`, `Edition__c` (task 04).
