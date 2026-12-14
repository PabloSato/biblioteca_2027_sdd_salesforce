# Journal 008 — feat/app-navigation — Decisions

Branch: feat/app-navigation

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### Tarea 01 — remove-list-tabs (2026-12-14)

- Se borran del repo los seis tabs de los objetos internos de las listas
  (`Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Item__c`, `Book_List_Thread__c`,
  `Book_List_Thread_Item__c`, `Book_List_Item_Link__c`) y sus seis `tabSettings` de
  `LibraryManager`. Quedan 12 tabs y 12 `tabSettings`.
- El borrado en la org se hizo con el manifiesto destructivo guardado en git en
  `manifest/008-remove-list-tabs/` (`package.xml` vacío + `destructiveChanges.xml`).
- Orden obligatorio de los despliegues: primero `--source-dir force-app` (el permission set
  deja de apuntar a los tabs) y después el destructivo.
- El hook de permisos denegó el despliegue destructivo cuando lo lancé el agente; lo
  ejecutó el propietario con `!` en el prompt y salió `Succeeded` (6/6). Si vuelve a
  ocurrir, se pide al propietario que lo ejecute, sin buscar otra vía.
- Verificado en la org: `sf org list metadata --metadata-type CustomTab` lista los 12 tabs
  propios y ninguno de los seis; el retrieve de `LibraryManager` tiene 12 `tabSettings`.
  Los cinco tabs `devedapp__` de la org no son nuestros y se ignoran.
- `docs/command-sheet.md` (modificado) y `docs/storage.md` (nuevo) ya estaban pendientes
  antes de la tarea; por indicación del propietario se incluyen en el commit de esta tarea.

### Tarea 02 — library-app (2026-12-14)

- Se crea la app Lightning `Library` («Biblioteca») escrita a mano en
  `force-app/main/default/applications/Library.app-meta.xml` (no hay generador `sf` no
  interactivo para apps). Navegación estándar, 12 pestañas en el orden del spec, sin
  Home, sin logo, sin color propio y sin utility bar; escritorio y móvil.
- `isNavAutoTempTabsDisabled` y `isNavTabPersistenceDisabled` quedan en `false` (valor por
  defecto de la plataforma): el spec no los decide y se presentaron al propietario con el
  plan. `isNavPersonalizationDisabled` es `true`.
- `LibraryManager` gana `applicationVisibilities` de `Library` con `visible` true; no se
  toca ningún perfil. El usuario del propietario ya tenía `LibraryManager`: no hizo falta
  `sf org assign permset`.
- Al recuperar la app, la plataforma añade `isOmniPinnedViewEnabled` en `false` (valor por
  defecto, sin logo, color ni utility bar). No se copia al proyecto.
- Verificado en la org con retrieve al scratchpad: la app y el permission set coinciden con
  lo esperado. Despliegue `Succeeded` (184/184); lint y tests verdes (393/393).

### Replanificación — tarea 03 book-record-page (2026-12-14)

- Error 1 (validación `0Affj00000dnXMCCA2`): «The 'Facet-book-info-column' region (type
  Facet) specifies mode 'REPLACE' but a parent region enabling that mode doesn't exist».
  `<mode>Replace</mode>` solo vale en una página que sobrescribe una plantilla padre; esta
  es nueva. Decisión del propietario: ninguna región lleva `<mode>`. Corregidas las tareas
  03 y 04 (la 04 tenía el mismo XML).
- Error 2 (validación `0Affj00000do1gnCAA`): «'Saga__c' is a reference field, which doesn't
  support the EQUAL operator». Las reglas de visibilidad de Dynamic Forms no admiten un
  lookup como `leftValue`. `Universe__c` también es lookup, así que caían las dos
  condiciones de «Universo propio», no solo la de la saga.
- Descartado usar `Saga_Number__c` como indicador: en un libro guardado lo es (lo obliga
  `BookHandler`), pero no hay campo que no sea lookup para «tiene universo propio».
  Descartados también campos fórmula nuevos (amplían el alcance).
- Decisión del propietario (opción A): las reglas leen el nombre del registro relacionado,
  `{!Record.Saga__r.Name}` y `{!Record.Universe__r.Name}`, con EQUAL / NE sin `rightValue`.
  Validación de prueba solo de la carpeta `flexipages` con estas reglas: `Succeeded`
  (`0Affj00000do37WCAQ`); no se desplegó nada y la página del árbol de trabajo se dejó como
  estaba.
- Consecuencia aceptada por el propietario y llevada al spec: la visibilidad se calcula
  con los valores guardados, no con lo que se escribe en el formulario. Al ponerle saga a un
  libro con universo propio, durante la edición se sigue viendo solo «Universo propio»; al
  guardar sale el error junto a ese campo, visible. Ya guardado con saga, solo «Universo».
- La tarea 04 no tiene reglas de visibilidad: no hereda el error 2.

### Cierre — tarea 03 book-record-page (2026-12-14)

- `Book_Record_Page` («Página de Libro») desplegada en `biblioteca` (deploy
  `0Affj00000dnu12CAA`, 185/185) y página por defecto de `Book__c` en escritorio (`Large`) y
  móvil (`Small`) mediante dos `actionOverrides` `View` en `Book__c.object-meta.xml`.
- Gates en verde: lint sin Critical ni High; dry-run `0Affj00000doE69CAE` con 393/393 tests y
  cobertura ≥ 90 % por clase. Sin Apex ni tests nuevos en esta tarea.
- Verificado por recuperación al scratchpad: la página del org es idéntica a la local (solo
  difiere el espacio de la cabecera XML), sin `<mode>` y sin propiedades añadidas por la
  plataforma; el objeto recuperado trae los dos `actionOverrides` de `View`.
- Reglas de visibilidad con `Saga__r.Name` y `Universe__r.Name` aceptadas por la plataforma
  tal como se re-planificaron; sin cambios de estructura respecto a la tarea.
- Sin `On review` (decisión del propietario para la rama 008): la tarea se cierra con la
  aprobación del Gate B.

### Cierre — tarea 04 edition-cover-page (2026-12-14)

- sf-admin creó `Edition__c.Cover__c` («Portada», fórmula de texto con `IMAGE()`, texto
  alternativo «Portada», 200 × 130) y su permiso de solo lectura en `LibraryManager`, justo
  después de `Edition__c.Cover_URL__c`. Coincide con el encargo elemento a elemento; la
  fórmula va escapada como el fichero modelo (no en CDATA), según el encargo.
- `Edition_Record_Page` («Página de Edición») escrita a mano y página por defecto de
  `Edition__c` en escritorio (`Large`) y móvil (`Small`) con dos `actionOverrides` `View`.
  `Edition__c-Edition Layout` sin cambios.
- Gates en verde: lint sin Critical ni High; dry-run `0Affj00000doPRNCA2` con 393/393 tests y
  cobertura ≥ 90 % por clase. Despliegue `0Affj00000do9w7CAA`, 187/187.
- Verificado por recuperación al scratchpad: página idéntica a la local, sin propiedades
  añadidas; objeto con los dos `View` → `Edition_Record_Page`; permiso lectura sí, edición no.
- El campo recuperado no trae `<formulaTreatBlanksAs>BlankAsBlank`: la plataforma no lo
  devuelve cuando es el valor por defecto. El fichero local lo conserva; aceptado por el
  propietario en el Gate B.
- La sección sin `label` (sin título) y la plantilla `flexipage:recordHomeTemplateDesktop` en
  `Small` se aceptaron sin error.
- Sin `On review` (decisión del propietario para la rama 008): cierre con el Gate B.

### Cierre — tarea 05 documentation (2026-12-14)

- Nada que documentar en `docs/behaviour/`: la rama 008 no cambia ningún trigger ni clase
  Apex (`git diff main --stat` vacío), los únicos ficheros de `objects/` nuevos o cambiados
  son `Book__c.object-meta.xml`, `Edition__c.object-meta.xml` y `Edition__c/fields/Cover__c`,
  no hay reglas de validación nuevas y la fórmula de `Cover__c` solo lee `Cover_URL__c` del
  mismo registro (sin `__r.`). Ningún fichero de `docs/` ni de `force-app/` se tocó.
- Gates en verde: lint sin Critical ni High (547 en total: 124 Moderate, 401 Low, 22 Info);
  dry-run `0Affj00000doXojCAE` con 393/393 tests y cobertura ≥ 90 % por clase. Sin nada nuevo
  que desplegar.
- Sin `On review` (decisión del propietario para la rama 008): cierre con el Gate B.
