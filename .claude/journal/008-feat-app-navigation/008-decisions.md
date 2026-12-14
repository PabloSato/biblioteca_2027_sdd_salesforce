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
