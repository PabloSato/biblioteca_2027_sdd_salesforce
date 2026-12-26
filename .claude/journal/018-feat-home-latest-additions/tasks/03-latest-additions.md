# Task 03 — «Últimos añadidos» en la home

Branch: feat/home-latest-additions
Depends on: 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Poner en la región ancha (`region2`) de `Library_Home` el LWC `latestAdditions`, con tres
pestañas (Libros, Ediciones, Copias) que muestran los 10 registros más recientes de cada
objeto como galería de portadas, con los datos del controlador `LatestAdditionsController`.

## Context (spec slice)

Copiado del spec (`018-spec.md`). El ejecutor no necesita abrir el spec.

### LWC «Últimos añadidos»

- Título «Últimos añadidos» y tres pestañas, en este orden: «Libros», «Ediciones» y
  «Copias». Al entrar en la home se ve «Libros».
- Cada pestaña muestra los 10 registros más recientes de su objeto (`Book__c`, `Edition__c`,
  `Copy__c`) por fecha de creación (`CreatedDate`), del más nuevo al más antiguo; a igual
  fecha de creación, primero el de Id mayor. Cada copia es una tarjeta propia, aunque haya
  varias de la misma edición o del mismo libro.
- Galería en rejilla que se adapta al ancho. Cada tarjeta: portada vertical (proporción 2:3)
  y el texto debajo, con el mismo aspecto que los resultados del buscador. Las columnas
  siguen la misma regla que el buscador, según el tamaño de la pantalla (no el ancho de la
  región): 2 tarjetas por fila en teléfono, 4 en tableta y 6 en escritorio. En escritorio
  las portadas salen algo más pequeñas que en el buscador, porque la región ancha no ocupa
  toda la pantalla; el propietario lo acepta. El texto se muestra entero, como en el
  buscador.
- Pestaña «Libros»: la portada de la edición marcada «Por defecto» del libro y el título del
  libro. Al pulsar, se abre la ficha del libro. Si el libro tuviera dos vínculos marcados
  (solo posible tras restaurar desde la papelera), vale la portada de cualquiera de los dos,
  como en el buscador.
- Pestaña «Ediciones»: la portada y el nombre de la edición. Al pulsar, se abre la ficha de
  la edición.
- Pestaña «Copias»: la portada de su edición y un texto. Si la edición está vinculada a
  exactamente un libro, el título de ese libro. Si está vinculada a varios (antología) o a
  ninguno (solo posible por la excepción de carga con `Skip_Copy_Guard__c`), el nombre de la
  edición. Al pulsar, se abre la ficha de la copia.
- Portada: la URL de portada (`Cover_URL__c`) de la edición. Sin URL de portada, o si el
  libro no tiene ediciones, la imagen por defecto (static resource `Default_Cover`). Es la
  misma regla que el campo fórmula `Edition__c.Cover__c` y que el buscador.
- Pestaña sin registros: en lugar de la galería, un texto. «Libros»: «Todavía no hay
  libros.»; «Ediciones»: «Todavía no hay ediciones.»; «Copias»: «Todavía no hay copias.».
  Las tres pestañas se siguen viendo y se puede cambiar entre ellas.
- Error al cargar: cada pestaña cuyos datos no se hayan podido cargar muestra, en lugar de
  la galería, un aviso rojo de error (mismo estilo que los del buscador) con «No se han
  podido cargar los últimos añadidos. Inténtalo de nuevo.». El detalle del error no se
  enseña ni se registra. No hay botón de reintentar: se reintenta al recargar la página o
  al volver a entrar en la home. «Añadir» no se ve afectado.
- Solo lectura y con los permisos del usuario, como el buscador: nunca escribe nada, y cada
  pestaña muestra los 10 más recientes de entre los registros que el usuario puede ver. Si
  el usuario no puede leer un objeto o un campo necesario, esa pestaña muestra el aviso de
  error. (Hoy solo hay un usuario, el propietario, con `LibraryManager`, que lee los cuatro
  objetos.)
- Los datos se cargan cada vez que el componente se pone en marcha. No se pide que la
  galería se actualice sola: para ver un registro recién creado basta con recargar la
  página.
- Nombres (propietario): LWC `latestAdditions`, etiqueta «Últimos añadidos»; controlador
  Apex `LatestAdditionsController`.
- Acceso a la clase nueva solo en `LibraryManager` (lección de la rama 016: `LibraryReader`
  no puede tener `classAccesses`; tampoco tiene la pestaña de la home).
- Fuera del alcance: cambios en `bookSearch` y su controlador; cambios en objetos, campos,
  triggers o `BookService`; refresco automático de la galería.

### Lo que ya existe

- `Library_Home` usa la plantilla `c:appHomeHeaderTwoColumnsRightSidebar` (tarea 02):
  `region1` con `bookSearch`, `region2` y `region3` vacías, sin `<mode>`.
- `BookSearchController` (modelo a seguir): `with sharing`, consultas en modo usuario,
  constante `DEFAULT_COVER = '/resource/Default_Cover'`, y la portada de un libro sale de la
  subconsulta `(SELECT Edition__r.Cover_URL__c FROM Book_Editions__r WHERE Is_Default__c = true LIMIT 1)`:
  si no hay vínculo o la URL está en blanco, `DEFAULT_COVER`.
- LWC `bookSearch` (modelo de aspecto): galería con `lightning-layout multiple-rows`;
  cada tarjeta un `lightning-layout-item` `size="6"` `medium-device-size="3"`
  `large-device-size="2"` `padding="around-small"` con
  `<a href={href} data-id={id} onclick={…}>`, `<img class="cover" src={coverUrl} alt={name} />`
  y `<p class="slds-var-m-top_x-small">{name}</p>`; `bookSearch.css` define `.cover`
  (`display: block; width: 100%; aspect-ratio: 2 / 3; object-fit: cover;`). El aviso de
  error es `<div class="slds-notify slds-notify_alert slds-alert_error" role="alert">`.
  Navega con `NavigationMixin` a `standard__recordPage` (`actionName` `view`) con
  `event.preventDefault()`; `href` `/lightning/r/<Objeto>/<Id>/view`.
- Jest: `bookSearch/__tests__/bookSearch.test.js` tiene el patrón de mocks de Apex
  (`jest.mock(…, () => ({ default: jest.fn() }), { virtual: true })`), el mock propio de
  `lightning/navigation` con `navigate` (el stub de `sfdx-lwc-jest` no registra las
  llamadas) y `flushPromises`.
- `LibraryManager`: `classAccesses` solo con `BookSearchController`; lee `Book__c`,
  `Edition__c`, `Copy__c` y `Book_Edition__c` (y `Edition__c.Cover_URL__c`,
  `Book_Edition__c.Is_Default__c`).

## Work order

Orden obligatorio: stub de la clase → metadata, permisos y LWC → tests de Apex
(`test-writer`) → red → implementación del controlador → Jest. El stub va primero porque el
LWC importa sus métodos y el permission set nombra la clase.

### 1. Stub de la clase — agente principal

`sf apex generate class --name LatestAdditionsController --output-dir force-app/main/default/classes`.
Contenido del `.cls`, exactamente:

```apex
/**
 * @description Read-only controller of the latestAdditions LWC (Library_Home page): the
 * 10 newest books, editions and copies. Runs with the user's sharing and in user mode: it
 * never writes anything.
 */
public with sharing class LatestAdditionsController {
  /** One card of a gallery: the record, its text and its cover. */
  public class Card {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String coverUrl;
  }

  /** @description The 10 newest books, newest first, with the cover of their default edition. */
  @AuraEnabled
  public static List<Card> getLatestBooks() {
    return new List<Card>();
  }

  /** @description The 10 newest editions, newest first, with their cover. */
  @AuraEnabled
  public static List<Card> getLatestEditions() {
    return new List<Card>();
  }

  /** @description The 10 newest copies, newest first, with the cover of their edition. */
  @AuraEnabled
  public static List<Card> getLatestCopies() {
    return new List<Card>();
  }
}
```

### 2. Metadata, permisos y LWC — agente principal

**Permission set `LibraryManager`**: `classAccesses` `LatestAdditionsController` /
`enabled` `true`, justo después del de `BookSearchController` (orden alfabético). Nada más
cambia. `LibraryReader` no cambia.

**FlexiPage `Library_Home`**: en `region2`, un `itemInstances` con
`componentInstance` `componentName` `latestAdditions` e `identifier` `latestAdditions`
(mismo formato que `bookSearch` en `region1`). Nada más cambia.

**LWC `latestAdditions`** — `force-app/main/default/lwc/latestAdditions/` con
`latestAdditions.html`, `latestAdditions.js`, `latestAdditions.css`,
`latestAdditions.js-meta.xml` y `__tests__/latestAdditions.test.js`.

`latestAdditions.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>68.0</apiVersion>
    <isExposed>true</isExposed>
    <masterLabel>Últimos añadidos</masterLabel>
    <targets>
        <target>lightning__AppPage</target>
    </targets>
    <targetConfigs>
        <targetConfig targets="lightning__AppPage">
            <supportedFormFactors>
                <supportedFormFactor type="Large" />
                <supportedFormFactor type="Small" />
            </supportedFormFactors>
        </targetConfig>
    </targetConfigs>
</LightningComponentBundle>
```

Comportamiento:

- Raíz: `lightning-card` con `title` «Últimos añadidos». Dentro, `lightning-tabset` sin
  `active-tab-value` (la primera pestaña es la activa al entrar), con tres `lightning-tab`
  en este orden: `label` «Libros» (`value` `books`), «Ediciones» (`value` `editions`),
  «Copias» (`value` `copies`).
- `connectedCallback`: deja las tres pestañas sin datos, sin vacío y sin error, y lanza las
  tres llamadas imperativas, independientes entre sí y sin parámetros:
  `getLatestBooks` → «Libros», `getLatestEditions` → «Ediciones», `getLatestCopies` →
  «Copias». Sin `@wire` ni caché. Nada se guarda entre visitas.
- Contenido de cada pestaña, según su propia llamada:
  - Mientras no ha respondido: nada (ni galería, ni texto, ni aviso; sin spinner).
  - Si falla: solo el aviso
    `<div class="slds-notify slds-notify_alert slds-alert_error" role="alert">` con el
    texto «No se han podido cargar los últimos añadidos. Inténtalo de nuevo.». El error no
    se muestra ni se registra en consola. Las otras pestañas no cambian.
  - Si devuelve una lista vacía: solo un `<p>` con «Todavía no hay libros.» /
    «Todavía no hay ediciones.» / «Todavía no hay copias.».
  - Si devuelve tarjetas: la galería, una tarjeta por elemento en el orden recibido, sin
    reordenar ni recortar, idéntica a la del buscador (marcado de «Lo que ya existe»):
    `href` `/lightning/r/Book__c/<id>/view` en «Libros», `/lightning/r/Edition__c/<id>/view`
    en «Ediciones» y `/lightning/r/Copy__c/<id>/view` en «Copias»; `img` con
    `src` = `coverUrl` y `alt` = `name`; el texto es `name`.
- Al pulsar una tarjeta: `event.preventDefault()` y navegación con `NavigationMixin` a
  `{ type: "standard__recordPage", attributes: { recordId: <id>, objectApiName: <objeto>, actionName: "view" } }`,
  con `objectApiName` `Book__c`, `Edition__c` o `Copy__c` según la pestaña.
- `latestAdditions.css`: la misma regla `.cover` que `bookSearch.css`. Sin colores propios.

### 3. Tests de Apex — `test-writer`

Delegar en `test-writer`: clase nueva **`LatestAdditionsControllerTest`**, un test por
criterio C1–C7 de la «Definition of done», llamando a los métodos estáticos del
controlador directamente. Indicaciones:

- Datos: `TestDataFactory.insertDefaultAuthor()`; libros con `Skip_Author_Guard__c = true`;
  ediciones con `Skip_Copy_Guard__c = true` (y `Pages__c`, `Edition_Type__c` como en el
  resto de tests); copias con `Edition__c` y `Shelf__c` (casa → habitación → estantería →
  balda, como en `CopyTriggerTest`).
- Fechas: `Test.setCreatedDate` con fechas distintas para fijar el orden; en el empate, dos
  registros con la misma fecha (la más reciente): primero el que se insertó después (Id
  mayor).
- Portada por defecto: el valor exacto `/resource/Default_Cover`.
- C7: usuario de prueba con el perfil `Minimum Access - Salesforce` y sin permission set
  (patrón de usuario de `BookEditionTriggerTest.managerCreatingMarkedLinkMovesTheMark`);
  con `System.runAs`, cada uno de los tres métodos lanza una excepción (cualquiera).

### Existing tests to adjust

Ninguno: la clase es nueva y no cambia código existente.

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)                  | Esperado en red     | Por qué                                                       |
| -------------------------------- | ------------------- | ------------------------------------------------------------- |
| C1 — libros: 10 más recientes    | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C2 — libros: portada             | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C3 — ediciones: 10 más recientes | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C4 — ediciones: portada          | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C5 — copias: 10 más recientes    | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C6 — copias: texto y portada     | Rojo en la aserción | El stub devuelve una lista vacía.                             |
| C7 — sin permisos, error         | Rojo en la aserción | El stub no consulta nada, así que no lanza ninguna excepción. |

No probado (Apex):

- Sin registros devuelve una lista vacía: no hay rama propia para ello.
- Solo lectura (sin DML) y `with sharing`: revisión del código.
- Dos vínculos marcados tras restaurar: vale cualquiera, no hay decisión que probar.

### 5. Implementación del controlador — agente principal

Las tres consultas en modo usuario (`WITH USER_MODE`), `ORDER BY CreatedDate DESC, Id DESC LIMIT 10`.
Sin `try/catch`: si una consulta falla (sin acceso al objeto o a un campo), la excepción
llega al LWC. Una constante `DEFAULT_COVER = '/resource/Default_Cover'` y un método privado
para la portada: `Cover_URL__c` si no está en blanco, si no `DEFAULT_COVER` (comentario
como en `BookSearchController`: misma regla que la fórmula `Edition__c.Cover__c`).

- `getLatestBooks`: `SELECT Id, Name, (SELECT Edition__r.Cover_URL__c FROM Book_Editions__r WHERE Is_Default__c = true LIMIT 1) FROM Book__c WITH USER_MODE ORDER BY CreatedDate DESC, Id DESC LIMIT 10`.
  Tarjeta: `id`, `name` = `Name`, `coverUrl` = portada del vínculo (o `DEFAULT_COVER` si no
  hay vínculo).
- `getLatestEditions`: `SELECT Id, Name, Cover_URL__c FROM Edition__c …`. Tarjeta: `id`,
  `name` = `Name`, `coverUrl` = portada.
- `getLatestCopies`: `SELECT Id, Edition__c, Edition__r.Name, Edition__r.Cover_URL__c FROM Copy__c …`;
  después, una sola consulta `SELECT Edition__c, Book__r.Name FROM Book_Edition__c WHERE Edition__c IN :editionIds WITH USER_MODE`
  para contar los libros de cada edición. Tarjeta: `id` de la copia; `name` = el título del
  libro si la edición tiene exactamente un Libro-Edición, si no `Edition__r.Name`;
  `coverUrl` = portada de la edición.

### 6. Jest — agente principal

`__tests__/latestAdditions.test.js`, con los mocks de los tres métodos de Apex y el mock de
`lightning/navigation` de `bookSearch.test.js`. Los resultados esperados salen de este
documento, no del código: si un test falla porque el componente no cumple, se corrige el
componente. Un test por criterio J1–J6 (los que valen para las tres pestañas, con
`test.each` sobre las tres). Ejecutar solo este componente (anunciarlo y esperar
aprobación): `npx sfdx-lwc-jest -- force-app/main/default/lwc/latestAdditions`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`LatestAdditionsControllerTest`):

- [ ] C1 — Libros, orden y límite: 12 libros con fechas de creación distintas salvo los dos
      más recientes, que comparten fecha → `getLatestBooks()` devuelve 10 tarjetas: primero
      el de Id mayor de los dos empatados, después el otro y luego los demás del más nuevo
      al más antiguo; los dos más antiguos no salen. Cada tarjeta trae el `id` y el `Name`
      del libro.
- [ ] C2 — Libros, portada: un libro cuyo vínculo marcado «Por defecto» es de una edición con
      URL de portada (y otro vínculo sin marcar, de otra edición con otra URL) → esa URL; un
      libro cuyo vínculo marcado es de una edición sin URL → `/resource/Default_Cover`; un
      libro sin ediciones → `/resource/Default_Cover`.
- [ ] C3 — Ediciones, orden y límite: como C1 con 12 ediciones y `getLatestEditions()`;
      cada tarjeta trae el `id` y el `Name` de la edición.
- [ ] C4 — Ediciones, portada: con URL → esa URL; sin URL → `/resource/Default_Cover`.
- [ ] C5 — Copias, orden y límite: como C1 con 12 copias y `getLatestCopies()`, varias de la
      misma edición: cada copia es una tarjeta propia con su `id`.
- [ ] C6 — Copias, texto y portada: copia de una edición con un solo libro → título del
      libro; de una edición con dos libros → nombre de la edición; de una edición sin libros
      → nombre de la edición. Portada: la URL de su edición, o `/resource/Default_Cover` si
      la edición no tiene URL.
- [ ] C7 — Sin permisos: un usuario `Minimum Access - Salesforce` sin permission set → cada
      uno de los tres métodos lanza una excepción.

LWC (`latestAdditions.test.js`, Jest):

- [ ] J1 — Al montarlo: título «Últimos añadidos»; tres pestañas «Libros», «Ediciones»,
      «Copias» en ese orden; el `lightning-tabset` no fija otra pestaña activa, así que la
      activa es «Libros»; cada uno de los tres métodos de Apex se ha llamado una vez.
- [ ] J2 — Galería (por pestaña): con tarjetas recibidas, una tarjeta por elemento en el
      mismo orden, con `img` `src` = `coverUrl`, `alt` = `name`, el texto `name` y el
      `href` de la ficha de su objeto (`Book__c`, `Edition__c`, `Copy__c`).
- [ ] J3 — Navegación (por pestaña): pulsar una tarjeta navega a `standard__recordPage` con
      su `recordId`, el `objectApiName` de la pestaña y `actionName` `view`.
- [ ] J4 — Vacío (por pestaña): con lista vacía se ve su texto («Todavía no hay libros.» /
      «Todavía no hay ediciones.» / «Todavía no hay copias.») y ninguna tarjeta.
- [ ] J5 — Error (por pestaña): si su llamada falla, esa pestaña muestra solo el aviso con
      `role="alert"` y el texto exacto, sin tarjetas; las otras dos pestañas muestran sus
      tarjetas.
- [ ] J6 — Antes de responder: mientras las llamadas no han respondido, ninguna pestaña
      muestra tarjetas, texto de vacío ni aviso.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/latestAdditions` en verde, leída la
      salida entera.

Metadata (revisión del diff):

- [ ] `LibraryManager` solo gana el `classAccesses` de `LatestAdditionsController`;
      `LibraryReader` sin cambios.
- [ ] `Library_Home` solo gana `latestAdditions` en `region2`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- LWC «Añadir» y `region3` (tarea 04).
- `bookSearch`, `BookSearchController`, objetos, campos, triggers, `BookService`.
- Refresco automático de la galería, botón de reintentar, spinner.
- `LibraryReader`; `docs/behaviour/` (tarea 05).
