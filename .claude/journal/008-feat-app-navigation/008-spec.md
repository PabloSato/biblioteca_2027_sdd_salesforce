# Spec — 008 feat/app-navigation

Status: In progress

## Goal (the destination)

El owner navega por toda la biblioteca desde una app Lightning «Biblioteca»: una pestaña por
cada objeto «de primer nivel», y desde cada registro llega a todos sus hijos por listas
relacionadas. Libro y Edición tienen su propia Lightning record page: en Libro se ve un
solo «Universo» cada vez; en Edición se ve la portada arriba.

## In scope

- App Lightning «Biblioteca», navegación estándar (no consola).
- Pestañas de la app, en este orden: Libros (`Book__c`), Autores (`Author__c`), Ediciones
  (`Edition__c`), Copias (`Copy__c`), Sagas (`Saga__c`), Universos (`Universe__c`),
  Colecciones (`Collection__c`), Listas (`Book_List__c`), Casas (`House__c`), Habitaciones
  (`Room__c`), Estanterías (`Bookcase__c`), Baldas (`Shelf__c`). Las 12 pestañas ya existen
  en `force-app/` (estado actual): no se crea ninguna.
- Visibilidad de la app y sus pestañas por el permission set `LibraryManager`, no por
  perfiles. El usuario del owner ya lo tiene asignado (comprobado).
- Eliminar de la org y de `force-app/` las pestañas de los seis objetos internos de las
  listas, y sus `tabSettings` en `LibraryManager`.
- Page layouts: cada objeto muestra como listas relacionadas a todos sus hijos (ver
  Requirements).
- Lightning record page de `Book__c` con Dynamic Forms, página por defecto del objeto.
- Campo nuevo `Cover__c` («Portada») en `Edition__c` y Lightning record page de `Edition__c`, página por
  defecto del objeto.

## Out of scope

- Lightning record pages de cualquier otro objeto: usan su page layout.
- Pestañas para las uniones (`Book_Author__c`, `Book_Edition__c`) y para los objetos
  internos de las listas (`Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Item__c`,
  `Book_List_Thread__c`, `Book_List_Thread_Item__c`, `Book_List_Item_Link__c`).
- Asignar la app o las pestañas a perfiles.
- Cambios de comportamiento al guardar o borrar (triggers, validaciones): ninguno.

## Requirements — observable behaviour

### App «Biblioteca»

- Existe una app Lightning con API name `Library`, etiqueta «Biblioteca» y descripción
  «Gestión de la biblioteca personal», navegación estándar (no consola) — decisión del owner.
- Branding estándar de Salesforce: sin logo ni color propio. Sin barra de utilidades.
- Sus pestañas, en este orden y solo estas (sin pestaña Inicio): Libros, Autores,
  Ediciones, Copias, Sagas, Universos, Colecciones, Listas, Casas, Habitaciones,
  Estanterías, Baldas.
- El usuario no puede personalizar la barra de navegación (no puede añadir ni quitar
  pestañas).
- La ve quien tenga el permission set `LibraryManager`. Comprobado por consulta
  (2026-12-14): el usuario del owner (el del alias `biblioteca`) ya tiene `LibraryManager`
  asignado; no hace falta `sf org assign permset`.
- Las 12 pestañas mantienen su icono actual, sin cambios (decisión del owner; Libros y
  Colecciones comparten el icono «Books», aceptado).

### Pestañas de los objetos internos de las listas

- Estado actual: existen pestañas de `Book_List_Phase__c`, `Book_List_Lane__c`,
  `Book_List_Item__c`, `Book_List_Thread__c`, `Book_List_Thread_Item__c` y
  `Book_List_Item_Link__c`, con `tabSettings` Visible en `LibraryManager`.
- Decisión del owner: las seis pestañas se eliminan de la org y de `force-app/`, y sus
  `tabSettings` de `LibraryManager`. Ninguna aparece en el App Launcher; sus registros se
  siguen abriendo desde las listas relacionadas de su padre.

### Listas relacionadas (page layouts)

Cada layout muestra como listas relacionadas a todos sus hijos:

- `Book__c`: `Book_Author__c`, `Book_Edition__c`, `Book_List_Item__c`.
- `Author__c`: `Book_Author__c`.
- `Edition__c`: `Book_Edition__c`, `Copy__c`.
- `Copy__c`: sin hijos.
- `Saga__c`: `Book__c`.
- `Universe__c`: `Saga__c`, `Book__c` (por «Universo propio»).
- `Collection__c`: `Edition__c`.
- `House__c`: `Room__c`. `Room__c`: `Bookcase__c`. `Bookcase__c`: `Shelf__c`. `Shelf__c`:
  `Copy__c`.
- `Book_List__c`: `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Item__c`,
  `Book_List_Thread__c` y `Book_List_Item_Link__c` (por su campo `Book_List__c`, «Lista»;
  ya existe en el layout y se mantiene — decisión del owner).
- `Book_List_Phase__c` y `Book_List_Lane__c`: `Book_List_Item__c`.
- `Book_List_Thread__c`: `Book_List_Thread_Item__c`.
- `Book_List_Item__c`: `Book_List_Thread_Item__c` y `Book_List_Item_Link__c` dos veces (una
  por cada lookup a item).

Estado actual (explorado en `force-app/`): todos los layouts existen en `force-app/` y ya
tienen estas listas relacionadas. Decisión del owner: no se cambia ninguna columna ni orden
de las listas relacionadas existentes; en las páginas de Libro y Edición cada lista
relacionada muestra las mismas columnas que en su page layout.

### Lightning record page de Libro (`Book__c`)

- Página por defecto del objeto **para toda la org** (decisión del owner: se ve en cualquier
  app, no solo en «Biblioteca»), con Dynamic Forms (campos en la página).
- Visibilidad de los dos «Universo» (decisión del owner, ajustada para el caso de edición):
  - `Universe__c` («Universo propio», editable) se ve si `Saga__c` (Saga) está vacío **o**
    si `Universe__c` tiene valor.
  - `Effective_Universe__c` («Universo», solo lectura) se ve si `Saga__c` tiene valor.
  - Resultado en un libro guardado: siempre un solo «Universo» visible (sin saga → «Universo
    propio»; con saga → «Universo»), porque la regla de guardado impide saga + universo
    propio a la vez.
  - La visibilidad se calcula con los valores **guardados** del libro, no con los que se
    están escribiendo en el formulario (decisión del owner, replanificación 2026-12-14: la
    plataforma no admite reglas de visibilidad sobre un lookup; se evalúan por el nombre del
    registro relacionado, que refleja lo guardado).
  - Caso de edición: si a un libro con «Universo propio» relleno se le pone saga, durante la
    edición sigue viéndose solo «Universo propio» (porque, guardado, el libro no tiene saga).
    Al guardar sale el error existente «Un libro de una saga toma el universo de su saga:
    deja vacío el universo del libro.» junto a «Universo propio», visible, y el usuario lo
    vacía ahí mismo. Al guardar ya con saga, la página muestra solo «Universo».
- Distribución (decisión del owner):
  - Arriba, a todo el ancho: el panel de cabecera estándar del registro (título y botones
    de acción estándar: Editar, Borrar…).
  - Columna principal: dos secciones de campos, a una columna, con los mismos nombres,
    campos y orden que el page layout de Libro:
    - «Información»: `Name` (Título, obligatorio), `Subtitle__c`, `Is_Comic__c`,
      `Reading_Status__c` (obligatorio), `Tags__c`, `Synopsis__c`.
    - «Saga y universo»: `Saga__c`, `Saga_Number__c` y, en el mismo hueco después de
      `Saga_Number__c`, el «Universo» que toque según la regla anterior.
  - Columna derecha: las tres listas relacionadas, apiladas y sin pestañas, en este orden:
    `Book_Author__c`, `Book_Edition__c`, `Book_List_Item__c`.
  - No aparecen en la página: `Unique_Key__c` ni los campos de sistema (Creado por, Última
    modificación por, Propietario).

### Edición (`Edition__c`)

- Campo nuevo `Cover__c` (API name decidido por el owner), etiqueta «Portada»,
  descripción «Imagen de la portada: la URL de portada o, si está vacía, la portada por
  defecto.»: fórmula de texto con IMAGE() que muestra la imagen de la URL de
  `Cover_URL__c` o, si está vacío, el static resource `Default_Cover` (ruta
  `/resource/Default_Cover`). Tamaño fijo: 200 px de alto × 130 px de ancho. Entrada en
  `LibraryManager` de solo lectura.
- Lightning record page, página por defecto del objeto **para toda la org** (decisión del
  owner), con «Portada» arriba, el resto de campos y sus listas relacionadas.
- Distribución (decisión del owner):
  - Arriba, a todo el ancho: el panel de cabecera estándar del registro.
  - Columna principal, de arriba abajo:
    - una sección sin título con solo `Cover__c` («Portada»), con su etiqueta;
    - la sección «Información», a una columna, con los mismos campos y orden que el page
      layout de Edición: `Name` (obligatorio), `ISBN__c`, `Pages__c` (obligatorio),
      `Edition_Type__c` (obligatorio), `Languages__c`, `Cover_URL__c`, `Collection__c`,
      `Collection_Number__c`.
  - Columna derecha: las dos listas relacionadas, apiladas y sin pestañas, en este orden:
    `Book_Edition__c`, `Copy__c`.
  - No aparecen en la página los campos de sistema.
- `Cover__c` NO se añade al page layout de Edición (la página de la org lo sustituye).

## Constraints

- Todo como metadata en `force-app/`.
- La verificación de esta rama es solo deploy correcto y gates en verde: **no hay
  `On review`** en esta rama (decisión del owner); el owner no prueba a mano.
- Lightning cachea páginas: si el owner mira algo, recarga con Cmd + Shift + R.

## Impact on existing behaviour

- `Book__c` — «Saga, número en la saga y universo: reglas al guardar»: un libro con saga y
  universo propio no se puede guardar (error en «Universo propio»). La regla de visibilidad
  mantiene «Universo propio» visible mientras tenga valor, para que ese error nunca caiga en
  un campo oculto. La regla de guardado no cambia.
- `Book__c` — «Universo efectivo» (`Effective_Universe__c`): fórmula de solo lectura; la
  página la muestra cuando hay saga. Sin cambio.
- `Edition__c` — ningún comportamiento documentado afecta a «Portada» (fórmula de solo
  lectura, no interviene al guardar).
- Resto de objetos: solo cambia la navegación (app y pestañas); los page layouts no cambian
  y ningún comportamiento documentado cambia.

## Acceptance (feature-level)

- El deploy a `biblioteca` pasa sin errores.
- `run-lint.sh` y `run-tests.sh` en verde.
- Tras el deploy, la org contiene la app `Library`, la página de Libro y la de Edición
  activas por defecto de la org, el campo `Cover__c`, y ya no contiene las seis pestañas de
  los objetos internos de las listas.
- Nada queda en `On review` (decisión del owner).

## Open questions

Ninguna.
