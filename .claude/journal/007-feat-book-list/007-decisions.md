# Journal 007 — feat/book-list — Decisions

Branch: feat/book-list

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-13 — Nombres Apex y división en tareas (Fase 2)

Decision: el propietario aprueba los nombres Apex: triggers `BookListTrigger`,
`BookListPhaseTrigger`, `BookListLaneTrigger`, `BookListThreadTrigger`,
`BookListItemTrigger`, `BookListThreadItemTrigger`, `BookListItemLinkTrigger`; clases
`BookListNumbering` (compartida: entero > 0, clave de número y su unicidad),
`BookListItemHandler`, `BookListThreadItemHandler`, `BookListItemLinkHandler`; tests
`BookListTriggerTest`, `BookListPhaseTriggerTest`, `BookListLaneTriggerTest`,
`BookListThreadTriggerTest`, `BookListItemTriggerTest`, `BookListThreadItemTriggerTest`,
`BookListItemLinkTriggerTest`; el bloqueo de borrado del libro se prueba en el
`BookTriggerTest` existente. Se reutilizan sin cambios `RecordNameUniqueness` y
`LocationHandler`; `BookHandler` gana un método (tarea 05). Ocho tareas: lista, fase,
carril e hilo, libro de la lista, bloqueo de borrado del libro, libro del hilo, diálogo,
documentación.
Why: el `status.md` pedía preguntar los nombres en la Fase 2; la división es vertical (cada
tarea pasa las comprobaciones sola).
Alternatives rejected: comprobar «entero mayor que 0» con reglas de validación (como
`Edition__c.Pages_Positive_Integer`): se hace en Apex para que «no válido antes que
repetido» viva en un solo sitio y no depender de si las reglas de validación se ejecutan
cuando el trigger ya ha marcado error en otro campo (no comprobado en esta org).
Files touched: `.claude/journal/007-feat-book-list/007-plan.md`,
`.claude/journal/007-feat-book-list/tasks/`

### 2026-12-13 — Tarea 01: objeto Lista, nombre único y acceso

Decision: se entrega `Book_List__c` («Lista») con `Description__c` y `Version__c`;
`BookListTrigger` (before insert/update) llama a `RecordNameUniqueness.enforce` sin
cambiarla; tab «Listas» (`Custom18: Form`), layout «Información» (Nombre, Versión,
Descripción, sin listas relacionadas) y permisos en `LibraryManager`. Resultado: lint sin
Critical/High, 234/234 tests, cobertura ≥ 90 % por clase, despliegue correcto y retrieve
de layout y tab coincidente. El rojo previo fue el de la tabla (6 por aserción, 8 que ya
pasaban).
Why: es la base de las tareas 02–07; el nombre único funciona igual que en `Collection__c`.
Alternatives rejected: ninguna.
Deviations: `sf-admin` añadió un `<description>` en español a cada uno de los tres
ficheros de metadatos (objeto y dos campos), que el encargo no pedía; el propietario
aprobó el Gate B con ello. Salesforce añade solo una sección vacía `CustomLinks` al layout
al recuperarlo: es normal, no se versiona.
Files touched: `force-app/main/default/objects/Book_List__c/`,
`force-app/main/default/triggers/BookListTrigger.trigger` (+ meta),
`force-app/main/default/classes/BookListTriggerTest.cls` (+ meta),
`force-app/main/default/tabs/Book_List__c.tab-meta.xml`,
`force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-13 — Replanificación: las lecciones de tests van a la definición de test-writer

Decision: el primer rojo de la tarea 02 falló en 4 tests
(`renameToExistingNameIsRejected`, `changeOrderToExistingIsRejected`,
`changeOrderToFreeValueSucceeds`, `updateWithoutChangesSucceeds`) con
`CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible… Book_List__c», porque
actualizan la instancia devuelta por el insert, que lleva el maestro-detalle no
reparentable. Es la tercera vez (ramas 003 y 005). Causa: la lección solo se apuntó en
los logs y en `status.md`, que test-writer no lee (tiene `omitClaudeMd: true` y solo
recibe su definición y la tarea), y en las tareas estaba escrita como diagnóstico, no
como instrucción. Por decisión del propietario: (1) `test-writer.md` gana una sección
fija «Known platform traps», un autocontrol de los updates antes del gate y una parada si
no encuentra `scripts/gates/run-tests.sh`; (2) `CLAUDE.md` exige que el agente principal
lea los tests contra esa lista antes del rojo, y que las lecciones de tests vayan a
`test-writer.md` y las de metadatos a `sf-admin.md`; (3) la tarea 02 autoriza a
test-writer a corregir **solo la construcción** de esos 4 updates (aserciones, entradas y
nombres intactos); (4) las tareas 03, 04, 06 y 07 remiten a esa sección.
Why: la lección tiene que vivir donde la lee quien escribe los tests; repetirla en cada
tarea depende de que el planificador se acuerde.
Alternatives rejected: repetir la nota en cada contrato de tests (ya falló); que el agente
principal corrija los tests (lo bloquea el hook y lo prohíben las reglas).
Files touched: `.claude/agents/test-writer.md`, `CLAUDE.md`,
`.claude/journal/007-feat-book-list/tasks/02-phase.md`, `03-lane-and-thread.md`,
`04-list-item.md`, `06-thread-item.md`, `07-item-link.md`, `.claude/status.md`.

### 2026-12-13 — Tarea 02: Fase, orden entero > 0 único y clase compartida

Decision: se entrega `Book_List_Phase__c` («Fase») con `Order__c`, `Description__c`,
`Unique_Key__c` y `Order_Key__c`; `BookListPhaseTrigger` (before insert/update) llama a
`LocationHandler.enforceUniqueNameInParent` (sin cambios) y a la nueva clase compartida
`BookListNumbering.enforceUniquePositiveInteger` (entero > 0, clave lista|número, único en
el lote y en la base de datos; «no válido» nunca se comprueba como repetido); tab «Fases»
(`Custom26: Flag`), layout «Información», lista relacionada «Fases» (Nombre, Orden) en la
Lista y permisos en `LibraryManager`. Resultado: lint sin Critical/High, 260/260 tests,
cobertura ≥ 90 % por clase (el gate no imprime el porcentaje de cada clase), despliegue
correcto y retrieve de layouts y tab coincidente. El rojo previo coincidió con la tabla:
16 por aserción, 10 que ya pasaban.
Why: `BookListNumbering` se reutiliza en las tareas 04 y 06; la validación vive en Apex para
que «no válido antes que repetido» esté en un solo sitio.
Alternatives rejected: ninguna.
Deviations: (1) el propietario amplió la autorización de test-writer, además de los 4
updates del re-plan, a la construcción del update en `manualKeysAreOverwritten` y
`listCannotBeChanged`: la lectura del agente principal contra la lista de trampas detectó
que seguían actualizando un registro consultado / devuelto por el insert. Solo cambió la
construcción. (2) La primera ejecución del rojo de test-writer falló (exit 127) porque un
`cd` del agente principal había dejado el directorio de trabajo fuera de `/app/workspace`;
no hay ningún `cd` en las órdenes, y se volvió a la raíz. (3) Salesforce añade solo una
sección vacía `CustomLinks` a ambos layouts al recuperarlos: es normal, no se versiona.
Lección para tareas pendientes: en cualquier test que actualice, el registro se construye
siempre con `new X(Id = …)`, también si viene de una consulta (ya está en
`test-writer.md` § Known platform traps; el agente principal debe seguir leyendo los tests
contra esa lista antes del rojo).
Files touched: `force-app/main/default/objects/Book_List_Phase__c/`,
`force-app/main/default/classes/BookListNumbering.cls` (+ meta),
`force-app/main/default/classes/BookListPhaseTriggerTest.cls` (+ meta),
`force-app/main/default/triggers/BookListPhaseTrigger.trigger` (+ meta),
`force-app/main/default/tabs/Book_List_Phase__c.tab-meta.xml`,
`force-app/main/default/layouts/Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-13 — Tarea 03: Carril e Hilo, nombre único en la lista

Decision: `Book_List_Lane__c` («Carril») y `Book_List_Thread__c` («Hilo») se crean con
`Book_List__c` (master-detail no reparentable), `Description__c` y `Unique_Key__c`. El
nombre único por lista lo resuelve cada trigger (`BookListLaneTrigger`,
`BookListThreadTrigger`) con una sola llamada a `LocationHandler.enforceUniqueNameInParent`,
que no se modifica. Tabs «Carriles» (`Custom73: Highway Sign`) e «Hilos» (`Custom12: Circle`),
layouts nuevos y related lists «Carriles» e «Hilos» en la Lista (orden: Fases, Carriles,
Hilos). Gates: lint sin Critical ni High; 287 de 287 tests, cobertura ≥ 90 % por clase;
deploy correcto (148 componentes) y retrieve coincidente. El rojo previo coincidió con la
tabla: 12 por aserción (6 por clase), el resto ya pasaba.
Why: reutilizar el manejador de ubicaciones evita código nuevo; los dos objetos son
idénticos salvo etiquetas y relación.
Alternatives rejected: ninguna.
Deviations: (1) `sf-admin` copió las `<description>` de Fase con la palabra «fase»; el
propietario aprobó cambiarlas a «carril» / «hilo» en los 4 campos afectados. (2) El texto de
la tarea para la carga masiva con un duplicado al final decía «0 saved … 199 stored», que se
contradice; se aplicó «el primero se guarda, el duplicado posterior se rechaza» (199
guardados, índice 199 rechazado). (3) El test de espacios interiores usa «Línea uno» con dos
espacios: con el mismo texto sería un duplicado exacto. (4) `test-writer` lanzó por error
una segunda ejecución de `run-tests.sh` (dry-run, sin efectos).
Lección para tareas pendientes: las frases «0 saved» junto a «N stored» en las cargas
masivas eran ambiguas; se reescribieron en las tareas 04, 06 y 07 con la regla «el primero se
guarda, los duplicados posteriores se rechazan». En los tests, un duplicado exacto no sirve
para probar que algo cuenta: el segundo nombre debe diferir.
Files touched: `force-app/main/default/objects/Book_List_Lane__c/`,
`force-app/main/default/objects/Book_List_Thread__c/`,
`force-app/main/default/triggers/BookListLaneTrigger.trigger` (+ meta),
`force-app/main/default/triggers/BookListThreadTrigger.trigger` (+ meta),
`force-app/main/default/classes/BookListLaneTriggerTest.cls` (+ meta),
`force-app/main/default/classes/BookListThreadTriggerTest.cls` (+ meta),
`force-app/main/default/tabs/Book_List_Lane__c.tab-meta.xml`,
`force-app/main/default/tabs/Book_List_Thread__c.tab-meta.xml`,
`force-app/main/default/layouts/Book_List_Lane__c-Book List Lane Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List_Thread__c-Book List Thread Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-13 — Tarea 04: Libro de la lista, posición única y bloqueos de borrado

Decision: `Book_List_Item__c` («Libro de la lista») se crea con `Book_List__c` (master-detail
no reparentable), `Book__c` (Lookup obligatorio, Restrict), `Phase__c` y `Lane__c` (Lookup
opcional, SetNull), `Position__c`, `Inclusion_Status__c` (picklist restringida, por defecto
`Included`), `Rationale__c`, `Notes__c`, `Unique_Key__c` y `Position_Key__c`. El trigger
`BookListItemTrigger` llama a `BookListNumbering.enforceUniquePositiveInteger` (posición
entera > 0 única en la lista) y a la clase nueva `BookListItemHandler.enforceRules` (libro
una sola vez por lista, fase y carril de la misma lista). `BookListPhaseTrigger` y
`BookListLaneTrigger` añaden `before delete` con `LocationHandler.blockDeleteWithChildren`
(fase o carril con libros no se borran directamente). `LocationHandler` y `BookListNumbering`
no se modifican. Tab «Libros de la lista» (`Custom11: Star`), layout nuevo y related lists
«Libros» en Lista, Fase y Carril y «Listas» en Libro (orden en la Lista: Fases, Carriles,
Libros, Hilos). Gates: lint sin Critical ni High; 329 de 329 tests, cobertura ≥ 90 % por
clase; deploy correcto (164 componentes) y retrieve coincidente. El rojo previo coincidió
con la tabla: 23 por aserción, el resto ya pasaba.
Why: con SetNull en fase y carril, borrar la lista entera no se bloquea; el bloqueo de
borrado directo lo hace la aplicación, y la cascada del master-detail no ejecuta triggers
de borrado de los hijos.
Alternatives rejected: ninguna.
Deviations: (1) `sf-admin` añadió una `<description>` en español al objeto y a todos los
campos, que la tarea no pedía; se mantienen. (2) El informe de `test-writer` decía 37 tests
en la clase de tests del libro de la lista; son 34, los mismos que lista la tarea. (3) Un
`cd` mío dejó la shell fuera de `/app/workspace`; se restauró antes de ejecutar los gates.
Lección: en comandos de solo lectura, usar rutas absolutas en lugar de `cd`.
Files touched: `force-app/main/default/objects/Book_List_Item__c/`,
`force-app/main/default/classes/BookListItemHandler.cls` (+ meta),
`force-app/main/default/classes/BookListItemTriggerTest.cls` (+ meta),
`force-app/main/default/classes/BookListPhaseTriggerTest.cls`,
`force-app/main/default/classes/BookListLaneTriggerTest.cls`,
`force-app/main/default/triggers/BookListItemTrigger.trigger` (+ meta),
`force-app/main/default/triggers/BookListPhaseTrigger.trigger`,
`force-app/main/default/triggers/BookListLaneTrigger.trigger`,
`force-app/main/default/tabs/Book_List_Item__c.tab-meta.xml`,
`force-app/main/default/layouts/Book_List_Item__c-Book List Item Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book_List_Lane__c-Book List Lane Layout.layout-meta.xml`,
`force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-13 — Tarea 05: un libro que está en una lista no se puede borrar

Decision: `BookHandler` gana `blockDeleteInLists(List<Book__c>)`, que descarta los
registros que ya llevan error (`hasErrors()`) y llama a
`LocationHandler.blockDeleteWithChildren` sobre `Book_List_Item__c.Book__c` con el mensaje
«No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de
borrarlo.». `BookTrigger` lo llama en la rama de borrado, justo después del bloqueo por
ediciones; así, si el libro tiene ediciones y listas, solo sale el mensaje de ediciones.
`LocationHandler` y la rama de guardado de `BookTrigger` no cambian. Siete tests nuevos en
la clase de tests del libro. El rojo coincidió con la tabla de la tarea: 5 por aserción
(`DELETE_FAILED` genérico de Restrict en vez del mensaje propio) y 2 que ya pasaban.
Gates: lint sin Critical ni High; validación en la org con 336 de 336 tests (captura del
propietario, validación de las 12:54); deploy correcto (164 componentes).
Why: la restricción Restrict de `Book_List_Item__c.Book__c` ya impedía el borrado, pero con
el error genérico de la plataforma; el bloqueo de la aplicación da un mensaje en español.
Alternatives rejected: ninguna.
Deviations: (1) EXCEPCIÓN DEL PROPIETARIO: el commit `fb2ac8e` se hizo con
`git commit --no-verify`, sin pasar el hook de pre-commit (ni el lint ni `run-tests.sh`
dentro del hook), porque la cola de validaciones de la org estaba atascada y llevaba más de
una hora sin avanzar. El propietario lo hizo en su terminal; el agente no se saltó el gate.
No se obtuvo la salida propia de `run-tests.sh` con la cobertura por clase. Respaldo: lint
sin Critical ni High, validación en la org con 336 de 336 tests y deploy correcto. La
cobertura ≥ 90 % por clase de esta tarea queda sin verificar y se comprobará en el siguiente
commit que pase por el hook. (2) El deploy normal no ejecuta tests en esta org.
Lección (entorno): parar el CLI de `sf` no cancela la validación en la org; las
validaciones y los deploys se procesan de uno en uno, así que cada ejecución parada deja
una validación huérfana en cola que retrasa a las siguientes. No parar `run-tests.sh`
aunque tarde; si hay que cancelar, se hace desde Deployment Status.
Files touched: `force-app/main/default/classes/BookHandler.cls`,
`force-app/main/default/triggers/BookTrigger.trigger`,
`force-app/main/default/classes/BookTriggerTest.cls`

### 2026-12-14 — Replanificación: columna «Hilo» en la lista «Hilos» del Libro de la lista

Context: la tarea 06 se paró en el paso 8: el dry-run rechazó el layout de
`Book_List_Item__c` con `Invalid field:Thread__c in related list:Book_List_Thread_Item__c.Item__c`.
El análisis previo citaba como precedente `Book_Edition__c`, pero allí `Book__c` (y
`Book_Author__c.Author__c`) son Lookup: no había ninguna junction real con dos master-detail.
Diagnóstico (con permiso del propietario): (1) se desplegó solo el objeto
`Book_List_Thread_Item__c` con sus seis campos (deploy `0Affj00000dmqFZCAY`); (2) el dry-run
del layout solo, con `Thread__c` ya en la org, falló igual → no era el orden de despliegue;
(3) el propietario añadió la lista «Hilos» a mano en el editor, que no ofrece «Hilo» sino
los campos del objeto Hilo («Hilo: Nombre», «Hilo: Descripción»…); (4) el retrieve del
layout devolvió la columna como `Book_List_Thread__c.NAME`.
Decision: en la lista «Hilos» del layout de `Book_List_Item__c` las columnas son `NAME`,
`Book_List_Thread__c.NAME`, `Order__c`. La spec no cambia (la columna sigue siendo el
nombre del hilo). Se corrige solo la tarea 06 (paso 7, comprobación del paso 9 y una nota
de reanudación: el trabajo sin commit es suyo, el rojo ya se tomó, se sigue en el paso 8).
Las tareas 07 y 08 no usan esa columna y no cambian.
Why: en la lista relacionada del master secundario de una junction, la plataforma no acepta
el master-detail principal como columna; ofrece los campos del objeto master principal,
escritos `<ObjetoMaster>.<CAMPO>`.
Alternatives rejected: quitar la columna (el propietario la quiere); un campo fórmula con
el nombre del hilo (innecesario); probar nombres a ciegas (no demuestra nada si fallan).
Lección (metadata): en un layout, una columna con el master principal de una junction en la
lista del master secundario se escribe `<ObjetoMaster>.NAME`, no `<Campo__c>`. Ante una
columna que el deploy rechaza, el propietario la pone a mano y se hace retrieve.

### 2026-12-14 — Tarea 06 (thread-item): cierre

Context: ejecución de la tarea 06 reanudada desde el estado «Resume state»: pasos 1–6 ya
hechos en local, objeto y campos ya desplegados, rojo ya tomado (15 en rojo por aserción,
13 esperados en verde).
Decision: se aplicó la corrección del paso 7 (columna `Book_List_Thread__c.NAME` en la lista
«Hilos» del layout de `Book_List_Item__c`) y se siguió en el paso 8. Resultado: lint sin
Critical ni High (506 avisos: 118 Moderate, 370 Low, 18 Info); gate de tests 363/363 con
cobertura ≥ 90 % por clase (dry-run `0Affj00000dmtGgCAI`); deploy a `biblioteca` correcto,
176/176 componentes (`0Affj00000dmtbeCAA`); el retrieve de comprobación coincide con el paso 7
y el motif de la tab es `Custom7: Square`. Sin desviaciones respecto a la tarea; lo que el
propietario añadió a mano en el layout quedó sobrescrito con el mismo contenido. Sin
verificación del propietario en el org (acepta la parte visual con el deploy sin errores).
Why: la tarea no tenía parte verificable solo por el propietario.
Alternatives rejected: ninguna.
Files touched: `force-app/main/default/objects/Book_List_Thread_Item__c/`,
`force-app/main/default/classes/BookListThreadItemHandler.cls`,
`force-app/main/default/classes/BookListThreadItemTriggerTest.cls`,
`force-app/main/default/triggers/BookListThreadItemTrigger.trigger`,
`force-app/main/default/tabs/Book_List_Thread_Item__c.tab-meta.xml`,
`force-app/main/default/layouts/` (los tres de la tarea),
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-14 — Tarea 07 (item-link): cierre

Context: ejecución de la tarea 07 de principio a fin en una sola sesión, sin reanudaciones.
Decision: se creó `Book_List_Item_Link__c` «Diálogo» con `sf-admin` (objeto y 8 campos), los
permisos de `LibraryManager` antes de los tests, y los tests con `test-writer`. Rojo: 20 en
rojo por aserción y 10 esperados en verde, tal como la tabla de la tarea (el informe de
`test-writer` decía «8» por errata; la lista tenía 10). Implementación: `BookListItemLinkHandler`
(`enforceRules`) y `BookListItemLinkTrigger` generados con `sf`; `BookListItemHandler` gana
`blockDeleteWithLinks` (dos pasadas de `LocationHandler.blockDeleteWithChildren`, una por
cada lado; la segunda solo con los libros sin error, para dar un único error por libro);
`BookListItemTrigger` pasa a tener `before delete`. Pestaña «Diálogos» (`Custom14: Hands`),
layout del Diálogo y listas relacionadas en Lista y en Libro de la lista. Resultado: lint
sin Critical ni High (547 avisos: 124 Moderate, 401 Low, 22 Info); gate de tests 393/393 con
cobertura ≥ 90 % por clase (dry-run `0Affj00000dn40nCAA`); deploy a `biblioteca` correcto,
189/189 componentes (`0Affj00000dn7rVCAQ`); el retrieve de comprobación coincide con la tarea.
Sin verificación del propietario en el org (acepta la parte visual con el deploy sin errores).
Deviations: `sf-admin` añadió `<description>` en español al objeto y a cada campo salvo
`Unique_Key__c` (copia exacta del de `Book_List_Item__c`), y envolvió las dos fórmulas de
título en `CDATA`; ambas cosas son inocuas. `LocationHandler` no se tocó.
Datos para la tarea 08 (documentación): el borrado de una lista borra en cascada fases,
carriles, libros, hilos, libros de hilo y diálogos sin ejecutar los triggers de borrado de
los hijos; el borrado directo de un libro de la lista con diálogos (en cualquiera de los dos
lados) se bloquea con un único error a nivel de registro; el par de libros de un diálogo es
simétrico y se guarda en `Unique_Key__c` con los dos Ids ordenados.
Why: la tarea no tenía parte verificable solo por el propietario.
Alternatives rejected: ninguna.
Files touched: `force-app/main/default/objects/Book_List_Item_Link__c/`,
`force-app/main/default/classes/BookListItemLinkHandler.cls`,
`force-app/main/default/classes/BookListItemHandler.cls`,
`force-app/main/default/classes/BookListItemLinkTriggerTest.cls`,
`force-app/main/default/classes/BookListItemTriggerTest.cls`,
`force-app/main/default/classes/BookListTriggerTest.cls`,
`force-app/main/default/triggers/BookListItemLinkTrigger.trigger`,
`force-app/main/default/triggers/BookListItemTrigger.trigger`,
`force-app/main/default/tabs/Book_List_Item_Link__c.tab-meta.xml`,
`force-app/main/default/layouts/` (los tres de la tarea),
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`

### 2026-12-14 — Tarea 08 (documentation): cierre

Context: última tarea de la rama; solo documentación, sin cambios en `force-app/`.
Decision: se comprobó cada entrada contra el código y la metadata que cita (triggers,
`BookListNumbering`, los handlers, `LocationHandler`, `RecordNameUniqueness` y los campos) sin
encontrar diferencias. Se crearon los siete `docs/behaviour/Book_List*.md` y se actualizó
`Book__c.md` (frase y `Desde` de la cascada de Libro-Autor, texto añadido y `Desde` de «No se
puede borrar si tiene ediciones», sección nueva «No se puede borrar si está en alguna lista»).
Comprobaciones: los 11 anclajes internos nuevos resuelven; gate de lint sin Critical ni High
(547 avisos: 124 Moderate, 401 Low, 22 Info); gate de tests 393/393 con cobertura ≥ 90 % por
clase. Sin deploy (no cambia nada bajo `force-app/`). Sin verificación del propietario.
Deviations: ninguna. Matiz: en las claves de fase, carril e hilo el texto dice «si falta una
parte, queda vacía»; `LocationHandler` no vacía la clave si falta la lista, pero la relación
es master-detail obligatoria, así que ese caso no se puede dar.
Why: la tarea no tenía parte verificable solo por el propietario.
Alternatives rejected: ninguna.
Files touched: `docs/behaviour/Book__c.md`, `docs/behaviour/Book_List__c.md`,
`docs/behaviour/Book_List_Phase__c.md`, `docs/behaviour/Book_List_Lane__c.md`,
`docs/behaviour/Book_List_Thread__c.md`, `docs/behaviour/Book_List_Item__c.md`,
`docs/behaviour/Book_List_Thread_Item__c.md`, `docs/behaviour/Book_List_Item_Link__c.md`
