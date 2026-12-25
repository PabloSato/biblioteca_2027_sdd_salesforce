# Permisos de Claude Code en el proyecto biblioteca

Fichero: `.claude/settings.json` en la raíz del repo (punto 0.5 del roadmap).

## Cómo funciona

- **allow**: se ejecuta sin preguntar.
- **ask**: pregunta siempre, también en modo `auto` y aunque un allow encaje.
- **deny**: bloqueado. Ningún allow ni ningún otro fichero de settings puede abrirlo.
- Orden de evaluación: **deny → ask → allow**. Gana la primera que encaja, sea o no la más concreta.
- Lo que no está en ninguna lista pregunta en modo `default` (Manual).
- Las listas de todos los ficheros se **suman** (usuario, proyecto, local, CLI). Por eso este fichero sigue valiendo aunque `make statusline` sobrescriba `~/.claude/settings.json`.
- Los allow del proyecto solo se aplican después de aceptar el diálogo de confianza del workspace. Los ask y deny, siempre.
- Las reglas las aplica Claude Code, no el modelo. El `CLAUDE.md` orienta; esto obliga.
- `/permissions`, dentro de `claude`, muestra cada regla y de qué fichero sale.
- **`claude` se lanza desde `/app/workspace`.** Claude Code lee `.claude/settings.json` de la carpeta donde arranca: desde otra carpeta no carga ninguna regla.
- Todo va en este fichero. Nada en `~/.claude/settings.json` ni en `.claude/settings.local.json`.

### Límites

- Una regla `Bash(...)` compara el **texto** del comando, no el programa. `Bash(sf org delete *)` no bloquea `bash -c 'sf org delete …'` ni `/usr/local/bin/sf org delete …`. Es una barrera para lo que el agente escribe normalmente, no un muro. Las capas duras son el contenedor y los hooks (punto 0.6).
- El `*` va **después del subcomando**: `Bash(git log *)` solo permite `git log`; `Bash(git *)` permite todo git.
- Un espacio antes del `*` final hace que la regla encaje con el comando solo y con argumentos, pero no con otro nombre: `Bash(npm run lint *)` encaja con `npm run lint` y `npm run lint -- --fix`, no con `npm run lint:hack`.
- Los comandos compuestos (`&&`, `;`, `|`) se trocean: cada parte tiene que estar permitida. Basta con que una parte encaje en deny o ask para que se aplique.
- Un programa que abre ficheros por su cuenta (un script de Node o Python) no pasa por las reglas `Read`/`Edit`. Fuera de allow, pregunta: la última barrera es leer el prompt antes de aprobar.
- Sin `$schema`: VS Code intentaría descargar el esquema de `json.schemastore.org`, que no está en la whitelist de Squid.

## Ajustes generales

| Clave                                                 | Por qué                                                                                                                                                                                   |
| ----------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `disableClaudeAiConnectors: true`                     | Apaga los conectores de la cuenta de claude.ai (Gmail, Calendar, Drive, Claude Docs). Aquí no se usan y ocupaban contexto en cada sesión. Va al mismo nivel que `permissions`, no dentro. |
| `permissions.disableBypassPermissionsMode: "disable"` | Impide el modo `bypassPermissions`, que no pregunta nada. El contenedor protege el Mac, pero la org no está aislada: un deploy destructivo pasaría sin preguntar.                         |

## allow: sin preguntar

Solo lectura o consulta: no cambian nada en la org ni en el repo.

| Regla                                | Para qué                                                  | Por qué en allow                                                                               |
| ------------------------------------ | --------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `Bash(sf project deploy report *)`   | Ver el estado de un deploy ya lanzado                     | Solo consulta.                                                                                 |
| `Bash(sf project retrieve start *)`  | Traer metadata de la org al proyecto                      | Cambia ficheros locales, no la org. Se revisa en Source Control y se deshace con git.          |
| `Bash(sf apex run test *)`           | Ejecutar los tests de Apex en la org                      | Los tests corren en una transacción que se deshace; no dejan datos. Hacen falta en cada tarea. |
| `Bash(sf apex get test *)`           | Ver el resultado y la cobertura de una ejecución de tests | Solo consulta.                                                                                 |
| `Bash(sf data query *)`              | Consultas SOQL                                            | Solo lectura.                                                                                  |
| `Bash(sf org list *)`                | Ver las orgs y si están `Connected`                       | No muestra tokens (a diferencia de `sf org display`).                                          |
| `Bash(npm run lint *)`               | ESLint sobre Aura y LWC                                   | Solo comprueba.                                                                                |
| `Bash(npm run test *)`               | Jest (alias de `test:unit`)                               | Solo ejecuta tests locales.                                                                    |
| `Bash(npm run test:unit *)`          | Jest                                                      | Solo ejecuta tests locales.                                                                    |
| `Bash(npm run test:unit:coverage *)` | Jest con cobertura                                        | Solo ejecuta tests locales.                                                                    |
| `Bash(npm run prettier:verify *)`    | Comprobar el formato                                      | Solo comprueba, no escribe.                                                                    |

Scripts de `package.json` que **no** están en allow, y preguntan:

- `prettier`: reescribe el formato de todo el repo, incluido `.claude/settings.json`. Sería una forma de tocar ese fichero sin pasar por `Edit`.
- `test:unit:watch` y `test:unit:debug`: no terminan nunca y dejarían al agente colgado.
- `prepare` y `precommit`: son de husky; no los lanza el agente.
- Cualquier script nuevo. Antes estaba `Bash(npm run *)`, que permitía un ataque en dos pasos: añadir un script a `package.json` y ejecutarlo sin preguntar.

## ask: pregunta siempre

Cambian la org, sus datos, la historia de git o lo que hace un script permitido. Que estén en ask y no solo fuera de allow hace que pregunten también en modo `auto` o `acceptEdits`.

| Regla                             | Para qué                                      | Por qué en ask                                                                                                                                                                               |
| --------------------------------- | --------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Bash(sf project deploy start *)` | Desplegar metadata a la org                   | Cambia la org. Decisión del usuario: cada deploy se aprueba a mano. Desde el 23 de diciembre de 2026, el deploy de cada tarea va por `run-deploy.sh`, también en ask (ver Gates de calidad). |
| `Bash(git add *)`                 | Preparar ficheros para el commit              | Decisión del usuario: git lo controla él.                                                                                                                                                    |
| `Bash(git commit *)`              | Commit                                        | En el flujo de 0.8 el commit va tras el Gate B, con la aprobación del usuario.                                                                                                               |
| `Bash(sf apex run --file *)`      | Apex anónimo desde un fichero                 | Ejecuta código arbitrario en la org: puede crear, cambiar o borrar cualquier cosa. (`sf apex run test` no encaja aquí.)                                                                      |
| `Bash(sf data create *)`          | Crear un registro                             | Escribe datos en la org.                                                                                                                                                                     |
| `Bash(sf data update *)`          | Cambiar un registro                           | Escribe datos en la org.                                                                                                                                                                     |
| `Bash(sf data upsert *)`          | Crear o cambiar registros en bloque           | Escribe datos en la org.                                                                                                                                                                     |
| `Bash(sf data delete *)`          | Borrar registros                              | Borra datos en la org.                                                                                                                                                                       |
| `Bash(sf data import *)`          | Importar datos (p. ej. `import tree` en 1.13) | Escribe datos en la org, y cuenta contra los 5 MB.                                                                                                                                           |
| `Edit(/package.json)`             | Editar `package.json`                         | Cambiar un script permitido (p. ej. el contenido de `lint`) sería ejecutar cualquier cosa con `npm run lint`. La `/` inicial es la raíz del proyecto.                                        |

## deny: bloqueado

Destructivo, irreversible, que expone credenciales o que desmontaría estas reglas.

| Regla                                                 | Qué bloquea                                                           | Por qué en deny                                                                                                                                                                                                                           |
| ----------------------------------------------------- | --------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Bash(sf org delete *)`                               | Borrar una org                                                        | Irreversible.                                                                                                                                                                                                                             |
| `Bash(sf org logout *)`                               | Cerrar la sesión de la org                                            | Rompe el login; rehacerlo pide el navegador del Mac.                                                                                                                                                                                      |
| `Bash(sf org display *)`                              | Mostrar los datos de la org                                           | Imprime el Access Token en pantalla. Para ver la conexión, `sf org list`.                                                                                                                                                                 |
| `Bash(sf org open *)`                                 | Abrir la org en el navegador                                          | No hay navegador en el contenedor, y con `--url-only` devuelve una URL con sesión.                                                                                                                                                        |
| `Bash(sf project delete *)`                           | Borrar metadata en la org y en local                                  | Borrado de metadata en la org.                                                                                                                                                                                                            |
| `Bash(sf project deploy start *--purge-on-delete*)`   | Deploy que borra componentes sin pasar por la papelera                | Borrado de metadata en la org. Gana a la regla ask del deploy porque deny va antes.                                                                                                                                                       |
| `Bash(sf project deploy start *destructive-changes*)` | Deploy con `--pre-destructive-changes` o `--post-destructive-changes` | Borrado de metadata en la org.                                                                                                                                                                                                            |
| `Read(~/.sfdx/**)`                                    | Leer, editar o escribir `key.json` y el fichero del usuario de la org | Ahí está el token de la org cifrado y la clave que lo descifra. Bloquea `Read`, `Edit` y `Write`, y también `cat`, `head` o `tail` sobre esos ficheros. A `sf` no le afecta.                                                              |
| `Read(~/.claude/.credentials.json)`                   | Leer el login de Claude                                               | Es el token de la cuenta de Anthropic.                                                                                                                                                                                                    |
| `Bash(rm -rf *)`                                      | Borrado recursivo                                                     | Destructivo. (`rm` normal sigue preguntando, porque no está en allow.)                                                                                                                                                                    |
| `Bash(git reset --hard *)`                            | Descartar cambios sin commitear                                       | Pierde trabajo sin vuelta atrás.                                                                                                                                                                                                          |
| `Bash(git clean *)`                                   | Borrar ficheros no versionados                                        | Pierde trabajo sin vuelta atrás.                                                                                                                                                                                                          |
| `Bash(git push *)`                                    | Subir commits al remoto                                               | El push y la PR los hace el propietario. Sale del remoto y no se deshace desde aquí.                                                                                                                                                      |
| `Bash(git checkout -- *)`                             | Descartar cambios de ficheros concretos                               | Pierde trabajo sin vuelta atrás. (Desde el 19 de diciembre de 2026.)                                                                                                                                                                      |
| `Bash(git stash drop *)`                              | Borrar un stash                                                       | Pierde trabajo sin vuelta atrás. (Desde el 19 de diciembre de 2026.)                                                                                                                                                                      |
| `Bash(sfdx *)`                                        | El CLI antiguo                                                        | Está obsoleto; se usa `sf`. (Desde el 19 de diciembre de 2026.)                                                                                                                                                                           |
| `Edit(/.claude/settings*.json)`                       | Que el agente edite este fichero o `settings.local.json`              | Sin esta regla, el agente podría quitarse sus propios deny. Desde el 19 de diciembre de 2026 cubre también `settings.local.json`. Probado: `Update(.claude/settings.json) → Couldn't edit file`. El usuario lo sigue editando en VS Code. |

## Probado el 8 de diciembre de 2026

- `sf org display` → `Not run · permission denied · rule from shared project settings`.
- Editar `.claude/settings.json` → `Couldn't edit file`.
- `claude --debug`: el log muestra las 11 allow, 13 deny y 10 ask cargadas desde `projectSettings`, `sf org list` aprobado sin preguntar y `Bash tool permission denied` para `sf org display`.

## Lo que no se ha puesto

- `~/.sf`: solo tiene caché y logs, sin secretos.
- Atar los deploys a `biblioteca`: solo existe esa org.
- Skills y plugins sincronizados de claude.ai (docx, pptx, xlsx…, ~3,4k tokens): solo se pueden apagar con `syncClaudeAiSkills`/`syncClaudeAiPlugins`, que no se admiten en el settings del proyecto. Se dejan.
- Deny de los MCP de Claude Code (`mcp__claude-artifacts__*`, `mcp__easel__*`): los quita del contexto, pero el total sube (las herramientas del sistema dejan de cargarse bajo demanda: de 10k a 22k tokens). Probado y revertido.
- Los MCP futuros (Salesforce en 4.1, GitHub en 4.2) necesitarán sus propias reglas `mcp__<servidor>__…`.

## Gates de calidad (punto 0.6)

Detalle completo en `docs/quality-gates.md`.

### Allow

- `Bash(scripts/gates/run-lint.sh)`, `Bash(scripts/gates/run-red.sh)`: el agente puede comprobar su trabajo en cualquier modo sin preguntar. `run-lint` solo lee; `run-red` hace un despliegue en seco que no guarda nada en la org.

### Ask

- `Bash(scripts/gates/run-deploy.sh)`, `Bash(./scripts/gates/run-deploy.sh)`: despliega de verdad con los tests de la tarea, así que cambia la org y se aprueba cada vez (desde el 23 de diciembre de 2026). Necesita regla propia porque la de `sf project deploy start` compara el texto del comando y no ve lo que hay dentro del script.

### Deny

- `Bash(scripts/gates/run-tests.sh)`, `Bash(./scripts/gates/run-tests.sh)`: la suite completa solo la ejecuta el pre-push (desde el 23 de diciembre de 2026; antes, el pre-commit). Está en deny desde el 19 de diciembre de 2026; antes estaba en allow.
- `Edit(/code-analyzer.yml)`, `Edit(/eslint.config.js)`, `Edit(/.husky/**)`, `Edit(/scripts/gates/**)`, `Edit(/.claude/hooks/**)`: un gate que el agente puede editar no protege nada. Además, `eslint.config.js` es JavaScript que se ejecuta en cada análisis.

### Hook: `.claude/hooks/guard-bash.py` (PreToolUse, Bash)

Cubre lo que las reglas `Edit(...)` y `Bash(...)` no ven. Bloquea:

- Saltarse husky: `--no-verify`, `git commit -n`, `HUSKY=`, `core.hooksPath`.
- Tocar los ficheros protegidos por la shell (`echo >`, `sed -i`…), salvo lanzar un gate tal cual.
- Ejecución indirecta: `sh -c`, `bash -c`, `eval`.

Solo el exit 2 bloquea; cualquier otro código deja pasar el comando. El script convierte cualquier error interno en exit 2 (falla cerrado). Si faltara `python3` en la imagen, el hook dejaría de proteger sin avisar.

Sigue comparando texto: sube el listón y caza lo accidental, pero no es un muro. Los muros son el contenedor y que `git commit` está en `ask`.
