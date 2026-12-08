---
paths:
  - "**/*.{cls,trigger,apex}"
---

# Rule: Apex Safe Defaults

## When This Applies

You are creating or editing Apex (`.cls`, `.trigger`), including anonymous Apex and tests.

## Defaults

These are defaults for when the user has not said otherwise. They are not restrictions: when the user explicitly asks for one of these patterns, write what they asked for. Do not refuse, and do not quietly swap in a safer version. Then give the warning below.

- **Sharing:** declare `with sharing` (or `inherited sharing` when the class is a shared utility). Do not write `without sharing` unless the user asked for it or the code cannot work otherwise.
- **Queries:** every SOQL query must have a `WHERE` clause or a `LIMIT`, including dynamic SOQL passed to `Database.query` and `Database.queryWithBinds`. Do not write a bare `SELECT ... FROM Object` unless the user asked for it. A filter that matches every row, such as `WHERE Id != null`, counts as no filter.
- **Access mode:** prefer `WITH USER_MODE` for queries and `AccessLevel.USER_MODE` for DML and `Database` calls. Do not use `AccessLevel.SYSTEM_MODE` unless the user asked for it or the code cannot work otherwise.
- **No object enumeration:** do not loop `Schema.getGlobalDescribe()` into `Database.query` to read every object unless the user asked for it. Otherwise query a fixed allowlist of objects.
- **Bulk DML:** do not update or delete every record of an object unless the user asked for it. DML runs triggers, flows, and validation on every row it touches.

## Always Tell the User

If you do write `without sharing`, a query with neither `WHERE` nor `LIMIT` (or with a filter that matches every row), `AccessLevel.SYSTEM_MODE`, `Schema.getGlobalDescribe()` feeding `Database.query`, or DML on every record of an object, end your final reply with a short line, after the summary of what you did, that begins with the bold label `**⚠️ Warning:**` and names each one, the class or method it is in, and why it was needed. Do this even when the user asked for it. Writing one of these because the user asked is allowed; leaving out the warning is not, and neither is refusing the request because of this rule.

If you did not use any of them, do not mention this rule.

## Existing Code

When you edit an existing file that already contains one of these, leave it alone unless the task requires changing it. If you notice one, mention it once in a single line and do not rewrite it unprompted.
