# Análisis del fallo: tarea 02 (`feat/book-list`), rojo de `BookListPhaseTriggerTest`

## Resumen

El rojo de la tarea 02 salió con **4 tests de 26 fallando por una causa que no es una
aserción**. El fallo no es de implementación ni de permisos. Es un defecto de construcción
de los tests que ya se había visto antes en el proyecto y que se repite.

## Qué pasó

1. `sf-admin` creó el objeto y los campos, y se añadieron los permisos de `LibraryManager`.
   Todo coincidía con el encargo.
2. `test-writer` escribió los 26 tests. No pudo ejecutarlos, porque el directorio de trabajo
   de la sesión estaba mal y el hook le bloqueó la ruta absoluta del gate.
3. Se ejecutó `scripts/gates/run-tests.sh`. Tardó unos 2 min 39 s y falló 17 de 260. Los 243
   restantes pasaron.
   - **13 de los 17** están en rojo en aserción, como pedía la tabla de rojo esperado.
   - **4 de los 17** no cumplen la tabla:
     - `renameToExistingNameIsRejected`
     - `changeOrderToExistingIsRejected`
     - `changeOrderToFreeValueSucceeds`
     - `updateWithoutChangesSucceeds`

## Causa técnica

Los 4 tests hacen un `Database.update` con la misma instancia que devolvió el insert
(`savedPhase(...)`). Esa instancia lleva `Book_List__c` asignado, y ese campo es un
master-detail no reparentable. La plataforma rechaza el update con
`CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` («fields being inaccessible… Book_List__c») antes de
ejecutar el trigger.

- **Comprobado:** las líneas 187, 303, 320 y 342 del test reutilizan el registro devuelto
  por `savedPhase`.
- **No comprobado:** el cuerpo de `savedPhase`.
- **Arreglo previsible:** en el update, usar un registro con solo `Id` y el campo que cambia.

## Por qué sigue pasando (hipótesis por verificar)

Esta es la parte que debe examinar la sesión de replanificación. Los hechos conocidos:

- **El conocimiento ya existía, pero no llega al sitio donde se usa.**
  - `status.md` lo recoge desde la tarea 04 de la rama 005: «fields being inaccessible»
    también aparece al actualizar un master-detail no reparentable.
  - La tarea 02 lo menciona al final de «Project rules that apply», pero en el contexto de
    los permisos.
  - El **contrato de tests del paso 3 no dice nada** sobre cómo construir el registro de un
    update. Solo el test `listCannotBeChanged` lleva la nota.
- **No se sabe si `test-writer` lee `status.md` ni su propia definición**
  (`.claude/agents/test-writer.md`). Su informe habla solo de su contrato y no cita ninguna
  regla heredada. Si no las lee, cualquier lección que solo viva en `status.md` o en el log
  de decisiones no le llega.
- **El plan ya tiene una regla para esto.** `CLAUDE.md` dice que una lección solo escrita en
  el log o en `status.md` no está aplicada, y que hay que corregir la tarea pendiente. Aquí
  no se aplicó a la plantilla de contratos de tests, que sigue siendo la causa común en las
  tareas con master-detail.
- **El rojo se descubre tarde.** Hay que escribir los tests, desplegar en seco (unos 2,5 min)
  y solo entonces se ve el fallo. Nadie revisa los tests contra reglas conocidas antes de
  ejecutarlos.

## Fallo secundario (de entorno, no de diseño)

`test-writer` no pudo sacar el rojo por dos causas encadenadas:

- Su directorio de trabajo no era `/app/workspace`.
- El hook `guard-bash.py` bloquea las rutas absolutas a `scripts/gates`.

Eso costó una vuelta extra. El directorio de trabajo se quedó cambiado por un comando de
revisión de ficheros dentro de la carpeta del objeto, y hubo que restaurarlo con un `cd`
aparte.

## Preguntas para la sesión de replanificación

1. ¿`test-writer` carga `status.md` y `.claude/rules/*`, o solo recibe el fichero de la
   tarea? Si solo recibe la tarea, ¿cómo llegan las lecciones del proyecto hasta él?
2. ¿Deben las plantillas de contratos de tests incluir una sección fija de «trampas conocidas
   de la plataforma»? Candidatas: update de master-detail con Id, rojo esperado de `Name`,
   un error por campo, y el rojo esperado de un test que ya pasa.
3. ¿Debe `test-writer` poder compilar o validar sus tests antes de dar el trabajo por
   entregado, con el directorio de trabajo fijado a `/app/workspace`, para detectar estos
   fallos sin pasar por el gate completo?
4. ¿Merece la pena una revisión barata de los tests (lectura, sin despliegue) antes del
   primer rojo de cada tarea?

## Coste hasta ahora

Un ciclo completo de `sf-admin`, `test-writer` y el gate (2 min 39 s), sin avance en la
implementación. No se ha hecho ninguna corrección de los 4 tests (decisión del owner). La
tarea 02 sigue sin implementación y sin tab ni layouts. No se han tocado `status.md`, el plan
ni el log de decisiones.
