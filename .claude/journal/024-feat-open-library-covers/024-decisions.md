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

### 2026-12-29 — La credencial de Open Library usa `Custom`

Decision: `OpenLibraryApi` usa el protocolo `Custom` sin parámetros de autenticación, en lugar
de `NoAuthentication`. No cambia ningún nombre. Aprobado por el propietario.
Why: Salesforce rechaza el deploy («External Credentials don't support the
"NoAuthentication" authentication protocol»). Los tests simulan la respuesta, así que una
llamada real desde la org se comprueba aparte, después del deploy.
Alternatives rejected: ninguna.
Files touched: `externalCredentials/OpenLibraryApi.externalCredential-meta.xml`,
`tasks/01-isbn-lookup-cover.md`

### 2026-12-29 — La llamada real a Open Library funciona

Decision: la tarea 01 se da por buena sin configurar nada a mano.
Why: tras el deploy, una llamada real desde la org (`sf apex run`, sin leer ni guardar
registros) devolvió HTTP 200 y la portada del ISBN `9788401462238` con la credencial
`Custom` sin parámetros.
Alternatives rejected: ninguna.
Files touched: ninguno.

### 2026-12-29 — Segundo backup: datos de Open Library

Decision: si Google Books no encuentra el libro o falla, los formularios se rellenan con los
datos de Open Library (título, subtítulo, autores, páginas y portada). Va en una tarea nueva,
la 05; revisión, mutación y documentación pasan a ser 06, 07 y 08. Con el plan se aprobó
también:

- Los avisos distinguen «ninguno conoce el ISBN» de «alguno ha fallado», y la etiqueta del
  campo y la propuesta de autor dejan de nombrar a Google.
- Si lo escrito no deja ningún ISBN al quitar guiones y espacios, no se pregunta a Open
  Library y sale el aviso de búsqueda incompleta.
- Se elimina el test `searchIsbnDoesNotAskOpenLibraryWhenGoogleHasNoBook` (tarea 01), porque
  comprueba la regla que cambia.

Why: petición del propietario; la misma petición a Open Library trae los datos y la portada.
En los dos ISBN que comprobó el propietario no venían descripción ni idioma.
Alternatives rejected: tomar solo la portada en ese caso; completar con Open Library otros
datos que falten cuando Google sí encuentra el libro.
Files touched: `024-spec.md`, `024-plan.md`, `tasks/02-find-covers-button.md`,
`tasks/05-isbn-lookup-backup.md`
