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
