# Journal 021 — feat/new-book-screen — Decisions

Branch: feat/new-book-screen

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-26 — Nombres del LWC y del controlador

Decision: LWC `newBook` (etiqueta «Nuevo libro»); controlador Apex `NewBookController`, con
su test `NewBookControllerTest`.
Why: los nombres son decisión del propietario; elegidos en la fase 2.
Alternatives rejected: `newBookScreen` / `NewBookScreenController`.
Files touched: ninguno (fase 2).

### 2026-12-26 — Orden alfabético por nombre normalizado

Decision: autores (tras VV.AA.), sagas, universos, colecciones, casas, habitaciones,
estanterías y baldas se ordenan por `Normalized_Name__c` (sin tildes, artículo inicial al
final), como el buscador de la home.
Why: decisión del propietario; la spec decía «orden alfabético de nombre» sin precisar.
Alternatives rejected: ordenar por `Name` tal cual.
Files touched: ninguno (fase 2).

### 2026-12-26 — Fallos inesperados de las llamadas a la org

Decision: si falla la carga inicial, en vez del formulario sale un aviso rojo «No se ha
podido cargar la pantalla. Inténtalo de nuevo.» con el botón «Cancelar», que lleva a la
home. Si «Guardar» falla sin respuesta de la org: en la barra, en rojo, «No se ha podido
guardar. Inténtalo de nuevo.», sin perder lo escrito. Si falla «Crear» del diálogo: en el
campo Nombre, «No se ha podido crear. Inténtalo de nuevo.». Si falla «Buscar»: el mensaje
«Google Books no responde…» de la spec. El detalle del error no se enseña ni se registra.
Why: la spec no lo cubría; decisión del propietario en la fase 2.
Alternatives rejected: ninguna.
Files touched: ninguno (fase 2).

### 2026-12-26 — «Crear» deshabilitado mientras crea

Decision: mientras el diálogo «Nuevo»/«Nueva» está creando, sus botones «Crear» y
«Cancelar» están deshabilitados y Escape no lo cierra.
Why: decisión del propietario, para que un doble clic no intente crear dos veces.
Alternatives rejected: no cambiar el diálogo mientras crea.
Files touched: ninguno (fase 2).

### 2026-12-26 — Colores nuevos en libraryTheme

Decision: se añaden a `libraryTheme` `--library-color-error` (#a3211b),
`--library-color-warning-text` (#8a3b00), `--library-color-info-background` (#e3eefa),
`--library-color-warning-background` (#fdebd8), `--library-color-selected-background`
(#cfe2f6), `--library-color-overlay` (rgba(22, 35, 58, 0.55)),
`--library-color-placeholder-background` (#d5dbe6) y `--library-color-placeholder-text`
(#3b475e). Los controles deshabilitados usan las variables `disabled` que ya existen, no
los valores de la maqueta.
Why: los colores solo viven en `libraryTheme` (lección de la rama 019); nombres aprobados
por el propietario. Mismo aspecto deshabilitado que la home.
Alternatives rejected: cambiar las variables `disabled` a los valores de la maqueta.
Files touched: ninguno (fase 2).

### 2026-12-26 — Decisiones del plan (aprobadas con el plan)

Decision:

- La pantalla es un LWC con target `lightning__UrlAddressable`. La home navega a
  `standard__component` `c__newBook`. Así no hace falta pestaña ni FlexiPage, y la pantalla
  no sale en la barra de navegación.
- Una sola carga inicial (`getFormData`) trae todas las listas, también el árbol completo
  de ubicaciones. La cascada se filtra en la pantalla, sin más viajes a la org.
- Cada consulta de lista lleva `LIMIT 5000`, por la regla de que toda consulta tenga
  `WHERE` o `LIMIT`. Es una biblioteca doméstica: no se espera llegar a ese número.
- La búsqueda de autores de Google (nombre o alias) se hace en Apex con
  `TextNormalizer.normalize`, la misma regla que el nombre único. Toda la lectura de la
  respuesta de Google se hace en Apex (`searchIsbn`).
- La portada de Google sale de `imageLinks.thumbnail` o, si no hay, de
  `imageLinks.smallThumbnail`.
- «Nº en la saga», «Páginas» y «Nº en la colección» son `input type="number"`. Lo que el
  navegador no puede leer como número cuenta como vacío.
- `createOption` devuelve, con el registro creado, la lista entera de ese nivel ya
  ordenada por la org. Así el valor nuevo queda en su sitio alfabético sin repetir la
  regla de orden en JS.
  Why: propuestas del plan, aprobadas por el propietario al aprobarlo.
  Alternatives rejected: una App Page con pestaña oculta (con `isNavAutoTempTabsDisabled`
  en false, una pestaña que no está en la app aparece como pestaña temporal);
  `createRecord` de `lightning/uiRecordApi` para crear al vuelo (el orden y el nombre
  guardado tendrían que rehacerse en JS).
  Files touched: ninguno (fase 2).
