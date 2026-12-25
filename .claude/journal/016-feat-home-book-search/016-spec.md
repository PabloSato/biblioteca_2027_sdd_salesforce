# Spec — 016 feat/home-book-search

Status: In progress

## Goal (the destination)

Encontrar un libro desde la página de inicio de la app Biblioteca, en escritorio y en
móvil: una página nueva, creada desde cero y que pasa a ser la primera pestaña de la app,
con un buscador de libros en la cabecera que muestra los resultados como galería de
portadas.

## In scope

- Una FlexiPage de tipo App Page (no Home: las Home son solo de escritorio), con cabecera,
  sección ancha a la izquierda y sección estrecha a la derecha. Solo la cabecera lleva
  contenido (el buscador). Vale para escritorio y teléfono; en el teléfono las regiones
  salen en una sola columna.
- Un CustomTab que apunta a esa FlexiPage, como primera pestaña de la app Biblioteca, en
  lugar de la de inicio estándar (`standard-home`).
- La app Biblioteca visible en escritorio y en móvil (form factors Large y Small).
- La app deja de recordar la última pestaña (`isNavTabPersistenceDisabled` = true): al
  abrirla se abre siempre en la primera pestaña, la del buscador.
- Visibilidad de la pestaña nueva en los permission sets `LibraryManager` y `LibraryReader`.
- Un CspTrustedSite para las portadas de Google Books.
- Un LWC buscador con caja de texto, desplegables Etiqueta e Idioma y resultados, para App
  Page en escritorio y teléfono, que se ve bien en el ancho de un teléfono.
- Un controlador Apex de solo lectura que respeta los permisos del usuario.
- Acceso a la clase nueva en los permission sets `LibraryManager` y `LibraryReader`.
- Tests de Apex del controlador.

## Out of scope

- Contenido de la sección ancha y de la estrecha (quedan vacías).
- Una página de tipo Home y cualquier `actionOverrides` de `standard-home` en la app.
- Tests de Jest del componente.
- Cualquier cambio en los objetos, campos o en cómo se calculan los normalizados.
- Convertir `http://` en `https://` en las URLs de portada: ni el buscador las transforma ni
  se modifica lo guardado. Ese paso irá en la futura integración con Google Books, al guardar.

## Requirements — observable behaviour

### Controles

- El componente tiene el título «Buscar libros», encima de los controles.
- Caja de texto con la etiqueta «Título, autor, saga, universo o colección».
- Desplegable «Etiqueta»: selección única; primera opción «Todas» y después los valores
  activos del picklist `Book__c.Tags__c`, con su etiqueta, en el orden definido en la org.
- Desplegable «Idioma»: selección única; primera opción «Todos» y después los valores
  activos del picklist `Edition__c.Languages__c`, con su etiqueta, en el orden definido en
  la org.
- Cada vez que se abre la página (también al volver desde la ficha de un libro, con
  «atrás» o con la pestaña «Inicio»): caja vacía, Etiqueta en «Todas», Idioma en «Todos» y
  sin resultados. No se guarda la última búsqueda.
- Escritorio: una fila con la caja (la mitad del ancho) y, a su lado, Etiqueta e Idioma
  (un cuarto del ancho cada uno).
- Teléfono: uno debajo de otro, cada uno a todo lo ancho, en el orden caja, Etiqueta,
  Idioma.

### Texto buscado

- El texto de la caja se normaliza igual que los campos normalizados (minúsculas, sin
  tildes ni diéresis, la `ñ` se conserva), pero el artículo inicial se quita en vez de
  moverse al final.
- El texto normalizado se separa en palabras por los espacios.
- A cada palabra se le quitan los signos del principio y del final («tolkien,» → «tolkien»,
  «¿quien» → «quien», «j.r.r.» → «j.r.r»); los del interior se conservan. Esto se hace
  antes de descartar las palabras cortas. Signos: exactamente la lista que ya usa
  `TextNormalizer` para el formato título: `"` `'` `(` `)` `[` `]` `«` `»` `¿` `¡` `,` `.`
  `:` `;` `!` `?` `…`. `%`, `_`, `\`, `-` y `/` no son signos: se buscan como letras.
- Cada palabra de menos de 2 caracteres se descarta. Las que quedan son las palabras de
  búsqueda («verne y» busca solo «verne»).
- Si no queda ninguna palabra de búsqueda, el texto se ignora: cuenta como caja vacía.
- Se usan como mucho las 10 primeras palabras de búsqueda; de la undécima en adelante se
  ignoran sin aviso.

### Qué libros cumplen la búsqueda

- Un libro cumple una palabra de búsqueda si la palabra aparece, en cualquier posición
  (contiene, no solo empieza por), en al menos uno de estos valores normalizados:
  - el título del libro (`Book__c.Normalized_Name__c`);
  - el nombre o el alias de cualquiera de sus autores (`Author__c.Normalized_Name__c`,
    `Author__c.Normalized_Alias__c`, a través de `Book_Author__c`);
  - el nombre de su saga (`Saga__c.Normalized_Name__c`);
  - el nombre de su universo, por los dos caminos: el universo propio del libro
    (`Book__c.Universe__c`) o el universo de su saga (`Saga__c.Universe__c`);
  - el nombre de la colección de cualquiera de sus ediciones (`Collection__c.Normalized_Name__c`,
    a través de `Book_Edition__c` y `Edition__c.Collection__c`).
- Con varias palabras, el libro tiene que cumplirlas todas, aunque cada una esté en un
  campo distinto: «verne isla» encuentra «La Isla Misteriosa», de Julio Verne.
- `%`, `_` y `\` escritos por el usuario se buscan como caracteres normales, nunca como
  comodines.
- Etiqueta: si no está en «Todas», el libro tiene que tener ese valor entre sus etiquetas
  (`Book__c.Tags__c`).
- Idioma: si no está en «Todos», al menos una de las ediciones del libro tiene que tener ese
  valor entre sus idiomas (`Edition__c.Languages__c`). Un libro sin ediciones no lo cumple.
- Texto, Etiqueta e Idioma se combinan: el libro tiene que cumplir todo lo que esté puesto.
  Se puede buscar solo con los desplegables, sin texto.

### Zona de resultados

- Hay un criterio activo cuando hay al menos una palabra de búsqueda, o cuando Etiqueta no
  está en «Todas», o cuando Idioma no está en «Todos».
- Sin ningún criterio activo, debajo de los controles no se ve nada: ni contador, ni botón,
  ni galería (también si la caja solo tiene texto que no deja palabras de búsqueda, como
  «a»).
- Con algún criterio activo aparece la zona de resultados, debajo de los controles y dentro
  del mismo componente, que crece y empuja el resto de la página. En este orden:
  - Contador: «1 libro» con un resultado, «N libros» con más de uno; con ninguno, en su
    lugar, «Ningún libro coincide».
  - Botón «Borrar búsqueda», también cuando ningún libro coincide.
  - El aviso de más de 50 resultados, cuando toca.
  - La galería.
- «Borrar búsqueda» vacía la caja, pone Etiqueta en «Todas» e Idioma en «Todos», y la zona
  de resultados desaparece.
- Si el usuario quita a mano el último criterio activo (borra el texto o vuelve a «Todas» /
  «Todos»), la zona de resultados desaparece igual.

### Cuándo se busca y carga

- Sin botón de buscar. Al escribir, la búsqueda se lanza 300 ms después de la última
  pulsación; cada pulsación dentro de ese plazo reinicia la espera.
- Al cambiar Etiqueta o Idioma, la búsqueda se lanza en el momento, sin espera.
- Mientras una búsqueda carga, se ve un spinner estándar de Lightning sobre la zona de
  resultados; los resultados anteriores siguen visibles debajo hasta que llegan los nuevos.
- Solo cuenta la última búsqueda lanzada: la respuesta de una anterior que llegue después
  se descarta y no cambia lo que se ve.
- Si se quita el último criterio activo mientras algo carga, la zona de resultados
  desaparece y la respuesta que llegue se descarta.

### Errores

- Si una búsqueda falla, en la zona de resultados, en lugar del contador, el aviso de más
  de 50 y la galería, se ve un aviso con el estilo de error estándar de SLDS y el texto
  «No se ha podido hacer la búsqueda. Inténtalo de nuevo.». El botón «Borrar búsqueda»
  sigue visible. El aviso desaparece cuando otra búsqueda responde bien o cuando se quita
  el último criterio activo.
- Si no se pueden cargar los valores de los desplegables, Etiqueta e Idioma quedan solo con
  «Todas» / «Todos», y debajo de los controles se ve un aviso con el estilo de error
  estándar de SLDS y el texto «No se han podido cargar las etiquetas y los idiomas.». La
  caja de texto sigue buscando.
- El detalle técnico del error nunca se muestra en pantalla.

### Permisos

- La búsqueda solo ve los registros (libros, autores, sagas, universos, ediciones,
  colecciones y sus uniones) que el usuario puede ver; un libro que no puede ver nunca sale.
- Si al usuario le falta lectura sobre algún objeto o campo que interviene, la búsqueda no
  da resultados parciales: falla entera y se ve el aviso de error de búsqueda.
- Sin acceso a la clase `BookSearchController`, se ve el mismo aviso de error.
- `LibraryManager` ya da lectura a todos los objetos y campos que intervienen (comprobado en
  el repo; los campos de unión son master-detail o lookup obligatorio, que no llevan
  permiso de campo), y `LibraryReader` da lectura a todos los campos de esos objetos
  (`viewAllFields`), así que con cualquiera de los dos no ocurre ninguno de los dos casos.

### Portada en la galería

- La portada de un libro es `Edition__c.Cover_URL__c` de su edición por defecto
  (`Book_Edition__c.Is_Default__c` = true), tal cual, sin transformar.
- Si esa URL está vacía, o el libro no tiene ediciones, la portada es el static resource
  `Default_Cover`.
- Es la misma regla que la fórmula `Edition__c.Cover__c`; el código lo dice en un
  comentario, para que un cambio en la fórmula se lleve también al buscador.
- Se muestra con proporción 2:3 (ancho:alto), adaptada al ancho de su hueco en la galería,
  con el título del libro (`Name`) como texto alternativo.

### Galería

- Cada libro ocupa un hueco del mismo ancho: 2 por fila en teléfono, 4 en tablet o ventana
  estrecha, 6 en escritorio.
- Cada hueco muestra solo la portada y, debajo, el título visible (`Book__c.Name`) completo,
  tal como está guardado; si es largo ocupa varias líneas, sin cortarse ni puntos
  suspensivos. Ningún dato más.
- Todo el hueco (portada y título) se puede pulsar y abre la página de registro estándar
  del libro en la misma pestaña de la app.
- Cada hueco se alcanza con el tabulador y se abre con Intro.

### Más de 50 resultados

- La galería muestra como mucho 50 libros.
- El contador muestra siempre el total real de libros que cumplen la búsqueda, aunque pase
  de 50 («137 libros»).
- Si el total pasa de 50, debajo del contador aparece el aviso «Se muestran los 50
  primeros. Escribe algo más concreto o usa los filtros para acotar.»
- Orden: `Book__c.Normalized_Name__c` ascendente; a igualdad, `Name` ascendente; a igualdad,
  fecha de creación ascendente. Los 50 mostrados son los 50 primeros de ese orden.

## Constraints

- Se busca en los campos normalizados existentes: `Book__c.Normalized_Name__c`,
  `Author__c.Normalized_Name__c`, `Author__c.Normalized_Alias__c`,
  `Saga__c.Normalized_Name__c`, `Universe__c.Normalized_Name__c`,
  `Collection__c.Normalized_Name__c`.
- El texto buscado se normaliza con el código existente (`TextNormalizer.normalizeSearch`:
  mismo normalizado, pero quitando el artículo inicial en vez de moverlo al final).
- Valores de Etiqueta e Idioma: los de los picklists `Book__c.Tags__c` (global value set
  `Tag`) y `Edition__c.Languages__c` (global value set `Language`), leídos de la org, nunca
  escritos en el código.
- Portada: `Edition__c.Cover_URL__c` de la edición por defecto (`Book_Edition__c.Is_Default__c`)
  o, si no hay, el static resource `Default_Cover`.
- Componentes `lightning-*` antes que HTML propio; estilos SLDS sin colores a mano.
- Nombres (decididos por el dueño):
  - FlexiPage (App Page): `Library_Home`, etiqueta «Inicio».
  - CustomTab de esa FlexiPage: `Library_Home`, etiqueta «Inicio», icono `Custom55: Books`;
    primera pestaña de la app `Library`.
  - LWC: `bookSearch`.
  - Clase Apex: `BookSearchController`.
  - CspTrustedSite: `Google_Books`, `endpointUrl` `https://books.google.com`, descripción
    «Portadas de los libros, desde la API de Google Books».
  - `LibraryManager` y `LibraryReader`: acceso a la clase `BookSearchController` y pestaña
    `Library_Home` con visibilidad `Visible`.
- SOQL (documentación oficial, aportada por el dueño): máximo dos semi-joins por consulta
  y no se pueden combinar con OR, así que una sola consulta no resuelve palabras
  repartidas entre objetos.
- Imágenes externas (documentación oficial, aportada por el dueño): la org tiene activo
  «Adopt updated CSP directives» (org posterior a Summer '24), así que la CSP de Lightning
  puede bloquear portadas externas. Cada dominio se permite con metadata `CspTrustedSite`
  (`endpointUrl`, `isActive` = true, `context` = LEX, `isApplicableToImgSrc` = true;
  `endpointUrl` admite comodín de subdominio). Los dominios los decide el dueño: un único
  `CspTrustedSite` para `https://books.google.com` (todas las portadas salen de la API de
  Google Books) y ninguno más.
- Página (documentación oficial, aportada por el dueño): las páginas de tipo Home son solo
  de escritorio, ni por metadata ni a clics; por eso se usa una App Page. Las plantillas
  estándar de App Page admiten escritorio y teléfono; en el teléfono las regiones salen en
  una sola columna.
- Plantilla: la de App Page con cabecera y dos columnas con la estrecha a la DERECHA. Su
  nombre NO está confirmado. Conocidas en repos reales:
  `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` y
  `flexipage:appHomeTemplateHeaderTwoColumnsEqualWidth`, con regiones `region1`, `region2`
  y `region3`. El nombre se comprueba en un viaje a la org que ya esté previsto, sin añadir
  otro; si no existe, se pregunta al dueño antes de elegir otra.
- El LWC declara target `lightning__AppPage` y `supportedFormFactors` Large y Small.
- La app `Library` ya tiene hoy `formFactors` Large y Small, no tiene `actionOverrides` ni
  `profileActionOverrides`, y no incluye `standard-home` entre sus pestañas.

- Comodines en LIKE (documentación oficial, aportada por el dueño: «Quoted String Escape
  Sequences» y artículo de ayuda 000382866): dentro de un LIKE, `\%` es un `%` literal,
  `\_` es un `_` literal y `\\` es una barra invertida; una `\` en otro contexto da error.
  Funciona con variable bind (escrito directamente en la consulta falla), así que cada
  palabra va siempre como bind. Orden de escape de cada palabra: primero se duplica la `\`
  que escribió el usuario, después se escapan `%` y `_`, y al final se añaden los `%` de
  «contiene». Con bind no hace falta escapar comillas. Que el escape de la `\` funcione en
  un bind es deducción, no está documentado: lo confirma su test.
- Diseño de la búsqueda (impuesto por el dueño, aprobado):
  - Por cada palabra de búsqueda, tres consultas que devuelven Ids de libro: en `Book__c`
    (título, nombre de la saga, nombre del universo propio y nombre del universo de la saga,
    unidos con OR y con notación de punto), en `Book_Author__c` (nombre o alias del autor) y
    en `Book_Edition__c` (nombre de la colección de la edición). Su unión son los libros que
    cumplen esa palabra.
  - Los libros resultantes son la intersección de todas las palabras. Desde la segunda
    palabra, sus consultas se restringen a los libros que siguen siendo candidatos.
  - Después, una consulta con los filtros de etiqueta e idioma que trae los 50 primeros
    ordenados con la portada de su edición por defecto, y otra que cuenta el total.
  - Los valores de los desplegables salen de la descripción de los picklists, sin SOQL.
  - Límites (Apex síncrono: 100 consultas, 50.000 filas): 3·N + 2 consultas, máximo 32 con
    el tope de 10 palabras. Riesgo de filas solo con palabras muy comunes en una biblioteca
    de varios miles de libros, acotado por la restricción a candidatos. Análisis parcial.

## Impact on existing behaviour

- Todo el acceso es de solo lectura: no dispara ningún trigger ni regla de guardado
  documentados en `docs/behaviour/`.
- Book__c — «Título normalizado» se recalcula en cada guardado → el buscador depende de él;
  tras restaurar un libro de la papelera el normalizado no se recalcula hasta volver a
  guardarlo (limitación ya documentada), y el buscador lo vería con su valor anterior.
- Book_Edition__c — «Edición por defecto de su libro»: todo libro con ediciones tiene
  exactamente una marcada → el buscador toma la portada de esa.
- Book__c — «Universo efectivo» (universo de la saga si hay saga; si no, el propio) → es el
  mismo criterio que pide el buscador.

## Acceptance (feature-level)

- `%` literal: con un libro cuyo título lleva `%` y otro que no, buscar una palabra con
  `%` encuentra el primero y no el segundo. Lo cubre un test de Apex.
- `_` literal: igual, con `_`. Lo cubre un test de Apex.
- `\` literal: igual, con `\`. Lo cubre un test de Apex. Si este test falla, se para y se
  avisa al dueño antes de buscar otra solución.
- Tests de Apex del controlador, uno por caso:
  - Cada campo de búsqueda por separado encuentra el libro: título, nombre de autor, alias
    de autor, saga, universo propio, universo de la saga y colección de una edición.
  - La palabra se encuentra en medio del valor, no solo al principio.
  - Palabras repartidas en campos distintos: «verne isla» encuentra «La Isla Misteriosa» de
    Julio Verne y no un libro que solo cumple una de las dos.
  - El texto se normaliza: mayúsculas, tildes y artículo inicial del texto buscado no
    impiden encontrar el libro («La ISLA» encuentra «La Isla Misteriosa»).
  - Signos del principio y del final de cada palabra se quitan («verne,» encuentra a Verne).
  - Palabras de menos de 2 caracteres se descartan; si no queda ninguna y no hay filtros,
    no hay resultados.
  - Solo cuentan las 10 primeras palabras: una undécima que no cumple ningún libro no
    impide encontrarlo.
  - Filtro Etiqueta solo, sin texto.
  - Filtro Idioma solo, sin texto: basta con que una edición tenga el idioma; un libro sin
    ediciones no sale.
  - Texto, etiqueta e idioma combinados: sale solo el libro que cumple los tres.
  - Portada: la `Cover_URL__c` de la edición por defecto; `Default_Cover` si esa URL está
    vacía o si el libro no tiene ediciones.
  - Orden por título normalizado, con los desempates de `Name` y fecha de creación.
  - Más de 50: se devuelven 50 y el total real.
  - Valores de los desplegables: los activos de `Tag` y `Language`, en el orden de la org.
- Deploy correcto de la FlexiPage, la pestaña, la app, el `CspTrustedSite`, el LWC y los
  permission sets: lo visual se da por bueno si el deploy pasa. El dueño revisa la interfaz
  una vez, al final, con la app completa.

## Open questions
