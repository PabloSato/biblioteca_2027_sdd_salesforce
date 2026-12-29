# Task 08 — Documentación

Branch: feat/open-library-covers
Depends on: 07
Next: none

## Objective

Documentar en `docs/behaviour/` los dos procesos nuevos que guardan portadas en las ediciones.

## Context

- La búsqueda en los formularios no guarda nada y las etiquetas son valores de picklist: no se
  documentan.
- Cada entrada se comprueba contra el código que cita. Si no coincide, parar y avisar.

## Files to read

- `.claude/templates/behaviour-template.md` — formato.
- `docs/behaviour/Edition__c.md` — lo cambia.
- `docs/behaviour/Book__c.md` — lo cambia.
- `force-app/main/default/classes/FindCoversController.cls` — la cita.
- `force-app/main/default/classes/OpenLibraryService.cls` — la cita.
- `force-app/main/default/quickActions/Book__c.Find_Covers.quickAction-meta.xml` — la cita.
- `scripts/apex/edition-open-library-covers.apex` — la cita.

## Work order

En `docs/behaviour/Edition__c.md`, detrás de «Alta de ediciones (`BookService.createEdition`)»:

```markdown
## Portada que falta: «Buscar portadas» y script

- **Tipo:** servicio Apex y script manual
- **Se dispara:** al pulsar «Buscar portadas» en la página de uno de sus libros, o al ejecutar a mano el script `edition-open-library-covers.apex`, que recorre todas las ediciones. Nada lo lanza solo.
- **Hace:** rellena `Cover_URL__c` (URL de portada) en las ediciones con ISBN y sin portada. El botón pregunta primero a Google Books y, si no trae portada, no conoce el ISBN o no contesta, a Open Library; el script solo pregunta a Open Library. No toca las ediciones sin ISBN ni las que ya tenían portada al empezar, ni guarda otro dato; el botón tampoco pisa una portada escrita mientras busca. Si una edición no se puede guardar, las demás sí. Como en cualquier edición, al guardar se recalculan `Name` y `Normalized_Name__c` y se comprueban las validaciones. Los dos dejan de preguntar antes de llegar al límite de llamadas de Salesforce y guardan lo encontrado; se pueden relanzar.
- **Código:** `force-app/main/default/classes/FindCoversController.cls`; `force-app/main/default/classes/OpenLibraryService.cls`; `scripts/apex/edition-open-library-covers.apex`
- **Desde:** 024-feat-open-library-covers
```

En `docs/behaviour/Book__c.md`, detrás de «Siempre tiene una edición por defecto (resumen)»:

```markdown
## «Buscar portadas» guarda sus ediciones (resumen)

- **Tipo:** servicio Apex
- **Se dispara:** al pulsar «Buscar portadas» en la página del libro.
- **Hace:** busca y guarda la portada de sus ediciones con ISBN y sin portada, también si la edición es de varios libros. El libro no se guarda. Detalle en [Edition__c — Portada que falta: «Buscar portadas» y script](Edition__c.md#portada-que-falta-buscar-portadas-y-script).
- **Código:** `force-app/main/default/quickActions/Book__c.Find_Covers.quickAction-meta.xml` (→ `FindCoversController`)
- **Desde:** 024-feat-open-library-covers
```

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Las dos entradas están en su sitio y coinciden con el código que citan.
- [ ] El enlace de `Book__c.md` lleva al título de la entrada de `Edition__c.md`.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `force-app/` y `scripts/`.
