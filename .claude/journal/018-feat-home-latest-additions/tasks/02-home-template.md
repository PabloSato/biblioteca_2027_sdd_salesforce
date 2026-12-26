# Task 02 — Plantilla propia para la home

Branch: feat/home-latest-additions
Depends on: none
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Crear la plantilla de App Page `appHomeHeaderTwoColumnsRightSidebar` (Aura, sin lógica) y
hacer que `Library_Home` la use, con el buscador arriba como hoy y las dos regiones de
debajo vacías.

## Context (spec slice)

Copiado del spec (`018-spec.md`). El ejecutor no necesita abrir el spec.

### Plantilla de página

- Una plantilla de página propia para App Pages: componente Aura sin lógica que implementa
  `lightning:appHomeTemplate`, con su fichero de diseño. Declara los form factors Large y
  Small.
- Tres regiones. En escritorio: arriba, una región a todo el ancho; debajo, una región ancha
  a la izquierda y una estrecha a la derecha.
- En móvil las regiones se apilan en una sola columna, en este orden: arriba, ancha,
  estrecha.
- Las regiones se llaman igual que las que ya usa `Library_Home`: `region1` (arriba),
  `region2` (ancha) y `region3` (estrecha).
- Es una plantilla sin lógica: solo coloca las regiones.
- Nombre (propietario): `appHomeHeaderTwoColumnsRightSidebar`, con la etiqueta «Cabecera y
  dos columnas, lateral derecho» en el App Builder.
- La plantilla es un componente Aura porque las plantillas de página no se pueden hacer en
  LWC (impuesto por el propietario).

### Página de inicio

- La FlexiPage `Library_Home` («Inicio») pasa a usar esa plantilla. El buscador
  (`bookSearch`) se queda en la región de arriba, sin cambios en su componente.
  («Últimos añadidos» y «Añadir» llegan en las tareas 03 y 04.)

### Restricciones (documentación oficial, comprobadas por el propietario)

- La plantilla de una App Page tiene que declarar en su fichero de diseño los form factors
  Large y Small.
- A una plantilla se le pueden añadir regiones en cualquier momento, pero no quitar una que
  use alguna página.
- El campo `template` de FlexiPage es obligatorio y se puede cambiar en una página que ya
  existe.
- **Supuesto sin documentar:** la plantilla propia se referencia en la FlexiPage con el
  prefijo `c:`.
- **Supuesto sin documentar:** los nombres de las regiones de la página tienen que coincidir
  con los de la plantilla.
- Los dos supuestos se comprueban en el deploy normal de esta tarea. No hay deploy de prueba
  aparte. **Si ese deploy falla por la plantilla, se para y se avisa al propietario.**
  Plan B (lo decide el propietario, no el ejecutor): desplegar solo la plantilla, que el
  propietario cambie la plantilla de la página por clics en el App Builder y traer la
  página al repo con un retrieve.

### Lo que ya existe

- `force-app/main/default/flexipages/Library_Home.flexipage-meta.xml`: App Page, etiqueta
  «Inicio», plantilla `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar`; `region1`
  con `bookSearch` (identifier `bookSearch`), `region2` y `region3` vacías; regiones sin
  `<mode>`.
- No existe `force-app/main/default/aura/`.
- Lección (rama 016): `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar` no existe;
  por eso se hace la plantilla propia.

## Work order

Sin Apex, sin tests de Apex ni de Jest (Aura sin lógica; lo visual se da por bueno si el
deploy pasa).

### 1. Bundle Aura

Generar con
`sf lightning generate component --type aura --name appHomeHeaderTwoColumnsRightSidebar --output-dir force-app/main/default/aura`.
Del bundle generado quedan solo tres ficheros; los demás (controller, helper, renderer,
`.css`, `.auradoc`, `.svg`) se borran. Contenido exacto:

`appHomeHeaderTwoColumnsRightSidebar.cmp`:

```xml
<aura:component
  implements="lightning:appHomeTemplate"
  description="Cabecera a todo el ancho y, debajo, una columna ancha a la izquierda y una estrecha a la derecha."
  access="global"
>
    <aura:attribute name="region1" type="Aura.Component[]" />
    <aura:attribute name="region2" type="Aura.Component[]" />
    <aura:attribute name="region3" type="Aura.Component[]" />
    <lightning:layout multipleRows="true">
        <lightning:layoutItem size="12" padding="around-small">
            {!v.region1}
        </lightning:layoutItem>
        <lightning:layoutItem
      size="12"
      largeDeviceSize="8"
      padding="around-small"
    >
            {!v.region2}
        </lightning:layoutItem>
        <lightning:layoutItem
      size="12"
      largeDeviceSize="4"
      padding="around-small"
    >
            {!v.region3}
        </lightning:layoutItem>
    </lightning:layout>
</aura:component>
```

Nota sobre el `.design` (corregido tras el primer deploy, que falló con «The formfactor type
'SMALL' isn't valid»): no lleva `<flexipage:formfactor>` en las regiones, porque su `type`
solo admite Medium y Large y el móvil se gestiona solo. Cada región lleva `name` y
`defaultWidth` (obligatorio). El apilado en móvil lo resuelve el `.cmp`, no el `.design`.
`design:supportedFormFactors` con Large y Small sí es obligatorio en una App Page.

Con `size="12"` y `largeDeviceSize` 8/4: en pantallas de escritorio, ancha a la izquierda
(dos tercios) y estrecha a la derecha (un tercio); en teléfono (y tableta en vertical), una
sola columna en el orden region1, region2, region3.

`appHomeHeaderTwoColumnsRightSidebar.design`:

```xml
<design:component label="Cabecera y dos columnas, lateral derecho">
    <flexipage:template>
        <flexipage:region name="region1" defaultWidth="Xlarge" />
        <flexipage:region name="region2" defaultWidth="Large" />
        <flexipage:region name="region3" defaultWidth="Small" />
    </flexipage:template>
    <design:supportedFormFactors>
        <design:supportedFormFactor type="Large" />
        <design:supportedFormFactor type="Small" />
    </design:supportedFormFactors>
</design:component>
```

`appHomeHeaderTwoColumnsRightSidebar.cmp-meta.xml`: el que genera `sf`, con `apiVersion`
`68.0` (como el resto del proyecto) y `description` «Plantilla de App Page: cabecera y dos
columnas, lateral derecho.».

### 2. FlexiPage

En `Library_Home.flexipage-meta.xml`, un solo cambio: `template/name` pasa de
`flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` a
`c:appHomeHeaderTwoColumnsRightSidebar`. Regiones, `bookSearch`, etiqueta y tipo no
cambian.

### 3. Deploy

`scripts/gates/run-deploy.sh` despliega el bundle y la FlexiPage (sin tests: no hay Apex).
Si falla por la plantilla (prefijo, nombre o regiones), parar, enseñar el error tal cual al
propietario y explicarle el plan B. No probar otros nombres ni otro prefijo por iniciativa
propia. Anotar el resultado (supuestos confirmados o no) en `018-decisions.md`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] El bundle tiene solo `.cmp`, `.design` y `.cmp-meta.xml`, con el contenido de arriba.
- [ ] La FlexiPage solo cambia en `template/name` (revisión del diff).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (no Apex tests in this task).
- [ ] `018-decisions.md` recoge que los dos supuestos sin documentar quedan confirmados (o,
      si el deploy falla, el error y que se ha parado).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Contenido de `region2` y `region3` (tareas 03 y 04).
- Cualquier cambio en `bookSearch`, `BookSearchController`, la app `Library`, la pestaña
  `Library_Home` o los permission sets.
- Lógica, CSS propio o JavaScript en la plantilla.
- Plan B: solo si el propietario lo decide tras un fallo.
