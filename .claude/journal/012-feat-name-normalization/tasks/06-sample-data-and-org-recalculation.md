# Task 06 — sample-data-and-org-recalculation

Branch: feat/name-normalization
Depends on: 02, 03, 04, 05
Next: 07

## Objective

Revisar los datos de ejemplo de `data/sample/` con las reglas nuevas y dejar todos los
registros de la org (datos de ejemplo y VV.AA.) con su visible y su normalizado calculados,
mediante clean + update de VV.AA. + load, cada comando aprobado por el owner.

## Context (spec slice)

### Registros que ya existen (spec, literal)

- Todos los registros de la org, incluidos VV.AA. y los datos de ejemplo, acaban con los
  dos campos calculados. Hoy la org solo tiene los datos de ejemplo (cargados con
  `scripts/sample-data.js`) y VV.AA. (dato semilla, `data/seed/`). Cómo (owner,
  2026-12-22):
  1. Revisar los JSON de `data/sample/` con las reglas nuevas (nombres que pasan a chocar,
     autores con dos libros del mismo título normalizado) y ajustar lo necesario; los
     cambios se enseñan al owner.
  2. Tras el deploy de la feature: `clean` de los datos de ejemplo; consultas que confirmen
     que en los 14 objetos no queda nada salvo VV.AA. en `Author__c` (si queda algo que no
     viene del script, se para y se enseña al owner); update del registro de VV.AA.
     (buscado por `Code__c` = `VVAA`, `Name` = «VV.AA.») para que el trigger le calcule los
     campos, conservando su Id; `load` de los datos de ejemplo; consultas finales que
     confirmen que ningún registro tiene el normalizado vacío.
  3. Cada comando se anuncia y lo aprueba el owner.

### Los 14 objetos con nombre afectado

`Book__c`, `Author__c`, `Saga__c`, `Universe__c`, `Collection__c`, `Edition__c`,
`House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List__c`, `Book_List_Phase__c`,
`Book_List_Lane__c` y `Book_List_Thread__c`. Todos tienen `Normalized_Name__c` (tareas
02–04). `Author__c` tiene también `Alias__c` (Text 254) y `Normalized_Alias__c`; con el
alias vacío, `Normalized_Alias__c` queda vacío.

### Reglas del normalizado (spec, resumidas para la revisión de datos)

- Espacios: se quitan los de los extremos; cada tramo interior de espacios, tabuladores o
  saltos de línea queda en un solo espacio.
- Todo en minúsculas.
- Si la primera palabra es exactamente un artículo español (el, la, los, las, lo, un, una,
  unos, unas), sin signos pegados y seguida de espacio, pasa al final tras «, »: «La Isla
  del Tesoro» → «isla del tesoro, la». El artículo se detecta antes de quitar tildes («Él»
  no es artículo). Un nombre que es solo un artículo no mueve nada. Los artículos de otros
  idiomas no se mueven («The Hobbit» → «the hobbit»).
- Signos y guiones se conservan tal cual.
- Tildes y diéresis fuera: á à â ä ã å → a; é è ê ë → e; í ì î ï → i; ó ò ô ö õ → o;
  ú ù û ü → u; ý ÿ → y; ç → c. La ñ y cualquier otra letra (ø, æ, œ, ß, ł…) solo pasan a
  minúsculas.

### Unicidad (spec)

- En toda la app, comparada por el normalizado: `Author__c`, `Saga__c`, `Universe__c`,
  `Collection__c`, `House__c`, `Book_List__c`.
- Dentro de su padre (`Unique_Key__c` = Id del padre + `|` + normalizado): `Room__c`
  (padre `House__c`), `Bookcase__c` (padre `Room__c`), `Shelf__c` (padre `Bookcase__c`),
  `Book_List_Phase__c`, `Book_List_Lane__c` y `Book_List_Thread__c` (padre `Book_List__c`).
- `Book__c` y `Edition__c` no son únicos por nombre.

### Libros duplicados (spec)

- Un autor no puede estar vinculado (`Book_Author__c`) a dos libros con el mismo título
  normalizado. Excepción: VV.AA. (`Author__c` con `Code__c` = `VVAA`) no cuenta.

### Lecciones de datos que aplican

- Los datos de ejemplo son temporales (load → test → clean), sin comprobaciones previas
  de colisión en el script; `data/sample/loaded-ids.json` está en `.gitignore`.
- `node scripts/sample-data.js load` y `clean` tardan más de 2 minutos: se lanzan en
  segundo plano.
- `load` no carga nada si existe `data/sample/loaded-ids.json`. `clean` borra solo los Ids
  de ese fichero, de hijos a padres, y lo elimina al terminar; si se para a medias, se
  relanza y sigue donde quedó. Si el fichero no existe, no borra nada.
- La semilla VV.AA. está en `data/seed/Author__c.json` (`Name` «VV.AA.», `Code__c`
  `VVAA`) y no forma parte de los datos de ejemplo: el script no la carga ni la borra.

## Work order

### Paso 1 — Revisión de `data/sample/` (sin tocar la org)

1. Leer los JSON de `data/sample/` de los 14 objetos y `Book_Author__c.json`, y
   `sample-plan.json` para el orden. Las referencias `@Ref` indican el padre o el libro y
   autor de cada registro.
2. Calcular, a mano y con las reglas de arriba, el normalizado de cada `Name` y comprobar:
   - a. dos registros del mismo objeto de unicidad en toda la app con el mismo normalizado;
   - b. dos hermanos (mismo `@Ref` de padre) del mismo objeto hijo con el mismo
     normalizado;
   - c. un autor distinto de VV.AA. vinculado en `Book_Author__c.json` a dos libros cuyos
     títulos tienen el mismo normalizado;
   - d. un `Alias__c` de más de 254 caracteres o un `Name` de más de 80.
3. Enseñar al owner el resultado en una tabla: fichero, registro (`referenceId`), valor
   actual, normalizado y qué regla rompe. Los nombres nuevos los decide el owner: no
   proponer valores, preguntar una vez y esperar.
   - Si no hay nada que choque, decírselo al owner y no tocar ningún JSON.
   - No cambiar valores solo para ponerlos en title case: el trigger los escribe bien al
     cargar.
4. Aplicar en los JSON solo los cambios que el owner apruebe, sin cambiar `referenceId` ni
   ningún otro campo, y anotarlos en `012-decisions.md`.
5. Si se ha cambiado algún JSON, ejecutar `scripts/gates/run-lint.sh` (leer antes
   `.claude/instructions/gates.md`).

### Paso 2 — Recálculo en la org

Antes de empezar, comprobar con `git log` que están confirmadas las tareas 02, 03, 04 y 05
(los cuatro triggers ya están desplegados al cerrar cada una). Si falta alguna, parar y
decírselo al owner.

Cada comando: se anuncia en una frase (comando exacto, qué hace y por qué ahora), espera
la aprobación del owner, va solo en su llamada, sin `cd`, pipes ni redirecciones, y su
salida se lee entera. Si un comando falla o da algo distinto de lo esperado, parar y
enseñar la salida al owner, sin buscar otro camino.

1. **Clean**, en segundo plano: `node scripts/sample-data.js clean`.
   - Esperado: «Datos de ejemplo borrados: …» o «No hay datos de ejemplo cargados…».
2. **Consultas de vacío**, una llamada por objeto, en este orden:
   - `sf data query --query "SELECT Id, Name, Code__c FROM Author__c" --target-org biblioteca`
     → esperado: un solo registro, `Name` «VV.AA.» y `Code__c` `VVAA`. Apuntar su Id.
   - Para cada uno de los otros 13 (`Book__c`, `Saga__c`, `Universe__c`, `Collection__c`,
     `Edition__c`, `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List__c`,
     `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`):
     `sf data query --query "SELECT Id, Name FROM <Objeto>" --target-org biblioteca` →
     esperado: 0 registros.
   - Si queda cualquier otro registro, parar y enseñárselo al owner. No borrarlo.
3. **Update de VV.AA.**, con el Id de la consulta anterior:
   `sf data update record --sobject Author__c --record-id <Id> --values "Name='VV.AA.'" --target-org biblioteca`.
   Después:
   `sf data query --query "SELECT Id, Name, Normalized_Name__c, Alias__c, Normalized_Alias__c FROM Author__c WHERE Code__c = 'VVAA'" --target-org biblioteca`
   → esperado: el mismo Id, `Name` «VV.AA.», `Normalized_Name__c` «vv.aa.», `Alias__c` y
   `Normalized_Alias__c` vacíos.
4. **Load**, en segundo plano: `node scripts/sample-data.js load`.
   - Esperado: «Datos de ejemplo cargados: N registros…». Si falla, parar y enseñar la
     salida entera; no ejecutar `clean` sin que el owner lo apruebe.
5. **Consultas finales**, una llamada por objeto, para los 14:
   `sf data query --query "SELECT COUNT() FROM <Objeto> WHERE Normalized_Name__c = null" --target-org biblioteca`
   → esperado: 0 en todos. Y además:
   `sf data query --query "SELECT COUNT() FROM Author__c WHERE Alias__c != null AND Normalized_Alias__c = null" --target-org biblioteca`
   → esperado: 0.
6. Enseñar al owner una tabla con el resultado de cada consulta final.

### Cierre

- Anotar en `012-decisions.md` (en castellano) qué se cambió en `data/sample/` y por qué, o
  que no hizo falta, y el Id de VV.AA. conservado.
- Commit por `.claude/instructions/git.md` con los JSON cambiados (si los hay),
  `012-decisions.md`, `012-plan.md` (casilla 06 marcada) y `status.md` apuntando a la 07.
  `loaded-ids.json` no se sube (está en `.gitignore`).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Revisión de `data/sample/` enseñada al owner y solo aplicados los cambios que ha
      aprobado (o confirmado que no hacía falta ninguno).
- [ ] `scripts/gates/run-lint.sh` green (si se ha cambiado algún fichero).
- [ ] Tras el clean, en los 14 objetos solo queda VV.AA. en `Author__c`.
- [ ] VV.AA. conserva su Id y tiene `Normalized_Name__c` «vv.aa.».
- [ ] Load correcto: «Datos de ejemplo cargados: N registros».
- [ ] En los 14 objetos, 0 registros con `Normalized_Name__c` vacío; en `Author__c`, 0
      con alias y sin `Normalized_Alias__c`.
- [ ] `scripts/gates/run-tests.sh` green en el pre-commit.
- [ ] Sin cambios de metadata ni Apex: no hay deploy en esta tarea.

**Owner verification:** ninguna en el navegador. El owner aprueba cada comando y los
cambios de datos del paso 1 durante la tarea.

## Out of scope for this task

- Metadata, Apex, tests y `docs/behaviour/` (la documentación es la tarea 07).
- `scripts/sample-data.js` y `data/seed/Author__c.json`: no se cambian. VV.AA. no se
  vuelve a importar ni se borra; solo se actualiza en la org.
- Nombres nuevos de los datos de ejemplo que no haya decidido el owner.
- Borrar a mano registros que no vengan del script.
- Objetos sin nombre afectado (`Book_Author__c`, `Book_Edition__c`, `Copy__c`,
  `Book_List_Item__c`, `Book_List_Item_Link__c`, `Book_List_Thread_Item__c`): solo los
  toca el script al hacer clean y load.
