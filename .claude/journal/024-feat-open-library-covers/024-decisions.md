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

### 2026-12-29 — Tarea 02: cómo se ha hecho «Buscar portadas»

Decision: aprobado por el propietario en los Gate A y B:

- La regla de la portada de Google no se duplica: `firstVolumeInfo` y `coverOf` de
  `NewBookController` pasan a `public` y las usa `FindCoversController`.
- Antes de cada edición se deja de buscar si no quedan 2 llamadas, o si el tiempo ya esperado
  más 15 s (10 s de Google y 5 s de Open Library) pasa de 120 s.
- Si se guarda alguna portada, sale «Portadas encontradas: N de M.» aunque la búsqueda haya
  quedado incompleta.
- El deploy aceptó todas las acciones del layout: no se ha quitado ninguna.

Why: un solo sitio para la regla con el cambio mínimo; el margen de 15 s evita agotar el
límite de espera a mitad de una edición.
Alternatives rejected: mover la lectura de la portada a `GoogleBooksService`, que devuelve la
respuesta de Google sin adaptarla.
Files touched: `FindCoversController`, `NewBookController`, `lwc/findCovers`,
`Book__c.Find_Covers`, `Book__c-Book Layout`, `LibraryManager`

### 2026-12-29 — El simulador de Jest de `ShowToastEvent` no exporta el nombre del evento

Decision: los tests Jest escuchan el aviso con el nombre literal `lightning__showtoast`.
Why: `ShowToastEventName` llega como `undefined` desde `lightning/platformShowToastEvent` en
`sfdx-lwc-jest`, y el test no recibe el aviso.
Alternatives rejected: ninguna.
Files touched: `lwc/findCovers/__tests__/findCovers.test.js`

### 2026-12-29 — Tarea 03: script de portadas y primera ejecución

Decision: aprobado por el propietario en los Gate A y B. El script deja de preguntar a las 100
llamadas o pasados 115 s, y guarda con `allOrNone = false` en modo usuario. En la primera
ejecución había 60 ediciones con ISBN sin portada (la tarea contaba 45): 60 llamadas en unos
17 s, 42 portadas guardadas y 18 sin portada. No se quedó corta.

Why: 115 s dejan sitio a una última petición de 5 s dentro de los 120 s. Al relanzarlo vuelve
a preguntar primero por las que no dieron portada: con más de 100 pendientes, algunas podrían
no consultarse nunca.
Alternatives rejected: ninguna.
Files touched: `scripts/apex/edition-open-library-covers.apex`

### 2026-12-29 — Tarea 05: cómo se ha hecho el segundo backup

Decision: aprobado por el propietario en los Gate A y B:

- `OpenLibraryService` gana `findBook`, que comparte petición y lectura con `findCover`; este
  no cambia de comportamiento.
- El título, el subtítulo y los autores de Open Library se limpian como los de Google (sin
  espacios sobrantes; lo vacío queda en null). La portada llega tal cual.
- Una entrada `ISBN:…` que no sea un objeto cuenta como libro desconocido.
- Los nombres internos con «google» (`googleName`, `google-message`, `googleFoundMessage`) se
  mantienen: renombrarlos no cambia nada visible.

Why: una sola petición y un solo sitio para leer la respuesta.
Alternatives rejected: repetir la llamada HTTP en un método aparte.
Files touched: `OpenLibraryService`, `NewBookController`, `lwc/isbnLookup`, `lwc/newBook`,
`lwc/newEdition`

### 2026-12-29 — Tarea 06: arreglos de la revisión

Decision: aprobado por el propietario en los Gate A y B:

- «Buscar portadas» vuelve a comprobar justo antes de guardar qué ediciones siguen sin
  portada: una escrita a mano mientras busca no se toca, no cuenta como encontrada y no deja
  la búsqueda incompleta.
- Al pulsar el botón sale el aviso «Buscando portadas…», que la spec no pedía.
- Se añaden dos tests Apex de casos que ya cumplía el código: sin portada en ningún servicio y
  corte antes del límite de llamadas.

Why: la spec dice que una edición con portada no se toca; mientras buscaba no se veía nada.
Alternatives rejected: ninguna.
Files touched: `FindCoversController`, sus tests y los de `NewBookController`,
`lwc/findCovers`

### 2026-12-29 — Tarea 06: hallazgos que no se arreglan

Decision: el propietario aprobó dejar como están:

- Una segunda búsqueda por ISBN conserva lo que no trae (lo pide la spec).
- El script repetido pregunta primero por las mismas y no informa (tarea 03 y spec).
- Script y botón dejan de preguntar antes del límite; el botón enseña «N de M» aunque quede a
  medias, y una única portada que no se puede guardar sale como búsqueda incompleta (plan y
  tarea 02).
- En un libro con más de 50 ediciones sin portada, si las primeras 50 no la tienen en ningún
  servicio, el botón no llega a las demás.
- La lista de acciones del layout de libro y la posición de «Edit» (plan).
- El botón no comprueba que el resultado de Google sea del ISBN pedido.
- Posible límite de ritmo de Open Library; una edición abierta no refresca la portada.
- El script no vuelve a comprobar antes de guardar: una portada escrita a mano durante su
  ejecución puede sobrescribirse.
- Ningún test cubre el corte por tiempo de espera; queda para la tarea 07.

Why: son casos poco probables, ya aprobados o que no se pueden comprobar leyendo el código.
Alternatives rejected: arreglarlos en esta rama.
Files touched: `tasks/08-documentation.md` (la frase del script)

### 2026-12-29 — Tarea 07: resultado de la mutación

Decision: aprobado por el propietario en los Gate A y B. De 65 mutantes sobrevivieron 12, sin
ningún fallo en el código. Se añaden 7 tests Apex, que detectan 10 de ellos. Quedan sin test:

- Mutante 14 (`FindCoversController`, limpiar el ISBN guardado): la regla de validación
  `ISBN_Format` no deja guardar guiones ni espacios.
- Mutante 29 (`OpenLibraryService`, consultar con ISBN `null`): ningún llamador lo hace;
  formularios, botón y script lo descartan antes.
- El corte por tiempo de espera de `FindCoversController.findCovers`, pendiente de la tarea 06.

Why: los dos mutantes no cambian nada visible; probar el corte obligaría a cambiar el código
solo para el test, y no se comprobaría el tiempo medido.
Alternatives rejected: abrir `FindCoversController` a los tests para simular la espera.
Files touched: `FindCoversControllerTest`, `OpenLibraryServiceTest`, `NewBookControllerTest`,
`tasks/07-mutation.md`
