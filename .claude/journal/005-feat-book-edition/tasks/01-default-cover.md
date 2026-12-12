# Task 01 — Static resource `Default_Cover`

Branch: feat/book-edition
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Move the project-root image `default.jpeg` into the project as the static resource
`Default_Cover` (PNG, cache Public) and deploy it. Nothing uses it yet.

## Context (spec slice)

- The image `default.jpeg` in the project root (outside `force-app`, untracked in git) is
  **moved** (it no longer stays in the root) into the project as static resource
  `Default_Cover`: file `Default_Cover.png` in the static resources folder, content type
  `image/png`, cache control `Public` (owner decision: generic image with no sensitive
  data; viewing it still requires a session in the org).
- The file is named `.jpeg` but its content is a PNG (signature `89 50 4E 47`): it is
  declared as PNG — owner decision in Phase 2.
- It will be the default cover of editions without a cover URL; in this branch it is only
  created and deployed.
- Out of scope for the whole branch: using `Default_Cover` anywhere (LWC, formula, page).

## Work order

No Apex, so no tests and no `test-writer`.

1. `force-app/main/default/staticresources/` does not exist today. If you find any static
   resource in `force-app/`, STOP and ask the owner.
2. Generate:
   `sf static-resource generate --name Default_Cover --type image/png --output-dir force-app/main/default/staticresources`
   (announce it first). If it asks anything interactively or fails, STOP and report.
3. Inspect what it created. Expected: `Default_Cover.resource-meta.xml` and, at most, one
   empty content file named exactly `Default_Cover.png`. Any other file or name → STOP and
   report (do not delete or rename generated files on your own).
4. Move the image: `mv default.jpeg force-app/main/default/staticresources/Default_Cover.png`
   (announce it first; it replaces the empty placeholder if there is one). `default.jpeg`
   must no longer exist in the root.
5. `Default_Cover.resource-meta.xml` must end up exactly as follows (edit
   `cacheControl` to `Public` if the generator wrote another value; keep any other element
   the generator wrote only if it is in this list — otherwise STOP and report):

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <StaticResource xmlns="http://soap.sforce.com/2006/04/metadata">
       <cacheControl>Public</cacheControl>
       <contentType>image/png</contentType>
   </StaticResource>
   ```

6. Deploy: `sf project deploy start --source-dir force-app --target-org biblioteca`
   (owner approves).
7. Verify the deployed bytes: retrieve with
   `sf project retrieve start --metadata StaticResource:Default_Cover --target-org biblioteca --target-metadata-dir <scratchpad>/cover --unzip`
   (`<scratchpad>` = this session's scratchpad directory; `--output-dir` fails outside the
   project), locate the retrieved `Default_Cover.resource` under that folder and compare it
   with `cmp <retrieved file> force-app/main/default/staticresources/Default_Cover.png`:
   no output means identical. Also read the retrieved `-meta.xml`: `contentType`
   `image/png`, `cacheControl` `Public`.
8. Get the URL for the owner:
   `sf org open --path /resource/Default_Cover --target-org biblioteca --url-only`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `default.jpeg` no longer exists in the project root; `force-app/main/default/staticresources/`
      contains exactly `Default_Cover.png` and `Default_Cover.resource-meta.xml` (content
      as in step 5).
- [ ] The retrieved resource is byte-identical to the local file (`cmp` silent) and has
      `image/png` / `Public`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] Script for the owner (give it at Gate B): logged into the org, open the URL from
      step 8 in the browser → the default cover image is shown (the same picture as the
      old `default.jpeg`). Optionally: Setup → Static Resources → `Default_Cover` shows
      MIME type `image/png` and Cache Control `Public`.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Using `Default_Cover` anywhere (fields, formulas, layouts, LWC).
- Converting the image to JPEG or editing it in any way.
- `Edition__c` and everything else of the branch (tasks 02–07).
