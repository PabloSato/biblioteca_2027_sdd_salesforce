# Diario 001 — feat/catalog-base-objects — Decisiones

Rama: feat/catalog-base-objects

## Registro de decisiones

<!-- Solo se añade. Las entradas nuevas van al final. Nunca se editan ni se borran entradas anteriores. -->

### 2026-12-10 — Tarea 01: XML de los GVS generado a partir de las tablas de la tarea

Decisión: Los cuatro ficheros `*.globalValueSet-meta.xml` se generaron con un script
desechable (en el scratchpad, sin commit) que lee las tablas de valores de
`tasks/01-global-value-sets.md` y escribe XML estándar de GlobalValueSet (UTF-8,
`sorted=false`, valores por defecto solo en `Language.Spanish` y `ReadingStatus.Pending`).
Motivo: evitar errores de transcripción en los 117 valores de `Tag`; no existe generador `sf`
para GVS.
Alternativas descartadas: escribir a mano los 117 valores.
Ficheros tocados: force-app/main/default/globalValueSets/{EditionType,Tag,Language,ReadingStatus}.globalValueSet-meta.xml

### 2026-12-10 — Tarea 01: el sufijo `__gvs` de los avisos del despliegue no es el nombre API

Decisión: Se mantienen los nombres API de los GVS sin sufijo (`EditionType`, `Tag`,
`Language`, `ReadingStatus`). El dry-run y el despliegue real (API v68.0) muestran avisos como
`GlobalValueSet, EditionType__gvs, returned from org, but not found in the local project`,
pero `sf org list metadata --metadata-type GlobalValueSet` muestra `fullName` = `EditionType`
etc., y el retrieve por `GlobalValueSet:<Name>` funciona. Los avisos son ruido inofensivo.
Motivo: comprobado en el org tras el despliegue (el propietario aprobó el despliegue para
verificarlo).
Alternativas descartadas: renombrar los ficheros a `<Name>__gvs`, que no es el nombre API real.
Ficheros tocados: ninguno.

### 2026-12-10 — Tarea 01: comando de retrieve para verificar — `--output-dir` falla fuera del proyecto

Decisión: Para recuperar metadata al scratchpad y verificarla, usar
`sf project retrieve start --metadata <Type:Name> ... --target-org biblioteca --target-metadata-dir <scratchpad>/<dir> --unzip`
(formato metadata; los ficheros quedan en `<dir>/unpackaged/unpackaged/<carpeta del tipo>/`).
El comando escrito en la tarea, `... --output-dir <scratchpad>/gvs`, FALLÓ con
`Error (OutputDirOutsideProjectError): The output directory must be inside the current
project.`: `--output-dir` solo acepta rutas dentro del proyecto. Las tareas futuras que
verifiquen por retrieve deben usar `--target-metadata-dir` (el propietario pidió dejarlo
anotado).
Motivo: mantiene el repositorio limpio (no se recupera nada dentro del proyecto) y permite
comparar org y local.
Alternativas descartadas: `--output-dir` a una carpeta dentro del proyecto (ensuciaría el
árbol de trabajo o podría acabar en el stage).
Ficheros tocados: ninguno.

### 2026-12-10 — Tarea 02: `Collection__c` sin `gender` — el idioma del org es inglés

Decisión: Se quitó `<gender>Feminine</gender>` de `Collection__c.object-meta.xml`
(desviación respecto a la tarea 02, que pedía `gender Feminine`). Se mantienen
`startsWith Consonant` y las etiquetas en castellano. Decisión del propietario.
Motivo: el org `biblioteca` tiene como idioma por defecto `en_US`; el despliegue falla con
`Cannot specify a gender for a gender neutral language`. En un org en inglés el género no
tiene efecto visible.
Alternativas descartadas: que el propietario cambie por clics el idioma por defecto del org a
castellano y mantener `gender Feminine`.
Se aplica a: tareas 03/04 (`Saga__c`, `Universe__c`): mismo org, misma restricción.
Ficheros tocados: force-app/main/default/objects/Collection__c/Collection__c.object-meta.xml

### 2026-12-10 — Tarea 02: error propio para nombre vacío — «El nombre es obligatorio.»

Decisión: `RecordNameUniqueness.enforce` añade `addError('Name', 'El nombre es obligatorio.')`
a todo registro cuyo `Name`, ya recortado, sea nulo o vacío (en insert y en update). El
mensaje es fijo en la clase compartida (el mismo para Colección, Saga y Universo); la firma de
`enforce` no cambia. Desviación respecto al paso 1 de la tarea 02 («no añadir error propio»).
Decisión del propietario; texto del mensaje elegido por el propietario.
Motivo: el test en rojo demostró que la plataforma NO rechaza un registro de objeto
personalizado con `Name` nulo o vacío por API o carga de datos: lo guarda con su Id como
nombre. La especificación exige que «no se puede guardar un registro sin nombre», también
desde cargas de datos o API.
Alternativas descartadas: «Escribe un nombre.»; aceptar el hueco (la interfaz lo bloquea, la
API no).
Ficheros tocados: force-app/main/default/classes/RecordNameUniqueness.cls,
RecordNameUniquenessTest.cls, CollectionTriggerTest.cls

### 2026-12-10 — Tarea 02: registro de decisiones traducido al castellano

Decisión: Se tradujo al castellano todo `001-decisions.md`, incluidas las entradas anteriores
(excepción explícita a la regla de solo añadir). Se mantienen tal cual los nombres API, las
rutas, los comandos y los mensajes literales de error de la plataforma.
Motivo: el propietario cambió `.claude/rules/journal.md` para que el registro se escriba en
castellano (lo lee él) y pidió traducir todo lo existente.
Alternativas descartadas: traducir solo las entradas nuevas.
Ficheros tocados: .claude/journal/001-feat-catalog-base-objects/001-decisions.md

### 2026-12-10 — Tarea 02: interfaz en inglés con etiquetas en castellano — se acepta la mezcla

Decisión: El org y el usuario del propietario siguen en inglés (Setup más fácil de usar en
inglés). Las etiquetas de nuestra metadata siguen en castellano. Se acepta que los textos de
la propia interfaz de Salesforce salgan en inglés junto a nuestras etiquetas (p. ej.
"New Colección" en lugar de "Nueva Colección"). La tarea 02 queda verificada por el
propietario en el org (pestaña con icono de libros, ficha y layout, error de duplicado en la
interfaz y permission set asignado).
Motivo: los textos estándar de la interfaz siguen el idioma del usuario y no hay forma de
tener Setup en inglés y los botones en castellano a la vez.
Alternativas descartadas: poner solo el usuario en castellano (Setup también saldría en
castellano); etiquetas en inglés con traducciones al castellano como metadata (choca con la
regla «labels en español» y obligaría a replanificar).
Ficheros tocados: ninguno.

### 2026-12-10 — Tarea 03: `Universe__c` sin `gender`

Decisión: `Universe__c` se crea sin el atributo `gender`, aunque la tarea decía `Masculine`.
Motivo: el org tiene el idioma por defecto `en_US` y ahí los objetos personalizados no
admiten `gender` (el despliegue falla); misma decisión que en la tarea 02 con `Collection__c`.
Alternativas descartadas: cambiar el idioma por defecto del org.
Ficheros tocados: force-app/main/default/objects/Universe__c/Universe__c.object-meta.xml

### 2026-12-10 — Tarea 03: icono de la pestaña `Custom68: Globe`

Decisión: la pestaña "Universos" usa `--icon 68` (`Custom68: Globe`). El número se identificó
en la tabla de motivos del propio plugin de `sf` (`plugin-sobject`, `schema generate tab`),
porque no se pudo consultar la página de iconos de Salesforce desde el proxy. Era el único
motivo de globo/planeta; el resto de candidatos eran Luna, Estrella, Sol y Mapa. Verificado
visualmente por el propietario.
Motivo: la tarea pedía un icono de planeta/globo y no inventar el número.
Alternativas descartadas: `Custom10: Moon`, `Custom11: Star`, `Custom3: Sun`, `Custom78: Map`.
Ficheros tocados: force-app/main/default/tabs/Universe__c.tab-meta.xml

### 2026-12-10 — Tarea 03: reutilización de `RecordNameUniqueness` y convenciones del test

Decisión: `UniverseTrigger` solo llama a `RecordNameUniqueness.enforce(...)` con el mensaje
«Ya existe un universo con ese nombre.»; no se tocó `RecordNameUniqueness`. El caso sin
nombre devuelve «El nombre es obligatorio.» (decisión de la tarea 02). `UniverseTriggerTest`
declara `with sharing` y todas las consultas `COUNT()` llevan `LIMIT 1000` (regla
apex-safe-defaults). Los avisos de PMD (Moderate/Low, sin Critical ni High) son los mismos
que ya existían en las otras clases de test, porque los asserts están en métodos auxiliares.
Motivo: cumplir el alcance de la tarea y las reglas de Apex del proyecto.
Alternativas descartadas: modificar `RecordNameUniqueness` para parametrizar mensajes.
Ficheros tocados: force-app/main/default/triggers/UniverseTrigger.trigger,
force-app/main/default/classes/UniverseTriggerTest.cls

### 2026-12-10 — Tarea 04: `Saga__c` sin `gender`

Decisión: `Saga__c` no lleva `gender`, aunque la tarea decía «Feminine». El org está en `en_US`
y el despliegue falla con `gender` en objetos custom (decisión de la tarea 02). Confirmado por
el propietario antes del Gate A; el fichero de la tarea se corrigió.
Motivo: contradicción entre la tarea y una decisión durable previa.
Alternativas descartadas: dejar `gender` Feminine (rompe el despliegue).
Ficheros tocados: force-app/main/default/objects/Saga__c/Saga__c.object-meta.xml

### 2026-12-10 — Tarea 04: icono de la pestaña `Custom67: Gears`

Decisión: la pestaña "Sagas" usa `--icon 67` (`Custom67: Gears`). El catálogo de motivos del
plugin `sf` (`plugin-sobject`) no tiene ninguna cadena ni eslabones; los candidatos por nombre
eran Gears, Keys y Building Block. Aprobado en el Gate A y verificado en el org por el propietario.
Motivo: no existe un icono de cadena en el catálogo estándar de pestañas custom.
Alternativas descartadas: `Custom76: Keys`, `Custom57: Building Block`.
Ficheros tocados: force-app/main/default/tabs/Saga__c.tab-meta.xml

### 2026-12-10 — Tarea 04: bloqueo de borrado de Universe y relación Saga → Universe

Decisión: `Saga__c.Universe__c` es un lookup opcional con `deleteConstraint` SetNull y
`relationshipName` Sagas; el bloqueo lo hace `UniverseTrigger` en `before delete` con una sola
consulta `WITH USER_MODE` y `addError` con el mensaje personalizado, sin crear clases nuevas.
`SagaTrigger` solo llama a `RecordNameUniqueness.enforce(...)` («Ya existe una saga con ese
nombre.»). El aviso PMD `AvoidLogicInTrigger` (Moderate) es consecuencia de dejar la lógica en
el trigger, como exigía la tarea. En el `LibraryManager`, `fieldPermissions` debe ir antes de
los `objectPermissions` (el XML los exige contiguos y ordenados).
Motivo: cumplir la tarea sin cambiar `RecordNameUniqueness` ni crear clases no aprobadas.
Alternativas descartadas: restricción nativa Restrict del lookup (mensaje técnico).
Ficheros tocados: force-app/main/default/triggers/UniverseTrigger.trigger,
force-app/main/default/triggers/SagaTrigger.trigger,
force-app/main/default/objects/Saga__c/fields/Universe__c.field-meta.xml,
force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml

### 2026-12-10 — Tarea 05: icono de la pestaña Sagas `Custom8: Diamond`

Decisión: la pestaña "Sagas" pasa de `Custom67: Gears` a `Custom8: Diamond` (elección del
propietario en el replan; sustituye a la decisión de la tarea 04). Desplegado y recuperado del
org con `motif` = `Custom8: Diamond`; verificado visualmente por el propietario.
Motivo: el catálogo estándar no tiene icono de cadena y el propietario prefirió el diamante.
Alternativas descartadas: `Custom67: Gears`, `Custom76: Keys`, `Custom57: Building Block`.
Ficheros tocados: force-app/main/default/tabs/Saga__c.tab-meta.xml

### 2026-12-10 — Tarea 06: documentación de comportamientos verificada contra el código

Decisión: se crearon `docs/behaviour/{Collection__c,Universe__c,Saga__c}.md` con el contenido
literal de la tarea, tras comprobar cada entrada contra `CollectionTrigger`, `SagaTrigger`,
`UniverseTrigger`, `RecordNameUniqueness` y `Saga__c.Universe__c`: eventos, mensajes carácter a
carácter, plegado (`ñ` no se pliega, `ç` → `c`), primer registro del lote gana y bloqueo de
borrado. No hubo discrepancias.
Observación (sin cambios): `UniverseTrigger` y `RecordNameUniqueness` consultan en modo usuario,
así que registros no visibles para el usuario por permisos o sharing no cuentan en el bloqueo de
borrado ni en la unicidad. Las entradas describen el comportamiento general.
Motivo: cumplir la tarea sin tocar `force-app/`.
Alternativas descartadas: ninguna.
Ficheros tocados: docs/behaviour/Collection__c.md, docs/behaviour/Universe__c.md,
docs/behaviour/Saga__c.md
