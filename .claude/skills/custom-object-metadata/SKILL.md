---
name: custom-object-metadata
description: Project rules for writing Salesforce custom object metadata in force-app/main/default/ - custom objects, custom fields (including lookups, master-detail, formulas, picklists bound to global value sets), validation rules and global value sets, new or existing, plus the entries for objects and fields in the LibraryManager permission set. Use whenever you create or change an .object-meta.xml, .field-meta.xml, .validationRule-meta.xml or .globalValueSet-meta.xml file. Do NOT use for Apex, triggers, LWC, layouts or data.
---

# Custom object metadata (biblioteca)

Source-format XML in `force-app/main/default/objects/<Object>/` and `force-app/main/default/globalValueSets/`. Project rules first, then the Salesforce rules that prevent deploy errors.

## How to work

1. **No generators.** `sf schema generate sobject` and `sf schema generate field` are interactive: write the XML by hand.
2. **Look before you write.** Search `force-app/main/default/` for an existing equivalent (object, field, global value set). Reuse or report it; never duplicate.
3. **Copy the house style.** Before writing a file, open an existing file of the same kind (same field type, same kind of object) and follow its structure and tag order.
4. **Never invent** names, values, types, lengths, relationship options or messages. If the task does not state something you need and this skill gives no default for it, or the task contradicts itself, stop before writing any file and say what is missing or unclear. No partial work.

## Project conventions

- **API names in English, labels in Spanish.** Object and field API names: `Words_With_Underscores__c`. Validation rule names: same style, without `__c`.
- **Picklist values:** `<fullName>` in English PascalCase (`InProgress`), `<label>` in Spanish Title Case («En Progreso»).
- **Global value sets:** fields reference them with `<valueSetName>` (bare name, no `__gvs`) and `<restricted>true</restricted>`. Values are created and changed in the metadata file, never in Setup.
- **Descriptions:** every NEW object and every NEW field gets a one-line `<description>` in Spanish saying why it exists. When you change an object that has a description, update it if it no longer fits. Existing objects or fields without a description: leave them as they are unless the task asks. No confirmation step.
- **Help text:** `<inlineHelpText>` in Spanish only when it adds something the label does not say (e.g. «Solo para libros sin saga»). Otherwise omit it.
- **Object features:** main objects (books, editions, authors, catalogs, locations) get `<enableSearch>` and `<enableReports>` `true`. No activities, no history. Junction objects get none of these tags.
- **Name field:** Text for named entities. For uniqueness of `Name` and for the `Name` of junction objects, follow how the existing objects already do it (look at `Saga__c`, `Collection__c` and `Book_Author__c`).
- **Lookups:** `<deleteConstraint>Restrict</deleteConstraint>` (no permitir borrado) unless the task says otherwise. Required or optional as the task says.
- **Relationship names** (lookups and master-details), unless the task says otherwise: first look at the existing relationship fields in `force-app` and follow their pattern. If there is no clear pattern: `<relationshipName>` = the child object's API name without `__c`, in plural (`Skill_Probes`); `<relationshipLabel>` = the child object's `<pluralLabel>`.
- **Junction objects:** master-detail to the parent the link belongs to, lookup with `Restrict` to the other side. Never two master-details. `reparentableMasterDetail` as the task says (default `false`).
- **Uniqueness inside a parent or across two fields:** Salesforce has no composite unique constraint. The pattern is a Text field `Unique_Key__c` marked Unique (copy the one on `Room__c`), filled by a before insert/update trigger + handler. This skill only covers the field; the trigger and handler are Apex and are not written here.
- **Validation rules:** `<errorMessage>` in Spanish, and `<errorDisplayField>` set to the field the rule is about, when there is one.

## Permission set `LibraryManager`

`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` gives access to the app's objects and fields. Without an entry, a field is not visible.

- **New object:** add its `<objectPermissions>` entry, copying the entries already there.
- **New field:** add its `<fieldPermissions>` entry (`Object__c.Field__c`), copying the entries already there.
- **Exceptions — no `<fieldPermissions>` entry:** required fields and master-detail fields. They are always visible and editable, and the deploy fails if they have one.
- Keep each list in alphabetical order, as in the file.

## Salesforce rules (deploy errors)

### Object (`<Object>.object-meta.xml`)

- Required: `<label>`, `<pluralLabel>`, `<nameField>` (with `<label>` and `<type>`), `<deploymentStatus>Deployed`, `<visibility>Public`, `<sharingModel>`.
- `<sharingModel>`: `ReadWrite`, or `ControlledByParent` if the object has a master-detail field. Adding a master-detail to an existing object means changing its `<sharingModel>` too.
- AutoNumber name field: `<displayFormat>` with `{0…}` and `<startingNumber>1`.
- No `<fullName>` at the root: the API name comes from the file name.
- NEVER `<gender>`: the org default language is `en_US` and the deploy fails.
- Reserved words are not valid API names (`Select`, `From`, `Where`, `Limit`, `Order`, `Group`, `User`, `External`, `View`, `Type`, `Date`, `Number`).

### Fields (`fields/<Field>__c.field-meta.xml`)

- `<fullName>` (field name only), `<label>`, `<type>`. No XML comments before the root `<CustomField>`.
- **Text:** `<length>` ≤ 255. **TextArea:** no `<length>`. **LongTextArea / Html:** `<length>` and `<visibleLines>`.
- **Number / Currency / Percent:** `<precision>` ≤ 18 and `<scale>` ≤ `<precision>`.
- **Url:** no length.
- **MultiselectPicklist:** `<visibleLines>` (default 4).
- **Lookup:** `<referenceTo>`, `<relationshipName>`, `<relationshipLabel>`, `<deleteConstraint>`.
- **Master-detail:** `<referenceTo>`, `<relationshipName>`, `<relationshipLabel>`, `<relationshipOrder>` (0 for the first, 1 for the second). NEVER `<required>`, `<deleteConstraint>` or `<lookupFilter>`. Max 2 per object.
- **Formula:** `<type>` is the result type (`Text`, `Number`, `Checkbox`, `Date`…), never `Formula`; no `<returnType>`, no `<length>`, no `<defaultValue>`. Wrap the expression in `<![CDATA[ … ]]>`. `<formulaTreatBlanksAs>`: `BlankAsZero` for numbers, `BlankAsBlank` for text and dates. `ISPICKVAL()` for picklists. Referenced fields must exist.
- **Roll-up summary:** `<type>Summary`, `<summaryOperation>`, `<summaryForeignKey>Child__c.MasterField__c`, `<summarizedField>Child__c.Field__c` (not for `count`). No `<precision>`, `<scale>`, `<required>` or `<length>`. Only on the master side of a master-detail.
- **Picklist `<valueSet>`:** either `<valueSetName>` or `<valueSetDefinition>`, never both.

### Validation rules (`validationRules/<Name>.validationRule-meta.xml`)

- `<fullName>`, `<active>true`, `<errorConditionFormula>`, `<errorMessage>`.
- Name: letters, digits and single underscores; starts with a letter; no `__c`; does not end with `_`.

### Global value sets (`globalValueSets/<Name>.globalValueSet-meta.xml`)

- One `<customValue>` per value, with `<fullName>`, `<default>` and `<label>` in that order; then `<masterLabel>` (in Spanish) and `<sorted>`.
- `<default>false</default>` on every value and `<sorted>false</sorted>`, unless the task says otherwise. With `<sorted>false`, users see the values in file order.
- No `<fullName>` at the root: the API name comes from the file name. Name new ones like the files already there.
- No entry in `LibraryManager`: only the fields that use the set need one.

## Report

List each file created or changed with the API name it defines, anything not done and why, and anything you stopped on.
