# Journal 024 — feat/open-library-covers — Decisions

Branch: feat/open-library-covers

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-29 — Plan aprobado: lo que la spec no decía

Decision: el propietario aprobó con el plan:

- «Buscar portadas» va el primero en la página del libro y se mantienen, en su orden, todas
  las acciones que Salesforce muestra hoy.
- El botón y el script dejan de preguntar antes de llegar al límite de Salesforce (100
  llamadas, 120 segundos de espera) y guardan lo encontrado. En el botón, las ediciones no
  preguntadas no cuentan en M y dejan la búsqueda como incompleta.
- Una portada que no se puede guardar no cuenta como encontrada y deja la búsqueda como
  incompleta. Si la llamada a Apex falla entera, sale el aviso de búsqueda incompleta.
- Un segundo clic con la búsqueda en curso no hace nada.

Why: el layout del libro no define acciones y, al definir una, las que no se listan
desaparecen; una espera larga puede agotar el límite y perder lo ya encontrado.
Alternatives rejected: quitar las acciones que no sirven en una biblioteca («New Contact»,
«New Case»…).
Files touched: `tasks/02-find-covers-button.md`, `tasks/03-covers-script.md`

### 2026-12-29 — Tres etiquetas más

Decision: el propietario añade a la rama «Feminismo» (`Feminism`), «IA»
(`ArtificialIntelligence`) y «Nuevas Tecnologías» (`NewTechnologies`), en su sitio
alfabético, junto a «Poema/Cantar de Gesta».
Why: petición del propietario durante la fase de plan; la spec se actualizó.
Alternatives rejected: ninguna.
Files touched: `024-spec.md`, `tasks/04-new-tags.md`
