# Journal 005 — feat/book-edition — Decisions

Branch: feat/book-edition

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### Tarea 01 — default-cover

- **La carpeta `staticresources/` vacía no cuenta como «static resource existente».** El
  paso 1 de la tarea decía que la carpeta no existía; existía pero vacía (git no la
  registra). El dueño confirmó que se puede continuar.
- **`sf static-resource generate` crea `Default_Cover.resource`, no `Default_Cover.png`.**
  Como el placeholder habría convivido con el `.png`, el dueño eligió la opción A: borrar
  `Default_Cover.resource`, mover `default.jpeg` a `Default_Cover.png` y reescribir el
  `-meta.xml` con el XML literal de la tarea (`cacheControl` `Public`, `contentType`
  `image/png`).
- **El comando `sf static-resource generate` está deprecado** (`sf template generate
static-resource` es el sustituto) pero sigue funcionando. Se añadió a
  `docs/command-sheet.md` por petición del dueño.
- **El despliegue real tardó 6 min 54 s** (6 min 36 s esperando a la org). El primer intento
  se colgó más de 10 minutos con CPU alta en local; se paró y se relanzó con la misma orden
  y terminó bien. La imagen (869 124 bytes) no fue la causa: el despliegue en seco con el
  mismo archivo tardó 1 min 36 s.
- **No se obtuvo la URL del paso 8** (`sf org open --url-only`): el permiso fue denegado y
  no se buscó alternativa. El dueño abrió `/resource/Default_Cover` por su cuenta.
- **Verificación del dueño:** la imagen se ve correctamente.

### 2026-12-12 — Re-planificación: permisos de campo antes de los tests

Decision: en las tareas 02, 04 y 06 los permisos de `LibraryManager` (objeto y campos) pasan
a ir justo después de los metadatos y antes de los tests. En la 02, el `tabSettings` de
`Edition__c` se queda con la pestaña (paso 6), porque un `tabSettings` que apunta a una
pestaña inexistente hace fallar el despliegue. Si ya existe la clase de tests de la tarea 02
(escrita en el primer intento, sin commit), no se vuelve a invocar a `test-writer`: se
ejecuta el gate de tests y se juzga el rojo. Las tres tareas paran si vuelve a salir un
error que no sea de assertion.
Why: en el primer intento de la tarea 02, 19 de 19 tests nuevos fallaron sin llegar a las
assertions: 17 con `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible on
Sobject Edition__c» (solo campos opcionales: `ISBN__c`, `Collection__c`,
`Collection_Number__c`; nunca los obligatorios) y uno con `Variable does not exist:
tmpVar1` en una query que filtra por `ISBN__c`. Hipótesis, sin confirmar: los campos
opcionales nuevos aún no tenían permiso de campo. En las ramas anteriores no se vio porque
los tests solo escribían campos obligatorios. Defecto de Fase 2: `CLAUDE.md` fijaba el
orden «metadatos → stub → tests → implementación» sin mencionar los permisos.
Alternatives rejected: ejecutar los tests con `System.runAs` y un usuario de prueba con
`LibraryManager` (cambia la forma de escribir los tests del proyecto; queda como plan B si
la hipótesis falla). Cambiar a editable el permiso de solo lectura de `Unique_Key__c`
(es decisión del dueño; si `manualUniqueKeyIsOverwritten` choca con él, la tarea para).
Files touched: `tasks/02-edition-object.md`, `tasks/04-book-edition-object.md`,
`tasks/06-book-author-unique-key.md`.
