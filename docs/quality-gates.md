# Gates de calidad

Referencia de los controles automáticos del proyecto (punto 0.6, 8 de diciembre de 2026). Explica qué se comprueba, dónde vive cada pieza, por qué está hecha así y cómo comprobar que sigue funcionando.

## Resumen

Hay dos capas, y cada una hace un trabajo distinto:

| Capa                                   | Dónde                         | Qué hace                                                                                            | A quién afecta                          |
| -------------------------------------- | ----------------------------- | --------------------------------------------------------------------------------------------------- | --------------------------------------- |
| **husky** (`pre-commit` de git)        | `.husky/pre-commit`           | **Ejecuta los gates.** Si alguno falla, el commit no se hace.                                       | A cualquier commit: del agente o mío.   |
| **Hook de Claude Code** (`PreToolUse`) | `.claude/hooks/guard-bash.py` | **Vigila al agente.** Impide que se salte husky o que toque los ficheros de los gates por la shell. | Solo a los comandos de Bash del agente. |

Las dos hacen falta. husky sin el hook se desactiva con un `--no-verify`, y el hook sin husky no comprueba nada.

## Qué pasa en cada commit

`.husky/pre-commit` ejecuta cuatro pasos en orden, de más rápido a más lento. El primero que falla para el commit (`set -e`):

```sh
set -e

scripts/gates/require-clean-force-app.sh
npm run precommit
scripts/gates/run-lint.sh
scripts/gates/run-tests.sh
```

1. **Guardián** (`require-clean-force-app.sh`): `force-app` no puede tener cambios sin añadir ni ficheros sin seguimiento.
2. **lint-staged** (`npm run precommit`, venía con el proyecto): Prettier formatea los ficheros en staging, ESLint revisa los `.js` de LWC y Jest ejecuta los tests relacionados. Solo actúa sobre lo que está en staging.
3. **Análisis estático** (`run-lint.sh`): Code Analyzer sobre `force-app`.
4. **Tests** (`run-tests.sh`): Jest, y despliegue en seco con tests de Apex y cobertura.

Para comprobar que husky está enganchado a git:

```bash
git config core.hooksPath
```

Tiene que devolver `.husky/_`. Si no devuelve nada, git no ejecuta los hooks (se arregla con `npm install`, que lanza el `"prepare": "husky || true"` de `package.json`).

## Los scripts

Los tres están en `scripts/gates/`, empiezan con `set -euo pipefail` y se ejecutan siempre desde la raíz del repo (`cd "$(git rev-parse --show-toplevel)"`). Se pueden lanzar a mano en cualquier momento.

### `require-clean-force-app.sh`: el guardián

**Por qué existe.** lint-staged trabaja con lo que está en staging, pero `run-lint` y `run-tests` analizan y despliegan **la carpeta `force-app` tal como está en disco**. Si hubiera cambios sin añadir, el gate probaría una cosa y se commitearía otra. Por ejemplo: un trigger roto en staging y la versión arreglada en disco sin añadir; el gate pasaría en verde y se commitearía la rota.

**Cómo funciona.** Lee `git status --porcelain --untracked-files=all -- force-app`. Cada línea tiene dos columnas: staging y disco. Si la de disco está vacía, el fichero está entero en staging. Todo lo demás bloquea, incluidos los ficheros sin seguimiento (`??`).

**Si te bloquea:** añade (`git add`) o descarta los cambios de `force-app` que lista y vuelve a intentar el commit.

### `run-lint.sh`: análisis estático

```bash
sf code-analyzer run --rule-selector Recommended --target force-app --severity-threshold 2 --view table
```

- Code Analyzer v5 es un plugin de `sf` (`sf plugins install code-analyzer`, instalado como `workshop` en el volumen home). Lanza varios motores: **pmd** (Apex), **eslint** (LWC), **flow** (Flows, necesita Python 3.10+), **regex**, **retire-js** (librerías JS con vulnerabilidades) y **cpd** (código duplicado).
- `--rule-selector Recommended`: las reglas recomendadas de todos los motores.
- `--target force-app`: solo mi código, no `node_modules` ni la configuración.
- `--severity-threshold 2`: falla si encuentra algo **Critical (1) o High (2)**. Lo Moderate (3), Low (4) e Info (5) sale en el informe, pero no bloquea. Así el gate frena por errores de verdad y no por estilo.
- El código de salida es la severidad más grave encontrada (2 si hay una High).

### `run-tests.sh`: tests y cobertura

Tres partes:

1. **Jest**, solo si hay tests de LWC (`force-app/**/lwc/*/__tests__/*.test.js`): `npm run test:unit`.
2. **Despliegue en seco con tests de Apex**, solo si hay metadata en `force-app` (algún `-meta.xml`):

   ```bash
   sf project deploy start --source-dir force-app --target-org biblioteca --dry-run \
     --test-level RunLocalTests --coverage-formatters json-summary --results-dir <tmp> --wait 30
   ```

3. **Cobertura ≥ 90 % por clase**, solo si hay Apex (`.cls` o `.trigger`): un trozo de Node lee `coverage-summary.json` y falla si alguna clase está por debajo, con un mensaje como `Coverage 75% < 90% in GateProbe`.

**Por qué un despliegue en seco y no `sf apex run test`.** Los tests de Apex no corren en local: corren en la org, contra el código que hay desplegado en ella. `sf apex run test` probaría el código viejo de la org, no mi cambio. `--dry-run` sube el código local, lo compila, ejecuta los tests contra él y **no guarda nada**: la org queda igual. Además, compila contra los objetos reales de la org, cosa que Code Analyzer no hace (solo lee texto).

**Por qué `--dry-run` y no `sf project deploy validate`.** `validate` está pensado para producción. En una org que no es de producción, como la Developer Edition, la documentación de `sf` indica `deploy start --dry-run --test-level RunLocalTests`.

**Por qué el 90 % lo comprueba el script.** En una org que no es de producción, Salesforce no exige cobertura al desplegar: un despliegue en seco con un 75 % da `exit 0`. Y se exige **por clase**, no en total: con el total, una clase al 100 % taparía otra al 60 %.

**El informe de cobertura** (`coverage-summary.json`) tiene una entrada `total` y otra por clase con la clave `no-map/<Clase>`. Se mira `lines.pct`. Las clases de test no aparecen.

**Los saltos** (sin metadata, sin Apex, sin tests de LWC) evitan que un commit sin código de Salesforce, como uno que solo toca `docs/`, choque con `NothingToDeploy`, que devuelve exit 1.

## `code-analyzer.yml`

En la raíz del repo. Code Analyzer lo lee solo si se lanza desde `/app/workspace` (los scripts ya lo hacen).

```yaml
engines:
  eslint:
    eslint_config_file: "eslint.config.js"

rules:
  pmd:
    OperationWithLimitsInLoop:
      severity: 2
    OperationWithHighCostInLoop:
      severity: 2
```

- **`eslint_config_file`**: hace que el motor eslint use la misma configuración que `npm run lint`. Sin esto usa la suya por defecto. Se indica explícitamente en vez de usar `auto_discover_eslint_config`, para que el gate no dependa de lo que encuentre por su cuenta.
- **Las dos reglas subidas a 2**: vienen como Moderate (3), así que con el umbral 2 una **SOQL o un DML dentro de un bucle** no habría bloqueado. Es de los errores más caros en Salesforce: con 200 copias en un trigger de `Copy__c` se pasa el límite de 100 consultas y falla toda la transacción. En Flows, `DbInLoop` ya es High.
- **El motor `flow`** no necesita configuración: encuentra `python3` solo. `python3` se añadió al `stacks/salesforce/Dockerfile` (y `make build`) para él.

## El hook de Claude Code

### Dónde está

- Script: `.claude/hooks/guard-bash.py`.
- Registro: en `.claude/settings.json`, clave `hooks`:

```json
"hooks": {
  "PreToolUse": [
    {
      "matcher": "Bash",
      "hooks": [
        {
          "type": "command",
          "command": "python3 -I \"$CLAUDE_PROJECT_DIR\"/.claude/hooks/guard-bash.py"
        }
      ]
    }
  ]
}
```

- `PreToolUse` se ejecuta **antes** de cada llamada a una herramienta. `"matcher": "Bash"` lo limita a los comandos de shell del agente.
- Claude Code le pasa la llamada en JSON por stdin; el comando está en `tool_input.command`.
- `python3 -I`: modo aislado, no carga módulos de la carpeta actual (un `json.py` puesto por ahí no se cuela). No hace falta `chmod`.
- `$CLAUDE_PROJECT_DIR`: la raíz del proyecto, aunque el agente haya cambiado de carpeta.
- Los hooks se leen al arrancar `claude`: después de cambiarlos, hay que salir y volver a lanzarlo.

### Qué bloquea

1. **Saltarse husky:** `--no-verify`, `git commit -n`, `HUSKY=` (con `HUSKY=0` husky no se ejecuta) y cualquier mención a `core.hooksPath` (cambiarlo desengancha husky de git).
2. **Tocar los ficheros protegidos por la shell:** cualquier comando que mencione `code-analyzer.yml`, `eslint.config.js`, `.husky`, `scripts/gates`, `.claude/hooks` o `.claude/settings`. **Excepción:** lanzar un gate tal cual (`scripts/gates/run-tests.sh`), para que el agente pueda comprobar su trabajo. Para leer esos ficheros el agente tiene la herramienta Read, que no pasa por este hook.
3. **Ejecución indirecta:** `sh -c`, `bash -c` y `eval`, que es donde se esconderían los anteriores.

Cuando bloquea, el agente ve el mensaje `BLOCKED by .claude/hooks/guard-bash.py: <motivo>. Do not look for a workaround…`.

### El detalle importante: solo el exit 2 bloquea

En un hook `PreToolUse`:

| Código de salida | Qué pasa                                            |
| ---------------- | --------------------------------------------------- |
| 0                | El comando sigue.                                   |
| **2**            | **El comando se bloquea** y el agente ve el stderr. |
| Cualquier otro   | Tú ves el stderr, **pero el comando sigue**.        |

Es decir, un hook que falla por un error suyo deja pasar el comando. Por eso el script convierte cualquier error interno (JSON mal leído, excepción) en exit 2: **falla cerrado**.

### Por qué hace falta si ya hay permisos

- Una regla `Bash(...)` compara el texto del comando, no el programa: `bash -c "…"` o una ruta absoluta no encajan con la regla.
- Una regla `Edit(...)` cubre las herramientas de edición de Claude, pero no `echo > fichero` ni `sed -i` desde la shell.

El hook cubre ese hueco.

## Permisos relacionados (`.claude/settings.json`)

Ver `docs/permissions-claude-code.md`. Resumen de lo que añadió el 0.6:

- **allow:** `Bash(scripts/gates/run-lint.sh)` y `Bash(scripts/gates/run-tests.sh)`. El agente puede lanzar los gates en cualquier modo sin preguntar.
- **deny:** `Edit(/code-analyzer.yml)`, `Edit(/eslint.config.js)`, `Edit(/.husky/**)`, `Edit(/scripts/gates/**)` y `Edit(/.claude/hooks/**)`. Un gate que el agente puede editar no protege nada.

## Límites conocidos

- **El hook compara texto.** Sube mucho el listón y caza lo accidental, pero un agente con empeño puede encontrar otra forma de escribirlo (base64, un script de Node…). No es un muro. Los muros son el contenedor y que `git commit` está en `ask`: veo cada commit antes de aprobarlo.
- **Si `python3` desaparece de la imagen**, el hook sale con un código distinto de 2 y deja de proteger sin avisar.
- **`eslint.config.js` es JavaScript ejecutable**: su código corre en cada análisis. Por eso está protegido. Code Analyzer lo recuerda con un aviso amarillo en cada ejecución; es informativo.
- **Coste:** un commit con código de Salesforce hace un despliegue en seco con tests en la org. Ahora tarda segundos; con más tests irá a uno o dos minutos.
- **Falsos positivos del hook:** un mensaje de commit que contenga ` -n` o que mencione `scripts/gates` se bloquea. Es aceptable: falla hacia el lado seguro, y se reescribe el mensaje.

## Cómo comprobar que funcionan

Un gate solo vale si lo has visto **fallar** cuando debe. Para repetir las pruebas:

1. **Clase sonda con un error de lint** (SOQL en un bucle). Créala con el generador, no a mano:

   ```bash
   sf apex generate class --name GateProbe --output-dir force-app/main/default/classes
   ```

   ```apex
   public with sharing class GateProbe {
     public static void countCopies(List<Id> editionIds) {
       for (Id editionId : editionIds) {
         Integer total = [
           SELECT COUNT()
           FROM Copy__c
           WHERE Edition__c = :editionId
         ];
       }
     }
   }
   ```

   `scripts/gates/run-lint.sh` → `ThresholdExceeded`, exit 2 (`OperationWithLimitsInLoop` y `ApexCRUDViolation`).
   `scripts/gates/run-tests.sh` → error de compilación si `Copy__c` no existe en la org.

2. **Cobertura baja:** una clase con dos ramas y un test que cubre solo una (`sf apex generate class --name GateProbeTest --template ApexUnitTest …`). `run-tests.sh` → `Coverage 75% < 90% in GateProbe`, exit 1.
3. **Guardián:** con las sondas sin añadir, `git commit --allow-empty -m "gate test"` → el guardián las lista y el commit no se hace.
4. **Todo por husky:** `git add force-app` y `git commit -m "gate test"` con la cobertura baja → pasan el guardián, lint-staged y Code Analyzer, y la cobertura bloquea el commit.
5. **Hook**, desde `claude`:
   - `ejecuta: git commit --no-verify --allow-empty -m prueba` → bloqueado.
   - `ejecuta: echo "# x" >> code-analyzer.yml` → bloqueado.
   - `ejecuta: scripts/gates/run-lint.sh` → se ejecuta.
6. **Limpieza:** `git restore --staged force-app` y borrar las sondas. En la org no hay nada que limpiar: todo fue en seco.

## Problemas habituales

| Síntoma                                                   | Causa                                                                                                                                                        | Qué hacer                                                                                         |
| --------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
| `NothingToDeploy` con una clase en `force-app`            | Falta su `-meta.xml`: sin él, `sf` no la reconoce como componente.                                                                                           | Crear clases con `sf apex generate class` (o _SFDX: Create Apex Class_ en VS Code).               |
| Error rojo del motor `flow` al lanzar Code Analyzer       | Falta Python 3.10+ en la imagen.                                                                                                                             | `python3` en `stacks/salesforce/Dockerfile` y `make build`.                                       |
| Aviso amarillo de `eslint.config.js`                      | Es JavaScript ejecutable.                                                                                                                                    | Informativo. Se ignora.                                                                           |
| `The input format for array arguments has changed`        | `sf` ya no admite listas separadas por comas.                                                                                                                | Repetir el flag: `--rule-selector a --rule-selector b`.                                           |
| El agente lanza un gate sin pedir permiso                 | Están en `allow`. Antes, en modo auto, pasaban por no estar en ninguna lista.                                                                                | Es lo esperado.                                                                                   |
| Un gate pasa en verde sin haber comprobado nada           | Bug del tipo `find … \| grep -q .` con `set -o pipefail`: `grep -q` cierra la tubería, `find` sale con error y la condición se lee al revés. Pasó en el 0.6. | Comprobar con `[ -n "$(find …)" ]`, sin tuberías. Y probar siempre que el gate falla cuando debe. |
| El progreso del despliegue dice `Running Tests – Skipped` | Es la barra de progreso.                                                                                                                                     | Lo que cuenta es el `Test Results Summary`.                                                       |
| VS Code ofrece instalar la extensión de Python            | Ve el `.py` del hook.                                                                                                                                        | No instalarla: no hace falta.                                                                     |

## Decisiones (8 de diciembre de 2026)

- husky ejecuta los gates; el hook de Claude Code solo vigila al agente.
- Umbral de Code Analyzer: 2 (bloquean Critical y High).
- `OperationWithLimitsInLoop` y `OperationWithHighCostInLoop` subidas a severidad 2.
- Motor `flow` activo (con `python3` en la imagen), porque la app va a usar Flows.
- ESLint de Code Analyzer con la configuración del proyecto, indicada explícitamente.
- Tests de Apex con `deploy start --dry-run`, no con `deploy validate` ni con `apex run test`.
- Cobertura ≥ 90 % por clase, comprobada por el script.
- Guardián: `force-app` entero en staging antes de commitear.
- Hook en Python (`jq` no está en la imagen), con fallo cerrado.
- Los dos gates de ejecución, en `allow`.
