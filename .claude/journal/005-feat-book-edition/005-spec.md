# Spec — 005 feat/book-edition

Status: In progress

## Goal (the destination)

La biblioteca registra Ediciones (`Edition__c`): publicaciones concretas de uno o varios
libros (`Book__c`), unidas a ellos N:M mediante Libro-Edición (`Book_Edition__c`). Una
antología es una edición con varios libros y un libro puede tener varias ediciones; ambos
lados se consultan desde su registro. Los datos se mantienen coherentes: ISBN bien formado y
único, páginas positivas, nº en la colección solo con colección, sin vínculos duplicados en
Libro-Edición ni en Libro-Autor, y sin poder borrar libros o colecciones que tengan
ediciones.

## In scope

- Objeto nuevo `Edition__c` («Edición») con sus campos y reglas.
- Objeto de unión nuevo `Book_Edition__c` («Libro-Edición») entre `Edition__c` y `Book__c`.
- Static resource `Default_Cover` (imagen `image/png`), solo creado y desplegado; nada lo usa.
- Sin vínculos duplicados en `Book_Edition__c` (libro repetido en una edición) y en
  `Book_Author__c` (autor repetido en un libro), con campo `Unique_Key__c` en ambos.
- Bloqueo del borrado de un libro con vínculos de edición y de una colección con ediciones.
- Borrado en cascada de los vínculos al borrar una edición.
- Pestaña «Ediciones», diseños de Edición y Libro-Edición, listas relacionadas nuevas en los
  diseños de Libro y Colección, y permisos en `LibraryManager`.
- Rellenar la clave de los Libro-Autor que ya existen en la org.
- Documentación de comportamiento (`docs/behaviour/`) de `Edition__c`, `Book_Edition__c`,
  `Book__c`, `Book_Author__c` y `Collection__c`, incluida la limitación conocida al restaurar
  desde la papelera.

## Out of scope

- Usar `Default_Cover` en ningún sitio (LWC, fórmula, página): solo se crea el recurso.
- Cualquier cambio en `Author__c`, `Saga__c`, `Universe__c` y la jerarquía de ubicación.
- Comprobar las reglas al restaurar desde la papelera (decisión del owner). Limitación
  conocida, se documenta: si al restaurar una edición otra ya tiene su ISBN, o al restaurar
  un Libro-Edición su edición ya tiene ese libro, la marca Unique impide restaurarlo con el
  error genérico de la plataforma, no con el mensaje propio.
- Página de registro Lightning, app Lightning y cualquier LWC.

## Requirements — observable behaviour

### `Edition__c` — «Edición» (plural «Ediciones»)

- **Nombre** (`Name`) — campo `Name` estándar, texto, obligatorio, NO único: dos ediciones
  pueden llamarse igual. Al crear o editar, desde la interfaz o por API, se quitan los
  espacios del principio y del final; si queda vacío, no se guarda y sale «El nombre es
  obligatorio.» en el campo Nombre (la plataforma no rechaza por sí sola un `Name` vacío por
  API: guardaría el Id como nombre). Necesita un trigger before insert/update en
  `Edition__c` (decisión del owner).
- **ISBN** (`ISBN__c`) — Text(13), Unique, opcional: puede haber varias ediciones sin ISBN. Se guarda
  solo con dígitos, sin guiones ni espacios. Regla de validación con REGEX: o 10 caracteres
  (9 dígitos + un dígito o `X` final) o 13 dígitos. Cualquier otra cosa (incluidos guiones)
  da error. No se comprueba el dígito de control. Solo vale la `X` mayúscula: con `x`
  minúscula da error de formato y no se convierte (`843760494x` → error; `843760494X` → se
  guarda) — decisión del owner. El sistema nunca modifica el ISBN escrito.
- **Páginas** (`Pages__c`) — Number(5,0), obligatorio (también por API). Regla de
  validación: entero mayor que 0. 0, negativos y decimales (estos solo pueden llegar por API,
  que no redondea) dan «Las páginas deben ser un número entero mayor que 0.» en Páginas
  (decisión del owner). El sistema no redondea nada.
- **URL de portada** (`Cover_URL__c`) — campo URL, opcional, sin valor por defecto.
- **Tipo de edición** (`Edition_Type__c`) — picklist simple ligado al global value set existente
  `EditionType`. Obligatorio, sin valor por defecto.
- **Idiomas** (`Languages__c`) — picklist multiselección ligado al global value set existente `Language`.
  Opcional. Valor por defecto: el que ya marca el set (`Spanish`, «Español»). En el
  formulario muestra 5 líneas visibles (decisión del owner).
- **Colección** (`Collection__c`) — lookup opcional a `Collection__c`. Relación `Editions`,
  lista relacionada «Ediciones» en la colección. No se puede borrar una colección que tenga
  ediciones.
- **Nº en la colección** (`Collection_Number__c`) — **Number(6,0)** (decisión del owner: cambia
  el Number(6,2) del encargo inicial, porque no se admiten decimales). No único, admite saltos
  (1, 2, 7). Con colección es opcional. Dos reglas de validación, que nunca coinciden:
  - Sin colección tiene que estar vacío: si no, «El nº en la colección solo se puede indicar
    si la edición pertenece a una colección.» en Nº en la colección.
  - Con colección, si tiene valor, tiene que ser un entero mayor que 0: 0, negativos y
    decimales (estos solo pueden llegar por API, que no redondea) dan «El nº en la colección
    debe ser un número entero mayor que 0.» en Nº en la colección. El sistema no redondea
    nada.

- **Nombres API de las reglas de validación** (decisión del owner, Fase 2): `ISBN_Format`
  (formato del ISBN), `Pages_Positive_Integer` (páginas), `Collection_Number_Requires_Collection`
  (nº en la colección sin colección) y `Collection_Number_Positive_Integer` (nº en la
  colección 0, negativo o decimal).

### ISBN único con mensaje propio (decisión del owner)

- Al crear una edición o al cambiarle el ISBN, desde la interfaz o por API, `EditionHandler`
  comprueba si otra edición (en la org o en el mismo lote) ya tiene el mismo ISBN; si es así,
  no se guarda y sale «Ya existe una edición con ese ISBN.» en el campo ISBN. Si una misma
  carga trae dos ediciones con el mismo ISBN, se guarda la primera y se rechaza la siguiente.
  Una edición sin ISBN no se compara con nada. Editar otros campos no lo vuelve a comprobar.
- Solo se comprueba como repetido un ISBN bien formado: uno mal formado da solo el error de
  formato (Salesforce conserva un solo error por campo).
- La marca Unique de `ISBN__c` queda como red de seguridad (`DUPLICATE_VALUE`).

### Errores: textos exactos y `StatusCode` esperado (decisión del owner)

| Caso                                                                                | Campo              | Mensaje                                                                                                            | `StatusCode`                                               |
| ----------------------------------------------------------------------------------- | ------------------ | ------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------- |
| ISBN mal formado (regla de validación)                                              | ISBN               | «El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.» | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| ISBN repetido (`EditionHandler`)                                                    | ISBN               | «Ya existe una edición con ese ISBN.»                                                                              | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Páginas 0, negativas o con decimales (regla de validación)                          | Páginas            | «Las páginas deben ser un número entero mayor que 0.»                                                              | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Páginas vacías / Tipo de edición vacío (obligatorio de plataforma)                  | ese campo          | mensaje estándar de campo obligatorio                                                                              | `REQUIRED_FIELD_MISSING`                                   |
| Nº en la colección sin colección (regla de validación)                              | Nº en la colección | «El nº en la colección solo se puede indicar si la edición pertenece a una colección.»                             | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Nº en la colección 0, negativo o con decimales, con colección (regla de validación) | Nº en la colección | «El nº en la colección debe ser un número entero mayor que 0.»                                                     | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Nombre vacío (`EditionHandler`)                                                     | Nombre             | «El nombre es obligatorio.»                                                                                        | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Libro repetido en una edición (`BookEditionHandler`)                                | Libro              | «Este libro ya está en esta edición.»                                                                              | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Autor repetido en un libro (`BookAuthorHandler`, ya existe)                         | Autor              | «Este autor ya está en este libro.»                                                                                | `FIELD_CUSTOM_VALIDATION_EXCEPTION`                        |
| Borrar libro con ediciones (`BookTrigger`, before delete)                           | registro           | texto de «Bloqueos de borrado»                                                                                     | `FIELD_CUSTOM_VALIDATION_EXCEPTION`, nunca `DELETE_FAILED` |
| Borrar colección con ediciones (`CollectionTrigger`, before delete)                 | registro           | texto de «Bloqueos de borrado»                                                                                     | `FIELD_CUSTOM_VALIDATION_EXCEPTION`, nunca `DELETE_FAILED` |
| Choque con una marca Unique sin pasar por la comprobación (red de seguridad)        | —                  | mensaje de plataforma                                                                                              | `DUPLICATE_VALUE`                                          |

### Pestaña, diseños de página y permisos (decisión del owner)

- **Pestaña** «Ediciones» para `Edition__c`, icono `Custom46: Stamp`. `Book_Edition__c` no
  tiene pestaña (como `Book_Author__c`).
- **Diseño de Edición**: sección «Información» con, en este orden, Nombre (obligatorio), ISBN,
  Páginas (obligatorio), Tipo de edición (obligatorio), Idiomas, URL de portada, Colección y
  Nº en la colección. Lista relacionada «Libros» (`Book_Edition__c` por `Edition__c`) con la
  columna Libro.
- **Diseño de Libro-Edición**: sección «Información» con Número (solo lectura), Edición
  (obligatorio) y Libro (obligatorio).
- **Diseño de Libro** (existente): se añade la lista relacionada «Ediciones»
  (`Book_Edition__c` por `Book__c`) con la columna Edición. El resto no cambia.
- **Diseño de Colección** (existente): se añade la lista relacionada «Ediciones»
  (`Edition__c` por `Collection__c`) con las columnas Nombre, Nº en la colección e ISBN. El
  resto no cambia.
- Ningún diseño muestra la Clave única (`Unique_Key__c`).
- **Permission set `LibraryManager`**: crear, leer, editar y borrar en `Edition__c` y
  `Book_Edition__c`; leer y editar los campos opcionales nuevos de `Edition__c` (ISBN, URL
  de portada, Idiomas, Colección, Nº en la colección); `Book_Edition__c.Unique_Key__c` y
  `Book_Author__c.Unique_Key__c` solo lectura; pestaña Ediciones visible. Los campos
  obligatorios no llevan permiso de campo (como en el resto del proyecto).

### Static resource `Default_Cover`

- La imagen `default.jpeg` de la raíz del proyecto (fuera de `force-app`) se **mueve** (deja
  de estar en la raíz) al proyecto como static resource `Default_Cover`: fichero
  `Default_Cover.png` en la carpeta de static resources, content type `image/png`, control
  de caché `Public` (decisión del owner: imagen genérica sin datos sensibles; verla sigue
  exigiendo sesión en la org). El fichero se llama `.jpeg` pero su contenido es un PNG
  (firma `89 50 4E 47`): se declara como PNG — decisión del owner en la Fase 2. Será la portada por defecto de las ediciones sin URL de
  portada; en este trabajo solo se crea y se despliega.

### `Book_Edition__c` — «Libro-Edición» (plural «Libro-Ediciones»)

- **Edición** (`Edition__c`) — master-detail a `Edition__c`, sin reparenting (la edición de
  un vínculo no se cambia). Relación `Book_Editions`, lista relacionada «Libros» en la
  edición. Al borrar una edición se borran sus vínculos; los libros no cambian.
- **Libro** (`Book__c`) — lookup obligatorio a `Book__c`. Relación `Book_Editions`, lista
  relacionada «Ediciones» en el libro. No se puede borrar un libro que tenga vínculos de
  edición. El libro de un vínculo sí se puede cambiar.
- **Clave única** (`Unique_Key__c`) — igual que la de `Room__c`: etiqueta «Clave única»,
  Text(100), Unique, distingue mayúsculas. La rellena el sistema en cada guardado con
  Id de la edición, `|`, Id del libro; cualquier valor escrito a mano o por API se
  sobrescribe. Ver «Sin vínculos duplicados».
- **Número** (`Name`) — autonumérico, formato `LE-{0000}`, etiqueta «Número». El primer
  vínculo de la org es `LE-0001` (número inicial 1 fijado explícitamente: en
  `Book_Author__c` no se fijó y empezó en `LA-0000`). Lo pone el sistema; nunca se escribe.
  En contexto de test Salesforce numera distinto (en 003 salió `LA-100000`): los tests deben
  aceptar `LE-` seguido de 4 o más dígitos, no exactamente 4.

### Bloqueos de borrado (decisión del owner)

- Mismo patrón que `Author__c` y `Saga__c`: el lookup lleva la restricción `Restrict` de
  plataforma como red de seguridad, y un `before delete` en el trigger existente del padre
  llama a `LocationHandler.blockDeleteWithChildren` (sin modificarlo) con un mensaje propio,
  como error a nivel de registro. No se crean clases nuevas para los borrados.
- **Libro** (`Book__c`) con al menos un Libro-Edición: no se borra. `Book_Edition__c.Book__c`
  con `Restrict`; se añade `before delete` al `BookTrigger` existente. Mensaje exacto:
  «No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de
  borrarlo.»
- **Colección** (`Collection__c`) con al menos una edición: no se borra.
  `Edition__c.Collection__c` con `Restrict`; se añade `before delete` al `CollectionTrigger`
  existente. Mensaje exacto: «No se puede borrar esta colección porque tiene ediciones.
  Quítale las ediciones o asígnalas a otra colección antes de borrarla.»
- **Edición** (`Edition__c`): se borra siempre; sus Libro-Edición se borran en cascada
  (master-detail) y los libros no cambian.

### Sin vínculos duplicados

- En `Book_Edition__c`: el mismo libro no puede estar dos veces en la misma edición.
- En `Book_Author__c`: el mismo autor no puede estar dos veces en el mismo libro.
- Patrón impuesto por el owner (el de `Room__c`, `Bookcase__c`, `Shelf__c`): campo de texto
  `Unique_Key__c` marcado Unique, rellenado por un trigger before insert/update (un trigger
  por objeto + handler). Clave: Id del padre master-detail, `|`, Id del otro lado
  (`Book_Edition__c`: edición|libro; `Book_Author__c`: libro|autor). Se recalcula si cambia
  el libro (Libro-Edición) o el autor (Libro-Autor). Como en el handler de `Book__c`, antes de
  guardar se comprueba si otro registro (en la org o en el mismo lote) tiene la misma clave y
  se marca el error con `addError` y texto en castellano; la marca Unique queda como red de
  seguridad.
- `Book_Author__c` (decisión del owner): se **amplía** el `BookAuthorTrigger` /
  `BookAuthorHandler` existentes, no se crean otros. Se mantiene el mensaje actual
  «Este autor ya está en este libro.» en el campo Autor. Campo nuevo
  `Book_Author__c.Unique_Key__c`, igual que el de `Room__c`: etiqueta «Clave única»,
  Text(100), Unique, distingue mayúsculas. Cualquier valor escrito a mano o por API se
  sobrescribe con la clave calculada.
- Los Libro-Autor que ya existen en la org (sin clave) se rellenan con su clave con una
  actualización puntual, para que un duplicado de un vínculo antiguo también se detecte. El
  comando se anuncia y lo aprueba el owner. Si al rellenar aparece algún par libro–autor ya
  duplicado en la org (no debería: el handler actual lo impide), el ejecutor para y se lo dice
  al owner; no borra ni cambia nada por su cuenta.
- Libro-Edición: al crear un vínculo o al cambiarle el libro, si otro vínculo de la misma
  edición ya tiene ese libro (en la org o en el mismo lote), no se guarda y sale «Este libro
  ya está en esta edición.» en el campo Libro. El mismo libro en ediciones distintas sí se
  permite. Si una misma carga trae dos veces el mismo par edición–libro, se guarda el primero
  y se rechaza el siguiente.

## Constraints

- Global value sets existentes, sin cambios: `EditionType` (`Hardcover`, `Cartone`, `Pocket`,
  `DeluxeEdition`, `Ebook`; ninguno por defecto) y `Language` (`Spanish` por defecto,
  `English`, `French`, `Latin`, `Portuguese`).
- Mensajes al usuario propios, en castellano y no técnicos (regla del owner).
- Apex aprobado por el owner (no crear otras clases sin preguntar):
  - Nuevos: `EditionTrigger` + `EditionHandler` (tests en `EditionTriggerTest`);
    `BookEditionTrigger` + `BookEditionHandler` (tests en `BookEditionTriggerTest`).
  - Se amplían: `BookTrigger` (before delete; tests en `BookTriggerTest`),
    `CollectionTrigger` (before delete; tests en `CollectionTriggerTest`),
    `BookAuthorTrigger` / `BookAuthorHandler` (clave única; tests en `BookAuthorTriggerTest`).
  - Se reutiliza sin cambios: `LocationHandler.blockDeleteWithChildren`.
- Salesforce conserva un solo error por campo: no diseñar dos errores en el mismo campo.
- Pruebas a mano: el owner comprueba los criterios de aceptación en la org. Para cada
  criterio, el Gate B de la tarea que lo cubre (o su paso On review) le da un guion listo:
  registros a crear en orden (incluidos los de otros objetos), valor exacto de cada campo con
  datos de biblioteca reales y creíbles (libros, autores, editoriales, colecciones; ISBN con
  el formato que pida el caso) que cumplan las reglas ya existentes en la org, y qué tiene que
  pasar (se guarda, o qué error sale y en qué campo). El agente no crea esos datos en la org.

## Impact on existing behaviour

- `Book__c` — «Al borrar el libro se borran sus Libro-Autor» (cascada) → con la nueva
  restricción, un libro con vínculos de edición no se puede borrar en absoluto; uno sin
  ediciones se sigue borrando con sus Libro-Autor.
- `Book__c` — «Título obligatorio…» y reglas de saga (`BookTrigger`) → sin cambios.
- `Book_Author__c` — «Un autor solo una vez en cada libro» (`BookAuthorHandler`, sin campo de
  clave) → se amplía el mismo handler con `Unique_Key__c`; el comportamiento visible
  (mensaje, campo, primero del lote gana, cambiar solo el rol no recomprueba) no cambia.
- `Collection__c` — nombre obligatorio y único (`CollectionTrigger`) → sin cambios; gana el
  bloqueo de borrado con ediciones.

## Acceptance (feature-level)

- Una antología (una edición con dos libros) se registra y se consulta desde los dos lados:
  la edición muestra sus libros y cada libro sus ediciones. (owner-verified)
- Un ISBN mal formado da error; dos ediciones sin ISBN se permiten; dos con el mismo ISBN no.
  (owner-verified)
- Páginas 0 da error. Nº en la colección sin colección da error. (owner-verified)
- Un libro con ediciones no se puede borrar; una colección con ediciones no se puede borrar;
  borrar una edición borra sus vínculos y no los libros. (owner-verified)
- El mismo libro dos veces en una edición da error; el mismo autor dos veces en un libro da
  error. (owner-verified)
- `Default_Cover` desplegado en la org. (owner-verified)

## Open questions

- Ninguna.
