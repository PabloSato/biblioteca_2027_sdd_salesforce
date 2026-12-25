# Task 02 — text-search

Branch: feat/home-book-search
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Al escribir en la caja del buscador de «Inicio» se buscan los libros por título, autor,
saga, universo y colección (`BookSearchController.search`) y se ven en la zona de
resultados: contador, «Borrar búsqueda», aviso de más de 50 y galería de portadas que abre la
ficha del libro. Los desplegables siguen sin filtrar (tarea 03).

## Context (spec slice)

Copiado del spec (`016-spec.md`). El ejecutor no necesita abrir el spec.

### Texto buscado

- El texto de la caja se normaliza igual que los campos normalizados (minúsculas, sin
  tildes ni diéresis, la `ñ` se conserva), pero el artículo inicial se quita en vez de
  moverse al final. Se hace con el código existente `TextNormalizer.normalizeSearch`.
- El texto normalizado se separa en palabras por los espacios.
- A cada palabra se le quitan los signos del principio y del final («tolkien,» → «tolkien»,
  «¿quien» → «quien», «j.r.r.» → «j.r.r»); los del interior se conservan. Esto se hace
  antes de descartar las palabras cortas. Signos: exactamente la lista que ya usa
  `TextNormalizer` para el formato título: `"` `'` `(` `)` `[` `]` `«` `»` `¿` `¡` `,` `.`
  `:` `;` `!` `?` `…`. `%`, `_`, `\`, `-` y `/` no son signos: se buscan como letras.
- Cada palabra de menos de 2 caracteres se descarta. Las que quedan son las palabras de
  búsqueda («verne y» busca solo «verne»).
- Si no queda ninguna palabra de búsqueda, el texto se ignora: cuenta como caja vacía.
- Se usan como mucho las 10 primeras palabras de búsqueda; de la undécima en adelante se
  ignoran sin aviso.

### Qué libros cumplen la búsqueda

- Un libro cumple una palabra de búsqueda si la palabra aparece, en cualquier posición
  (contiene, no solo empieza por), en al menos uno de estos valores normalizados:
  - el título del libro (`Book__c.Normalized_Name__c`);
  - el nombre o el alias de cualquiera de sus autores (`Author__c.Normalized_Name__c`,
    `Author__c.Normalized_Alias__c`, a través de `Book_Author__c`);
  - el nombre de su saga (`Saga__c.Normalized_Name__c`);
  - el nombre de su universo, por los dos caminos: el universo propio del libro
    (`Book__c.Universe__c`) o el universo de su saga (`Saga__c.Universe__c`);
  - el nombre de la colección de cualquiera de sus ediciones
    (`Collection__c.Normalized_Name__c`, a través de `Book_Edition__c` y
    `Edition__c.Collection__c`).
- Con varias palabras, el libro tiene que cumplirlas todas, aunque cada una esté en un
  campo distinto: «verne isla» encuentra «La Isla Misteriosa», de Julio Verne.
- `%`, `_` y `\` escritos por el usuario se buscan como caracteres normales, nunca como
  comodines.

### Zona de resultados

- Hay un criterio activo cuando hay al menos una palabra de búsqueda, o cuando Etiqueta no
  está en «Todas», o cuando Idioma no está en «Todos» (los desplegables, desde la tarea 03).
- Sin ningún criterio activo, debajo de los controles no se ve nada: ni contador, ni botón,
  ni galería (también si la caja solo tiene texto que no deja palabras de búsqueda, como
  «a»).
- Con algún criterio activo aparece la zona de resultados, debajo de los controles y dentro
  del mismo componente, que crece y empuja el resto de la página. En este orden:
  - Contador: «1 libro» con un resultado, «N libros» con más de uno; con ninguno, en su
    lugar, «Ningún libro coincide».
  - Botón «Borrar búsqueda», también cuando ningún libro coincide.
  - El aviso de más de 50 resultados, cuando toca.
  - La galería.
- «Borrar búsqueda» vacía la caja, pone Etiqueta en «Todas» e Idioma en «Todos», y la zona
  de resultados desaparece.
- Si el usuario quita a mano el último criterio activo (borra el texto o vuelve a «Todas» /
  «Todos»), la zona de resultados desaparece igual.

### Cuándo se busca y carga

- Sin botón de buscar. Al escribir, la búsqueda se lanza 300 ms después de la última
  pulsación; cada pulsación dentro de ese plazo reinicia la espera.
- Mientras una búsqueda carga, se ve un spinner estándar de Lightning sobre la zona de
  resultados; los resultados anteriores siguen visibles debajo hasta que llegan los nuevos.
- Solo cuenta la última búsqueda lanzada: la respuesta de una anterior que llegue después
  se descarta y no cambia lo que se ve.
- Si se quita el último criterio activo mientras algo carga, la zona de resultados
  desaparece y la respuesta que llegue se descarta.

### Errores

- Si una búsqueda falla, en la zona de resultados, en lugar del contador, el aviso de más
  de 50 y la galería, se ve un aviso con el estilo de error estándar de SLDS y el texto
  «No se ha podido hacer la búsqueda. Inténtalo de nuevo.». El botón «Borrar búsqueda»
  sigue visible. El aviso desaparece cuando otra búsqueda responde bien o cuando se quita
  el último criterio activo.
- El detalle técnico del error nunca se muestra en pantalla.

### Permisos

- La búsqueda solo ve los registros (libros, autores, sagas, universos, ediciones,
  colecciones y sus uniones) que el usuario puede ver; un libro que no puede ver nunca sale.
- Si al usuario le falta lectura sobre algún objeto o campo que interviene, la búsqueda no
  da resultados parciales: falla entera y se ve el aviso de error de búsqueda.
- Sin acceso a la clase `BookSearchController`, se ve el mismo aviso de error.

### Portada en la galería

- La portada de un libro es `Edition__c.Cover_URL__c` de su edición por defecto
  (`Book_Edition__c.Is_Default__c` = true), tal cual, sin transformar (ni `http://` →
  `https://`).
- Si esa URL está vacía, o el libro no tiene ediciones, la portada es el static resource
  `Default_Cover`.
- Es la misma regla que la fórmula `Edition__c.Cover__c`
  (`IF(ISBLANK(Cover_URL__c), "/resource/Default_Cover", Cover_URL__c)`); el código lo dice
  en un comentario, para que un cambio en la fórmula se lleve también al buscador.
- Se muestra con proporción 2:3 (ancho:alto), adaptada al ancho de su hueco en la galería,
  con el título del libro (`Name`) como texto alternativo.
- `CspTrustedSite` `Google_Books`, `endpointUrl` `https://books.google.com`, descripción
  «Portadas de los libros, desde la API de Google Books», `isActive` true, `context` LEX,
  `isApplicableToImgSrc` true. Ningún otro dominio.

### Galería

- Cada libro ocupa un hueco del mismo ancho: 2 por fila en teléfono, 4 en tablet o ventana
  estrecha, 6 en escritorio.
- Cada hueco muestra solo la portada y, debajo, el título visible (`Book__c.Name`) completo,
  tal como está guardado; si es largo ocupa varias líneas, sin cortarse ni puntos
  suspensivos. Ningún dato más.
- Todo el hueco (portada y título) se puede pulsar y abre la página de registro estándar
  del libro en la misma pestaña de la app.
- Cada hueco se alcanza con el tabulador y se abre con Intro.

### Más de 50 resultados

- La galería muestra como mucho 50 libros.
- El contador muestra siempre el total real de libros que cumplen la búsqueda, aunque pase
  de 50 («137 libros»).
- Si el total pasa de 50, debajo del contador aparece el aviso «Se muestran los 50
  primeros. Escribe algo más concreto o usa los filtros para acotar.»
- Orden: `Book__c.Normalized_Name__c` ascendente; a igualdad, `Name` ascendente; a igualdad,
  fecha de creación ascendente. Los 50 mostrados son los 50 primeros de ese orden.

### Diseño de la búsqueda (impuesto por el dueño, aprobado)

- Por cada palabra de búsqueda, tres consultas que devuelven Ids de libro: en `Book__c`
  (título, nombre de la saga, nombre del universo propio y nombre del universo de la saga,
  unidos con OR y con notación de punto), en `Book_Author__c` (nombre o alias del autor) y
  en `Book_Edition__c` (nombre de la colección de la edición). Su unión son los libros que
  cumplen esa palabra.
- Los libros resultantes son la intersección de todas las palabras. Desde la segunda
  palabra, sus consultas se restringen a los libros que siguen siendo candidatos.
- Después, una consulta (con los filtros de etiqueta e idioma, tarea 03) que trae los 50
  primeros ordenados con la portada de su edición por defecto, y otra que cuenta el total.
- Límites: 3·N + 2 consultas, máximo 32 con el tope de 10 palabras.
- SOQL: máximo dos semi-joins por consulta y no se pueden combinar con OR.
- Comodines en LIKE (documentación oficial, aportada por el dueño): dentro de un LIKE, `\%`
  es un `%` literal, `\_` es un `_` literal y `\\` es una barra invertida; una `\` en otro
  contexto da error. Funciona con variable bind, así que cada palabra va siempre como bind.
  Orden de escape de cada palabra: primero se duplica la `\` que escribió el usuario,
  después se escapan `%` y `_`, y al final se añaden los `%` de «contiene». Con bind no hace
  falta escapar comillas. Que el escape de la `\` funcione en un bind es deducción, no está
  documentado: lo confirma su test. **Si ese test falla, parar y avisar al dueño antes de
  buscar otra solución.**

### Lo que ya existe y no cambia

- `TextNormalizer.normalizeSearch(text)`: `null` si el texto es nulo o solo espacios; si no,
  espacios colapsados en uno, recortado, minúsculas (`en_US`), artículo inicial (`el`, `la`,
  `los`, `las`, `lo`, `un`, `una`, `unos`, `unas`) quitado solo si le sigue otra palabra, y
  tildes, diéresis y `ç` plegadas (la `ñ` se queda). Tiene privados `SIGNS` (la lista de
  signos de arriba), `leadingSigns(String)` y `trailingSigns(String)`.
- Los normalizados guardados: `Book__c.Normalized_Name__c` (artículo inicial al final:
  «La Isla Misteriosa» → «isla misteriosa, la»), `Author__c.Normalized_Name__c` y
  `Normalized_Alias__c`, `Saga__c`, `Universe__c` y `Collection__c.Normalized_Name__c`. Los
  calcula el sistema al guardar; ninguno cambia en esta rama.
- Relaciones: `Book__c.Saga__c` (`Saga__r`), `Book__c.Universe__c` (`Universe__r`),
  `Saga__c.Universe__c` (`Universe__r`), `Book_Author__c.Book__c` (master-detail,
  `Book_Authors__r`), `Book_Author__c.Author__c` (`Author__r`), `Book_Edition__c.Book__c`
  (lookup obligatorio, `Book_Editions__r`), `Book_Edition__c.Edition__c` (master-detail,
  `Edition__r`), `Edition__c.Collection__c` (`Collection__r`).
- Todo libro creado con `Skip_Author_Guard__c` queda unido a VV.AA. (normalizado «vv.aa.»).
- `BookSearchController` (tarea 01) tiene `Option`, `FilterOptions` y `getFilterOptions()`;
  `bookSearch` tiene los controles y carga los desplegables.

## Work order

Orden obligatorio: stub → metadata → tests (`test-writer`) → red → implementación.

### 1. Stub — agente principal

Añadir a `BookSearchController`, sin tocar lo que ya tiene:

```apex
/** One book of the gallery. */
public class BookCard {
  @AuraEnabled
  public Id id;
  @AuraEnabled
  public String name;
  @AuraEnabled
  public String coverUrl;
}

/** What a search returns: the real total and at most the first 50 books. */
public class SearchResult {
  @AuraEnabled
  public Integer total = 0;
  @AuraEnabled
  public List<BookCard> books = new List<BookCard>();
}

/**
 * @description Books that match every search word of text and, from task 03, the tag
 * and the language (null or blank = «Todas» / «Todos»). Read-only, in user mode.
 */
@AuraEnabled
public static SearchResult search(String text, String tag, String language) {
  return new SearchResult();
}
```

### 2. Metadata — agente principal

- `force-app/main/default/cspTrustedSites/Google_Books.cspTrustedSite-meta.xml`, a mano:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<CspTrustedSite xmlns="http://soap.sforce.com/2006/04/metadata">
    <context>LEX</context>
    <description
  >Portadas de los libros, desde la API de Google Books</description>
    <endpointUrl>https://books.google.com</endpointUrl>
    <isActive>true</isActive>
    <isApplicableToConnectSrc>false</isApplicableToConnectSrc>
    <isApplicableToFontSrc>false</isApplicableToFontSrc>
    <isApplicableToFrameSrc>false</isApplicableToFrameSrc>
    <isApplicableToImgSrc>true</isApplicableToImgSrc>
    <isApplicableToMediaSrc>false</isApplicableToMediaSrc>
    <isApplicableToStyleSrc>false</isApplicableToStyleSrc>
</CspTrustedSite>
```

- Permission sets: sin cambios (los permisos de clase y de lectura ya están).

### 3. Tests — `test-writer`

Delegar en `test-writer`: se amplía **`BookSearchControllerTest`** (creada en la tarea 01)
con S1–S20, una prueba por criterio de la «Definition of done», llamando a
`BookSearchController.search(text, null, null)` directamente.

Indicaciones para `test-writer`:

- Libros con `Skip_Author_Guard__c = true` y `TestDataFactory.insertDefaultAuthor()` antes
  (crea VV.AA.). Todo libro queda unido a VV.AA., cuyo normalizado es «vv.aa.»: ninguna
  palabra buscada debe aparecer en «vv.aa.» salvo que el test lo quiera.
- Autores reales: un `Book_Author__c` con `Replace_Default_Author__c = true` sustituye a
  VV.AA. en ese libro (como en `BookAuthorTriggerTest`). Rol `Author`.
- Ediciones con `Skip_Copy_Guard__c = true`, `Pages__c`, `Edition_Type__c` (por ejemplo
  `'Pocket'`) y `Languages__c` explícito (el valor por defecto del picklist es `Spanish`).
  Vínculo libro-edición: `Book_Edition__c`; el primero de cada libro queda marcado
  «Por defecto» solo. Ni copias ni baldas.
- Un libro con saga necesita `Saga_Number__c` y no puede tener universo propio.
- Cada test de campo (S1–S7) tiene un libro que cumple solo por ese campo y otro que no
  cumple; se comprueba que sale el primero y no el segundo (Ids de `books` y `total`).
- Los títulos de los libros que no deben salir no contienen la palabra buscada en ningún
  valor normalizado.
- El orden (S19) se fija con `Test.setCreatedDate(id, fecha)` después de insertar. Dos
  libros con el mismo `Normalized_Name__c` y distinto `Name`: por ejemplo «Canción» y
  «Cancion» (los dos normalizan a «cancion»; `Name` ordena «Cancion» antes que «Canción»).
  Dos con el mismo `Name`: dos «Dune» (con VV.AA. no choca la regla de títulos duplicados).
- S20 usa 55 libros que comparten una palabra en el título.
- Se comprueba siempre `total` y los Ids (y su orden cuando importa) de `books`; en S18,
  `coverUrl`.

### Existing tests to adjust

Ninguno. `TextNormalizer` gana un método público nuevo (paso 5) y no cambia lo que ya
hace: `TextNormalizerTest` no se toca. El método nuevo lo cubre `BookSearchControllerTest`
(S11 y el resto de búsquedas con texto). Análisis parcial: el resto de la suite se comprueba en el pre-push.

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)         | Esperado en red     | Por qué                                                                                                 |
| ----------------------- | ------------------- | ------------------------------------------------------------------------------------------------------- |
| S1–S7                   | Rojo en la aserción | El stub devuelve `total` 0 y `books` vacío.                                                             |
| S8                      | Rojo en la aserción | Ídem.                                                                                                   |
| S9                      | Rojo en la aserción | Ídem.                                                                                                   |
| S10                     | Rojo en la aserción | Ídem.                                                                                                   |
| S11                     | Rojo en la aserción | Ídem.                                                                                                   |
| S12                     | Rojo en la aserción | «verne y» no encuentra nada.                                                                            |
| S13                     | Pasa en red         | Guarda negativa: el stub no devuelve nada ni consulta. Atrapa «sin palabras devuelve todos los libros». |
| S14                     | Rojo en la aserción | Solo diez palabras: el stub no encuentra nada.                                                          |
| S15–S17 (`%`, `_`, `\`) | Rojo en la aserción | El stub no encuentra nada.                                                                              |
| S18 (portada)           | Rojo en la aserción | Sin libros no hay `coverUrl`.                                                                           |
| S19 (orden)             | Rojo en la aserción | `books` vacío.                                                                                          |
| S20 (más de 50)         | Rojo en la aserción | `total` 0 y `books` vacío.                                                                              |

No probado:

- Sharing y modo usuario (un libro que no se puede ver no sale; sin lectura falla entera):
  lo hace la plataforma con `with sharing` y `AccessLevel.USER_MODE`.
- Sin acceso a la clase: lo hace la plataforma.
- El comportamiento del LWC (espera de 300 ms, spinner, descarte de respuestas, zona de
  resultados, galería, teclado): sin Jest, fuera del alcance; lo visual se da por bueno si
  el deploy pasa.
- `CspTrustedSite`: metadata; se da por bueno si el deploy pasa.

### 5. Implementación — agente principal

**`TextNormalizer`** (aprobado por el dueño en el plan: se amplía para no copiar la lista
de signos): método público nuevo, sin tocar nada de lo que ya hay:

```apex
/** The word without the SIGNS at its start and end (same signs as titleCase); null stays null. */
public static String stripSigns(String word)
```

Devuelve `null` con `null`; si `leadingSigns + trailingSigns >= length`, `''`; si no, el
`substring` entre los dos, con los privados `leadingSigns` y `trailingSigns`.

**`BookSearchController.search(text, tag, language)`**, con constantes privadas
`MAX_WORDS = 10`, `MIN_WORD_LENGTH = 2`, `PAGE_SIZE = 50` y
`DEFAULT_COVER = '/resource/Default_Cover'`:

1. Palabras: `TextNormalizer.normalizeSearch(text)`; si da `null`, ninguna. Si no, `split(' ')`,
   a cada trozo `TextNormalizer.stripSigns`, se quedan las de `length() >= 2`, en orden, y
   de ellas las 10 primeras.
2. En esta tarea `tag` y `language` no se usan (tarea 03). Sin palabras → devuelve un
   `SearchResult` vacío (`total` 0) sin ninguna consulta.
3. Escape de cada palabra para LIKE, en este orden: `\` → `\\`, `%` → `\%`, `_` → `\_`;
   el patrón es `'%' + escapada + '%'`, siempre como variable bind.
4. Por cada palabra, en orden, tres consultas con `Database.queryWithBinds(soql, binds,
AccessLevel.USER_MODE)`; desde la segunda palabra, cada una lleva además la restricción
   a los candidatos (`Id IN :candidates` en `Book__c`, `Book__c IN :candidates` en las
   otras dos):
   - `SELECT Id FROM Book__c WHERE (Normalized_Name__c LIKE :pattern OR
Saga__r.Normalized_Name__c LIKE :pattern OR Universe__r.Normalized_Name__c LIKE
:pattern OR Saga__r.Universe__r.Normalized_Name__c LIKE :pattern)`
   - `SELECT Book__c FROM Book_Author__c WHERE (Author__r.Normalized_Name__c LIKE :pattern
OR Author__r.Normalized_Alias__c LIKE :pattern)`
   - `SELECT Book__c FROM Book_Edition__c WHERE
Edition__r.Collection__r.Normalized_Name__c LIKE :pattern`

   La unión de los Ids de las tres pasa a ser `candidates`. Si queda vacía, se devuelve
   `SearchResult` vacío sin más consultas.

5. Con `candidates`: una consulta
   `SELECT Id, Name, (SELECT Edition__r.Cover_URL__c FROM Book_Editions__r WHERE
Is_Default__c = true LIMIT 1) FROM Book__c WHERE Id IN :candidates ORDER BY
Normalized_Name__c ASC, Name ASC, CreatedDate ASC LIMIT 50` y otra
   `SELECT COUNT() FROM Book__c WHERE Id IN :candidates`, las dos en modo usuario
   (`Database.queryWithBinds` / `Database.countQueryWithBinds` con
   `AccessLevel.USER_MODE`). El `WHERE` de las dos se construye en un solo método privado,
   para que la tarea 03 le añada los filtros en un solo sitio.
6. Cada libro → `BookCard` con `id`, `name` = `Name` y `coverUrl` = `Cover_URL__c` de su
   vínculo por defecto si no está vacío (`String.isNotBlank`), y `DEFAULT_COVER` si está
   vacío o no hay vínculo. Comentario junto a esa regla: «Misma regla que la fórmula
   Edition__c.Cover__c: si cambia la fórmula, cambia esto».
7. Sin `try/catch`: si una consulta falla (permisos), la excepción llega al LWC (todo o
   nada). Sin SOQL en bucles salvo el de palabras (máximo 10 vueltas, 3 consultas cada una,
   como impone el diseño). Si la plataforma rechaza alguna consulta tal cual está escrita
   aquí, parar y avisar al dueño.

**LWC `bookSearch`** (amplía lo de la tarea 01):

- Criterio activo, calculado en el cliente para mostrar u ocultar la zona sin esperar al
  servidor (aprobado por el dueño en el plan): una función `countSearchWords(text)` que hace
  lo mismo que el paso 1 en Apex salvo el plegado de tildes (no cambia longitudes): colapsa
  espacios y recorta; minúsculas; parte por espacios; si hay 2 o más trozos y el primero es
  un artículo (`el`, `la`, `los`, `las`, `lo`, `un`, `una`, `unos`, `unas`), lo quita; a
  cada trozo le quita al principio y al final los signos `"` `'` `(` `)` `[` `]` `«` `»` `¿`
  `¡` `,` `.` `:` `;` `!` `?` `…`; cuenta los de 2 o más caracteres, hasta 10. Comentario:
  «Espejo de TextNormalizer.normalizeSearch / stripSigns y de BookSearchController: si
  cambian, cambia esto». En esta tarea, criterio activo = `countSearchWords(text) > 0`.
- Al cambiar la caja (`onchange` de `lightning-input`, en cada pulsación): se cancela la
  espera pendiente. Si no hay criterio activo: se invalida cualquier búsqueda en curso
  (contador de peticiones), se oculta la zona y se vacían resultado y error. Si lo hay: se
  programa la búsqueda a los 300 ms (`setTimeout`, con
  `// eslint-disable-next-line @lwc/lwc/no-async-operation`).
- Búsqueda: `id = ++requestId`; `loading = true`; llamada imperativa a
  `search({ text, tag: null, language: null })`. Al responder, solo si `id === requestId`:
  guarda el resultado, quita el error y `loading = false`. Si falla, solo si
  `id === requestId`: `error = true`, `loading = false` (el resultado anterior se conserva
  pero no se muestra mientras haya error). Nunca se muestra ni se registra el detalle.
- Zona de resultados, visible solo con criterio activo, debajo de los controles dentro de
  la `lightning-card`, en un `div` con `slds-is-relative`, en este orden:
  1. `lightning-spinner` (`alternative-text` «Cargando», `size` `medium`) mientras
     `loading`.
  2. Si hay error: `<div class="slds-notify slds-notify_alert slds-alert_error"
role="alert">` con «No se ha podido hacer la búsqueda. Inténtalo de nuevo.».
     Si no hay error y ya hay resultado: contador, `total` 0 → «Ningún libro coincide»,
     1 → «1 libro», más → «N libros» con N en cifras sin separador de miles. Antes de la
     primera respuesta (resultado nulo) no hay contador, solo spinner y botón.
  3. `lightning-button` «Borrar búsqueda» (variante `neutral`), siempre que la zona se ve.
  4. Si no hay error y `total > 50`: «Se muestran los 50 primeros. Escribe algo más
     concreto o usa los filtros para acotar.»
  5. Si no hay error: la galería.
- «Borrar búsqueda»: cancela la espera, invalida la búsqueda en curso, texto `''`, Etiqueta
  y Idioma `__all__`, resultado nulo, sin error, zona oculta.
- Galería: `lightning-layout` `multiple-rows`; cada libro en un `lightning-layout-item`
  `size="6"` `medium-device-size="3"` `large-device-size="2"` con `padding="around-small"`.
  Dentro, un único `<a>` que envuelve portada y título, con `href`
  `/lightning/r/Book__c/{id}/view` y un `onclick` que hace `preventDefault` y navega con
  `NavigationMixin.Navigate` a `standard__recordPage` (`recordId`, `objectApiName`
  `Book__c`, `actionName` `view`), en la misma pestaña. Al ser un `<a>` con `href`, se
  alcanza con el tabulador y se abre con Intro.
  - `<img src={coverUrl} alt={name}>` con una clase propia en `bookSearch.css`:
    `display: block; width: 100%; aspect-ratio: 2 / 3; object-fit: cover;`. Sin colores.
  - Debajo, el título (`name`) en un `<p>` con `slds-m-top_x-small`, sin clases de
    truncado: se parte en varias líneas.
- `disconnectedCallback`: cancela la espera pendiente.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`BookSearchControllerTest`, todas con `search(text, null, null)`):

- [ ] S1 — Título: «Misteriosa» → sale «La Isla Misteriosa» y no «El Faro».
- [ ] S2 — Nombre de autor: el libro A tiene de autor a «Julio Verne»; el B, a otro autor.
      «verne» → A, no B.
- [ ] S3 — Alias de autor: el autor de A tiene alias «Cervantes»; «cervantes» → A, no B.
- [ ] S4 — Saga: A está en la saga «Mundodisco»; «mundodisco» → A, no B.
- [ ] S5 — Universo propio: A (sin saga) tiene universo propio «Cosmere»; «cosmere» → A,
      no B.
- [ ] S6 — Universo de la saga: A está en una saga cuyo universo es «Cosmere» (A sin
      universo propio); «cosmere» → A, no B.
- [ ] S7 — Colección: una edición de A está en la colección «Austral»; «austral» → A, no B.
- [ ] S8 — En medio: «steri» → «La Isla Misteriosa».
- [ ] S9 — Palabras en campos distintos: «La Isla Misteriosa» de Julio Verne, «La Isla del
      Tesoro» de otro autor y «Viaje al Centro de la Tierra» de Julio Verne. «verne isla» →
      solo el primero; `total` 1.
- [ ] S10 — Normalizado: «La ÍSLA» → «La Isla Misteriosa» (mayúsculas, tilde y artículo
      inicial del texto no lo impiden).
- [ ] S11 — Signos: «verne,» → el libro de Julio Verne; «¿misteriosa?» → «La Isla
      Misteriosa».
- [ ] S12 — Palabras cortas: «verne y» → el libro de Julio Verne (ningún valor
      normalizado de ese libro contiene «y»).
- [ ] S13 — Sin palabras ni filtros: hay libros; «a» → `total` 0, `books` vacío y
      `Limits.getQueries()` no sube durante la llamada.
- [ ] S14 — Diez palabras: «La Isla Misteriosa» de Julio Verne; texto con 10 palabras que
      cumple ese libro (repitiendo, por ejemplo, «isla» y «verne») seguidas de una undécima
      «zzzz» que no cumple ningún libro → sale el libro.
- [ ] S15 — `%` literal: «100% Real» y «1000 Real»; «100%» → solo el primero.
- [ ] S16 — `_` literal: «Archivo_Secreto» y «ArchivoXSecreto»; «o_s» → solo el primero.
- [ ] S17 — `\` literal: «Barra\Invertida» y «Barra Invertida»; «a\i» → solo el primero, sin
      excepción. (Si falla, parar y avisar al dueño.)
- [ ] S18 — Portada: A tiene dos ediciones; la del vínculo por defecto con `Cover_URL__c`
      `https://books.google.com/a.jpg` y la otra con `https://books.google.com/b.jpg`;
      B tiene una edición sin `Cover_URL__c`; C no tiene ediciones. Una palabra que cumplen
      los tres → `coverUrl` de A `https://books.google.com/a.jpg`, de B y C
      `/resource/Default_Cover`.
- [ ] S19 — Orden: libros que cumplen la misma palabra: «Zeta Prueba», «Cancion Prueba»,
      «Canción Prueba» y dos «Dune Prueba» (el creado después con `CreatedDate` más
      antigua). → orden «Cancion…», «Canción…», el «Dune…» más antiguo, el otro «Dune…»,
      «Zeta…».
- [ ] S20 — Más de 50: 55 libros cumplen la palabra → `total` 55 y `books` con 50, que son
      los 50 primeros del orden.

Metadata (revisión del diff):

- [ ] `CspTrustedSite` `Google_Books` como se describe; permission sets sin cambios.
- [ ] `TextNormalizer`: solo el método nuevo `stripSigns`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Filtros Etiqueta e Idioma en la búsqueda y búsqueda al cambiar un desplegable: tarea 03.
- Cambiar cómo se calculan los normalizados, `normalizeSearch` o `titleCase`.
- Transformar `http://` en `https://` o tocar `Cover_URL__c`.
- Otros `CspTrustedSite`; las regiones `region2` y `region3`; tests de Jest;
  `docs/behaviour/` (tarea 04).
