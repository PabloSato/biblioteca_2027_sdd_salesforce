# Task 01 — home-page

Branch: feat/home-book-search
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

La app Biblioteca abre siempre en una página nueva «Inicio» (App Page `Library_Home`, primera
pestaña, escritorio y móvil) con el componente `bookSearch`: título, caja de texto y los
desplegables Etiqueta e Idioma con sus valores leídos de la org por `BookSearchController`.
En esta tarea todavía no se busca nada (tareas 02 y 03).

## Context (spec slice)

Copiado del spec (`016-spec.md`). El ejecutor no necesita abrir el spec.

### Objetivo de la feature

Encontrar un libro desde la página de inicio de la app Biblioteca, en escritorio y en
móvil: una página nueva, creada desde cero y que pasa a ser la primera pestaña de la app,
con un buscador de libros en la cabecera que muestra los resultados como galería de
portadas.

### Página, pestaña y app

- Una FlexiPage de tipo App Page (no Home: las Home son solo de escritorio), con cabecera,
  sección ancha a la izquierda y sección estrecha a la derecha. Solo la cabecera lleva
  contenido (el buscador). Vale para escritorio y teléfono; en el teléfono las regiones
  salen en una sola columna. Las secciones ancha y estrecha quedan vacías.
- Un CustomTab que apunta a esa FlexiPage, como primera pestaña de la app Biblioteca. Nada
  de `standard-home` ni de `actionOverrides` en la app.
- La app Biblioteca visible en escritorio y en móvil (form factors Large y Small; ya los
  tiene hoy).
- La app deja de recordar la última pestaña (`isNavTabPersistenceDisabled` = true): al
  abrirla se abre siempre en la primera pestaña, la del buscador.
- Nombres (decididos por el dueño): FlexiPage `Library_Home`, etiqueta «Inicio»; CustomTab
  `Library_Home`, etiqueta «Inicio», icono `Custom55: Books`; LWC `bookSearch`; clase Apex
  `BookSearchController`.
- `LibraryManager`: acceso a la clase `BookSearchController` y pestaña `Library_Home` con
  visibilidad `Visible`. `LibraryReader` NO recibe nada: su licencia
  (`SalesforceAPIIntegrationPsl`) no admite `classAccesses` y el dueño decidió no darle
  tampoco la pestaña (decisión del 2026-12-25, en el log).
- Plantilla: la de App Page con cabecera y dos columnas con la estrecha a la DERECHA. Su
  nombre NO está confirmado. Conocidas en repos reales:
  `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` y
  `flexipage:appHomeTemplateHeaderTwoColumnsEqualWidth`, con regiones `region1`, `region2`
  y `region3`. El nombre se comprueba en un viaje a la org que ya esté previsto, sin añadir
  otro; si no existe, se pregunta al dueño antes de elegir otra.
- El LWC declara target `lightning__AppPage` y `supportedFormFactors` Large y Small.

### Controles (los de esta tarea)

- El componente tiene el título «Buscar libros», encima de los controles.
- Caja de texto con la etiqueta «Título, autor, saga, universo o colección».
- Desplegable «Etiqueta»: selección única; primera opción «Todas» y después los valores
  activos del picklist `Book__c.Tags__c`, con su etiqueta, en el orden definido en la org.
- Desplegable «Idioma»: selección única; primera opción «Todos» y después los valores
  activos del picklist `Edition__c.Languages__c`, con su etiqueta, en el orden definido en
  la org.
- Cada vez que se abre la página (también al volver desde la ficha de un libro, con
  «atrás» o con la pestaña «Inicio»): caja vacía, Etiqueta en «Todas», Idioma en «Todos» y
  sin resultados. No se guarda la última búsqueda.
- Escritorio: una fila con la caja (la mitad del ancho) y, a su lado, Etiqueta e Idioma
  (un cuarto del ancho cada uno).
- Teléfono: uno debajo de otro, cada uno a todo lo ancho, en el orden caja, Etiqueta,
  Idioma.
- Si no se pueden cargar los valores de los desplegables, Etiqueta e Idioma quedan solo con
  «Todas» / «Todos», y debajo de los controles se ve un aviso con el estilo de error
  estándar de SLDS y el texto «No se han podido cargar las etiquetas y los idiomas.». La
  caja de texto sigue funcionando (buscará desde la tarea 02).
- El detalle técnico del error nunca se muestra en pantalla.
- Valores de Etiqueta e Idioma: los de los picklists `Book__c.Tags__c` (global value set
  `Tag`) y `Edition__c.Languages__c` (global value set `Language`), leídos de la org, nunca
  escritos en el código. Salen de la descripción de los picklists, sin SOQL.
- Componentes `lightning-*` antes que HTML propio; estilos SLDS sin colores a mano.

### Permisos

- Sin acceso a la clase `BookSearchController`, el componente no puede cargar los valores
  (se ve el aviso de arriba). Con `LibraryManager` tiene acceso; `LibraryReader` no.

### Lo que ya existe

- `Library.app-meta.xml`: `formFactors` Small y Large, `isNavTabPersistenceDisabled` false,
  sin `actionOverrides` ni `profileActionOverrides`, sin `standard-home`; primera pestaña
  hoy `Book__c`.
- `LibraryManager` no tiene ninguna entrada `classAccesses`; sus `tabSettings` van en orden
  alfabético de pestaña (`Author__c` … `Universe__c`), todas `Visible`.
- `LibraryReader` no tiene `classAccesses` ni `tabSettings`; su licencia es
  `SalesforceAPIIntegrationPsl`.
- `force-app/main/default/lwc/` existe y está vacía. No hay FlexiPages de tipo App Page ni
  pestañas de FlexiPage.

## Work order

Orden obligatorio: stub de la clase → metadata y LWC → tests (`test-writer`) → red →
implementación. El stub va primero porque el LWC importa `getFilterOptions` y los
permission sets nombran la clase: sin ella, el dry-run del red fallaría.

### 1. Stub de la clase — agente principal

Generar con
`sf apex generate class --name BookSearchController --output-dir force-app/main/default/classes`
(crea el `.cls` y su `-meta.xml`). Contenido del `.cls`, exactamente:

```apex
/**
 * @description Read-only controller of the bookSearch LWC (Library_Home page).
 * Runs with the user's sharing and in user mode: it never writes anything.
 */
public with sharing class BookSearchController {
  /** One value of a dropdown: its label and its API value. */
  public class Option {
    @AuraEnabled
    public String label;
    @AuraEnabled
    public String value;

    public Option(String label, String value) {
      this.label = label;
      this.value = value;
    }
  }

  /** The values of the Etiqueta and Idioma dropdowns, without «Todas» / «Todos». */
  public class FilterOptions {
    @AuraEnabled
    public List<Option> tags = new List<Option>();
    @AuraEnabled
    public List<Option> languages = new List<Option>();
  }

  /**
   * @description Active values of Book__c.Tags__c and Edition__c.Languages__c, in the
   * org's order, read from the field describe (no SOQL).
   */
  @AuraEnabled
  public static FilterOptions getFilterOptions() {
    return new FilterOptions();
  }
}
```

### 2. Metadata y LWC — agente principal (antes de los tests y del red)

Todo escrito a mano, como los ficheros existentes de `force-app/` (no hay generador con solo
flags para FlexiPage, CustomTab de FlexiPage ni LWC sin tests).

**LWC `bookSearch`** — `force-app/main/default/lwc/bookSearch/`, con `bookSearch.html`,
`bookSearch.js`, `bookSearch.js-meta.xml` (y `bookSearch.css` desde la tarea 02, si hace
falta). Sin carpeta `__tests__` (Jest fuera del alcance). `bookSearch.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>68.0</apiVersion>
    <isExposed>true</isExposed>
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

Comportamiento del LWC en esta tarea:

- Raíz: `lightning-card` con `title` «Buscar libros». Dentro, los controles en un
  `lightning-layout` con `multiple-rows`:
  - `lightning-layout-item` `size="12"` `medium-device-size="6"` con `lightning-input`
    `type="search"` y `label` «Título, autor, saga, universo o colección»;
  - `lightning-layout-item` `size="12"` `medium-device-size="3"` con `lightning-combobox`
    `label` «Etiqueta»;
  - `lightning-layout-item` `size="12"` `medium-device-size="3"` con `lightning-combobox`
    `label` «Idioma».
  - Cada item con `padding="horizontal-small"`, para que no se peguen.
- Opciones: «Todas» y «Todos» son la primera opción de su desplegable, con el valor
  centinela `__all__` (ningún valor de `Tag` ni `Language` lo usa); detrás, las opciones de
  `getFilterOptions` (`tags` → Etiqueta, `languages` → Idioma), con `label` y `value` tal
  cual llegan.
- Estado inicial, puesto en `connectedCallback` (así se repite cada vez que el componente se
  monta, también al volver a la página): texto `''`, Etiqueta `__all__`, Idioma `__all__`,
  sin resultados, sin aviso. En el mismo `connectedCallback`, llamada imperativa a
  `getFilterOptions` (sin `@wire` ni caché). No se guarda nada entre visitas (ni
  `sessionStorage`, ni `localStorage`, ni parámetros de URL).
- Si `getFilterOptions` falla: los desplegables se quedan solo con «Todas» / «Todos» y,
  debajo de los controles (fuera del `lightning-layout`, dentro de la card), se ve
  `<div class="slds-notify slds-notify_alert slds-alert_error" role="alert">` con el texto
  «No se han podido cargar las etiquetas y los idiomas.». Ni el mensaje ni el detalle del
  error se muestran ni se registran en consola.
- Cambiar la caja o los desplegables solo guarda el valor en el estado del componente; en
  esta tarea no se busca.
- Sin CSS propio con colores; solo clases SLDS.

**FlexiPage** — `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`
(sin `<mode>` en las regiones: es una página nueva sin plantilla padre):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">
    <flexiPageRegions>
        <itemInstances>
            <componentInstance>
                <componentName>bookSearch</componentName>
                <identifier>bookSearch</identifier>
            </componentInstance>
        </itemInstances>
        <name>region1</name>
        <type>Region</type>
    </flexiPageRegions>
    <flexiPageRegions>
        <name>region2</name>
        <type>Region</type>
    </flexiPageRegions>
    <flexiPageRegions>
        <name>region3</name>
        <type>Region</type>
    </flexiPageRegions>
    <masterLabel>Inicio</masterLabel>
    <template>
        <name>flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar</name>
    </template>
    <type>AppPage</type>
</FlexiPage>
```

La plantilla `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar` es la que aprobó el
dueño en el plan como primer intento (nombre sin confirmar). `region1` es la cabecera. El
deploy solo confirma que la plantilla y las regiones existen, no en qué lado queda la
columna estrecha: eso lo ve el dueño en la revisión final. Si el dry-run la rechaza, parar y
preguntar.

**CustomTab** — `force-app/main/default/tabs/Library_Home.tab-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<CustomTab xmlns="http://soap.sforce.com/2006/04/metadata">
    <flexiPage>Library_Home</flexiPage>
    <label>Inicio</label>
    <motif>Custom55: Books</motif>
</CustomTab>
```

**App** — `force-app/main/default/applications/Library.app-meta.xml`: solo dos cambios,
`isNavTabPersistenceDisabled` a `true` y `<tabs>Library_Home</tabs>` como primera entrada
de `tabs` (antes de `Book__c`). Nada más cambia.

**Permission sets** (el `tabSettings` va con su pestaña, en esta misma tarea):

- `LibraryManager`: `classAccesses` con `apexClass` `BookSearchController` y `enabled`
  `true`, en el sitio que le toca por el orden de elementos del XML de PermissionSet
  (`classAccesses` va antes de `description`); `tabSettings` `Library_Home` / `Visible`, en
  su sitio alfabético (entre `House__c` y `Room__c`).
- `LibraryReader`: sin cambios. Se intentó darle `classAccesses` y `tabSettings`; el dry-run
  rechazó `classAccesses` por la licencia y el dueño decidió no darle ninguno de los dos.

### 3. Tests — `test-writer`

Delegar en `test-writer`: clase nueva **`BookSearchControllerTest`**, una prueba por criterio
de la «Definition of done» (O1), llamando a `BookSearchController.getFilterOptions()`
directamente.

Indicaciones para `test-writer`:

- O1 compara con la descripción de los campos (`Book__c.Tags__c.getDescribe()
.getPicklistValues()` y `Edition__c.Languages__c...`), quedándose con las entradas
  activas: mismo número de opciones, mismo orden, y en cada posición `label` =
  `getLabel()` y `value` = `getValue()`. Sin datos: no hace falta crear registros.
- Además comprueba un valor conocido de cada lista, para que el test no pase con dos listas
  vacías: `Language` contiene `Spanish` con etiqueta «Español»; `Tag` contiene `Africa` con
  etiqueta «África».

### Existing tests to adjust

Ninguno: la clase es nueva y no cambia código existente.

### 4. Red esperado (`scripts/gates/run-red.sh`)

`run-red.sh` hace un dry-run de todo `force-app`: es el viaje previsto en el que se
comprueba el nombre de la plantilla de la FlexiPage. Por eso la metadata del paso 2 se
escribe ANTES de lanzar el red (no depende de la implementación). Si el dry-run rechaza la
FlexiPage, la pestaña, la app, el LWC o algún permission set, parar y avisar al dueño con el
error tal cual (en particular: plantilla o región inexistente, o `tabSettings` /
`classAccesses` no admitidos en `LibraryReader` por su licencia). No elegir otra plantilla
sin preguntar.

| Test (criterio) | Esperado en red     | Por qué                                 |
| --------------- | ------------------- | --------------------------------------- |
| O1              | Rojo en la aserción | El stub devuelve las dos listas vacías. |

No probado:

- Que «Todas» / «Todos» vayan primeras: lo añade el LWC (sin Jest, fuera del alcance).
- Sin acceso a la clase se ve el aviso: lo hace la plataforma (la llamada falla) y el LWC.
- Lo visual (página, pestaña, app, LWC): se da por bueno si el deploy pasa; el dueño lo
  revisa al final con la app completa.

### 5. Implementación — agente principal

`getFilterOptions()`: crea un `FilterOptions`; recorre
`Book__c.Tags__c.getDescribe().getPicklistValues()` y añade a `tags` un
`Option(entry.getLabel(), entry.getValue())` por cada entrada con `isActive()`; lo mismo con
`Edition__c.Languages__c` en `languages`. Sin SOQL. Lo devuelve.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`BookSearchControllerTest`):

- [ ] O1 — Valores de los desplegables: `getFilterOptions()` → `tags` son exactamente las
      entradas activas de `Book__c.Tags__c` y `languages` las de `Edition__c.Languages__c`,
      en el orden de la org, con su etiqueta y su valor; `languages` incluye `Spanish` /
      «Español» y `tags` incluye `Africa` / «África».

Metadata (revisión del diff):

- [ ] FlexiPage, pestaña, LWC y app como se describe; la app solo cambia en
      `isNavTabPersistenceDisabled` y en la primera pestaña.
- [ ] `LibraryManager` con `classAccesses` y `tabSettings` nuevos, y nada más cambiado;
      `LibraryReader` sin ningún cambio respecto a `main`.
- [ ] Sin `__tests__` en `lwc/bookSearch`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Buscar: el método `search`, la zona de resultados, la galería, el `CspTrustedSite`
  (tareas 02 y 03).
- `TextNormalizer` y cualquier otra clase o trigger existentes.
- Contenido de las regiones `region2` y `region3`.
- Página de tipo Home, `standard-home`, `actionOverrides`.
- Tests de Jest; `docs/behaviour/` (tarea 04).
