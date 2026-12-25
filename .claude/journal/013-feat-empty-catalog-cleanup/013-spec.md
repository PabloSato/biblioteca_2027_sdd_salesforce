# Spec — 013 feat/empty-catalog-cleanup

Status: In progress

## Goal (the destination)

Las sagas, los universos y las colecciones se borran solos en cuanto se quedan vacíos, para
que el owner (único usuario de la biblioteca) no tenga que limpiar a mano registros que ya
no usa nadie. Solo se borra lo que se ha quedado vacío; nada que esté recién creado y sin
contenido, y nunca autores ni ubicaciones.

## In scope

- Borrado automático de `Saga__c`, `Universe__c` y `Collection__c` cuando se quedan vacíos
  por un borrado de un hijo o por un cambio (o vaciado) del lookup de un hijo.
- Encadenado: copia → edición (ya existe) → colección; libro → saga → universo; libro
  (universo propio) → universo; saga → universo.
- Funcionamiento con 200 registros en una sola operación.
- Tests de las dos cadenas completas.
- Documentación en `docs/behaviour/` (owner: siempre se documenta todo): en `Saga__c`,
  `Universe__c` y `Collection__c`, una entrada «Se borra sola al quedarse vacía», con su
  limitación al restaurar desde la papelera; en `Book__c`, `Edition__c` y `Copy__c`, un
  resumen enlazado, porque disparan el borrado; y la entrada de `Copy__c` sobre la edición
  menciona que encadena con la colección.

## Out of scope

- Autores (`Author__c`) y ubicaciones (`House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`):
  nunca se borran solos.
- Limpiar una sola vez las sagas, los universos y las colecciones que ya están vacíos en la
  org: lo que hay hoy son datos de prueba y no importa lo que les pase (owner). La feature
  solo actúa sobre lo que se vacíe a partir de su despliegue.
- Cambiar los bloqueos actuales al borrar a mano una saga, un universo o una colección con
  contenido, ni sus mensajes.
- Cambiar el borrado automático de la edición al perder su última copia
  (`CopyHandler.deleteEditionsLeftWithoutCopies`), salvo que ahora encadena con la colección.

## Requirements — observable behaviour

### Cuándo está vacío cada catálogo

- Saga (`Saga__c`): ningún libro (`Book__c`) la tiene en `Book__c.Saga__c`.
- Universo (`Universe__c`): ninguna saga la tiene en `Saga__c.Universe__c` y ningún libro la
  tiene en `Book__c.Universe__c` («Universo propio»).
- Colección (`Collection__c`): ninguna edición (`Edition__c`) la tiene en
  `Edition__c.Collection__c`.

### Qué dispara la comprobación

- Se comprueba el padre **anterior** de un hijo cuando:
  - el hijo se borra (desde la interfaz, por API o por el propio borrado automático), o
  - el hijo cambia o vacía su lookup a ese padre.
- Lookups que intervienen: `Book__c.Saga__c`, `Book__c.Universe__c`, `Saga__c.Universe__c`,
  `Edition__c.Collection__c`.
- Si el padre anterior ha quedado vacío al final de la operación, se borra.
- Solo cuenta quedarse vacío: una saga, un universo o una colección que se crean o se
  editan sin contenido no se borran.
- Si en la misma operación un padre pierde un hijo y gana otro, no se borra: cuenta cómo
  queda al final. Por ejemplo, si en una misma actualización el libro A pasa de la saga S1 a
  la S2 y el libro B de la S2 a la S1, no se borra ninguna de las dos.
- Ejemplos de padre anterior:
  - Un libro pasa de la saga S (del universo U) a tener U como universo propio: si S queda
    vacía se borra; U no, porque ahora tiene ese libro.
  - Una saga pasa del universo U1 al U2, o se le vacía el universo: se comprueba U1.
  - Una edición pasa de la colección C1 a la C2, o se le vacía la colección: se comprueba C1.
- Un universo o una colección que nunca tuvo contenido directo también se borra si se queda
  vacío por perder su último hijo. Ejemplo: el universo U solo tiene la saga S; al borrarse S
  (sola o a mano), U se borra. Una saga vacía que no ha perdido nada en la operación no se
  borra, aunque su universo sí se compruebe.

### Encadenado

- Al borrar el último libro de una saga se borra la saga; si con eso su universo queda
  vacío, también se borra el universo.
- Al borrar a mano una saga vacía, o al cambiarle o vaciarle el universo, se comprueba su
  universo anterior.
- Al borrar la última copia de una edición, la edición se borra (comportamiento actual); si
  era la última edición de su colección, se borra también la colección. Igual al borrar a
  mano una edición o al cambiarle o vaciarle la colección.

### Sin aviso

- El borrado automático es silencioso (owner): el borrado o el cambio del hijo se guarda como
  siempre, sin ningún mensaje, y el padre vacío desaparece (queda en la papelera). Igual que
  hoy se borra sola la edición.

### Si el borrado automático falla

- Todo o nada (owner): si una saga, un universo o una colección que se ha quedado vacía no se
  puede borrar, la operación que lo provocó (borrar el hijo o cambiarle el lookup) también
  falla con el mensaje de la plataforma y no se guarda nada de ella. Es el mismo
  comportamiento que ya tiene hoy la copia cuando su edición no se puede borrar.
- En una operación de varios registros (por ejemplo, una carga por API que borra 200 libros)
  falla la operación entera aunque solo uno de los padres no se pueda borrar: no se guarda
  ningún cambio de los hijos ni se borra ningún padre, y sale el mensaje de la plataforma.

### Restaurar desde la papelera (limitación conocida)

- El borrado automático es un borrado normal: la saga, el universo o la colección borrados
  van a la papelera y se pueden restaurar.
- No hay lógica nueva al restaurar (owner). Para recuperar un hijo con su padre borrado
  solo, hay que restaurar primero el padre y después el hijo (por ejemplo, la saga y después
  el libro), igual que la edición y la copia hoy.
- Restaurar solo el padre lo deja vacío y no se vuelve a borrar solo, porque restaurar no es
  quedarse vacío.
- Qué hace la plataforma al restaurar un hijo cuyo padre sigue borrado no se ha comprobado;
  se documenta como no comprobado.

## Constraints

- Apex, con el patrón del repo: un trigger por objeto, con su handler.
- Funciona con 200 registros en una sola operación.
- Tests (los escribe `test-writer`) de las dos cadenas completas: copia → edición →
  colección y libro → saga → universo.

## Impact on existing behaviour

Análisis parcial: la metadata no muestra todo lo que depende de estos objetos.

- `Saga__c` — «No se puede borrar si tiene libros» → se respeta igual; el borrado automático
  solo actúa sobre sagas ya vacías, que este bloqueo deja pasar.
- `Universe__c` — «No se puede borrar si tiene sagas o libros» → igual que arriba.
- `Collection__c` — «No se puede borrar si tiene ediciones» → igual que arriba.
- `Copy__c` — «Al borrar o mover la última copia se borra su edición» → ahora encadena con la
  colección de esa edición. Hoy, si la edición no se puede borrar, el borrado o el cambio de
  la copia falla con el mensaje de la plataforma.
- `Edition__c` — «Se borra sola al quedarse sin copias» → ese borrado ahora dispara la
  comprobación de su colección. Hoy borrar una edición o cambiarle la colección no tiene
  ningún efecto sobre la colección.
- `Saga__c` → `Universe__c` — hoy borrar una saga o cambiarle el universo no tiene ningún
  efecto sobre el universo; ahora lo comprueba.
- `Book__c` — «Limitación conocida: restaurar un libro desde la papelera» → el borrado
  automático hará más frecuente restaurar un libro cuya saga o universo ya no existe.
- `scripts/sample-data.js clean` — borra en orden inverso y salta los registros que ya no
  existen, así que tolera que una saga, un universo o una colección de ejemplo se hayan
  borrado solos antes.

## Acceptance (feature-level)

- Los tests de las dos cadenas completas pasan, incluidos con 200 registros.
- `docs/behaviour/` describe el comportamiento nuevo en los seis objetos.
- (owner-verified) En la org, borrar el último libro de una saga de un universo sin más
  contenido borra la saga y el universo.

## Open questions

Ninguna.
