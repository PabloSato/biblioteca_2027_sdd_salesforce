# Gates de calidad

Referencia de los controles automáticos del proyecto (punto 0.6, 8 de diciembre de 2026; protección de los tests de Apex añadida el 11 de diciembre; suite completa movida al push el 23 de diciembre; mutation testing el 27). Explica qué se comprueba, dónde vive cada pieza, por qué está hecha así y cómo comprobar que sigue funcionando.

> **Mantenimiento:** cualquier cambio en el flujo de los gates (`.husky/`, `scripts/gates/`, `code-analyzer.yml`, `eslint.config.js`, `.claude/hooks/`, los `hooks` o los permisos de los gates en `.claude/settings.json`, o `lint-staged` en `package.json`) actualiza este documento **en el mismo commit**, y añade una sección `Decisiones` nueva con su fecha, sin reescribir las anteriores. La regla está también en la skill `ejecutar` (`.claude/skills/ejecutar/SKILL.md`, Quality gates).

## Resumen

Hay dos capas, y cada una hace un trabajo distinto:

| Capa                                         | Dónde                                                          | Qué hace                                                                                                                                                             | A quién afecta                                                               |
| -------------------------------------------- | -------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| **husky** (`pre-commit` y `pre-push` de git) | `.husky/pre-commit` y `.husky/pre-push`                        | **Ejecuta los gates.** Si alguno falla, el commit o el push no se hace.                                                                                              | A cualquier commit, del agente o mío, y a mis push (el agente no hace push). |
| **Hooks de Claude Code** (`PreToolUse`)      | `.claude/hooks/guard-bash.py` y `.claude/hooks/guard-tests.py` | **Vigilan al agente.** Impiden que se salte husky, que toque los ficheros de los gates o los tests de Apex por la shell, y que escriba tests fuera de `test-writer`. | Solo a las herramientas del agente (Bash, Edit, Write).                      |

Las dos hacen falta. husky sin los hooks se desactiva con un `--no-verify`, y los hooks sin husky no comprueban nada.

## Cuándo se toca la org

Cada viaje a la org espera en la cola de Salesforce, y esa espera no se controla. Por eso se hacen los menos posibles:

| Momento                     | Qué se lanza                    | ¿Guarda algo en la org?    | Viajes |
| --------------------------- | ------------------------------- | -------------------------- | ------ |
| Tests en rojo de una tarea  | `run-red.sh`                    | No                         | 1      |
| Verde y deploy de una tarea | `run-deploy.sh`                 | **Sí**, si pasan los tests | 1      |
| Commit                      | Lint, sin org                   | No                         | 0      |
| Tarea `NN-mutation`         | `run-mutation.sh`               | No                         | 1 o 2  |
| Push, al acabar la rama     | `run-tests.sh` (suite completa) | No                         | 1      |

Son los viajes mínimos: si algo falla, se repite el viaje.

La tarea `NN-mutation` solo existe si la rama cambia lógica de Apex, y va una vez por rama. Si no sobrevive ningún mutante, es un viaje. Si hay que añadir tests, son tres: los mutantes, relanzar los que han recibido test y el `run-deploy.sh` que guarda los tests.

## Qué pasa en cada commit

`.husky/pre-commit` no toca la org. Primero mira si el commit solo lleva `.md`:

- **Solo `.md`:** ejecuta lint-staged (`npm run precommit`) y termina. No hay código que comprobar.
- **Cualquier otro fichero:** ejecuta tres pasos en orden. El primero que falla para el commit (`set -e`):

```sh
scripts/gates/require-clean-force-app.sh
npm run precommit
scripts/gates/run-lint.sh
```

1. **Guardián** (`require-clean-force-app.sh`): `force-app` no puede tener cambios sin añadir ni ficheros sin seguimiento.
2. **lint-staged** (`npm run precommit`, venía con el proyecto): Prettier formatea los ficheros en staging, ESLint revisa los `.js` de LWC y Jest ejecuta los tests relacionados. Solo actúa sobre lo que está en staging.
3. **Análisis estático** (`run-lint.sh`): Code Analyzer sobre `force-app`.

La decisión se toma por los ficheros en staging, incluidos los borrados, y no por el mensaje del commit: un `docs:` en el mensaje no salta nada.

## Qué pasa en cada push

El push lo hago yo, cuando la rama está terminada. `.husky/pre-push`:

1. **Exige `force-app` sin cambios pendientes de commitear.** La suite prueba lo que hay en disco, así que tiene que ser lo mismo que se sube.
2. **Si la rama solo cambia `.md`** respecto a `origin/develop`, termina sin tocar la org. Si `origin/develop` no existe en local, no se salta nada.
3. **Ejecuta la suite completa** (`run-tests.sh`): Jest, y despliegue en seco con todos los tests de Apex y cobertura. Si falla, no hay push.

## Comprobar que husky está enganchado

```bash
git config core.hooksPath
```

Tiene que devolver `.husky/_`. Si no devuelve nada, git no ejecuta los hooks (se arregla con `npm install`, que lanza el `"prepare": "husky || true"` de `package.json`).

## Los scripts

Los seis están en `scripts/gates/`, empiezan con `set -euo pipefail` y se ejecutan siempre desde la raíz del repo (`cd "$(git rev-parse --show-toplevel)"`). Se pueden lanzar a mano en cualquier momento, pero `run-deploy.sh` guarda cambios en la org. En la misma carpeta está `mutation.py`, el motor de `run-mutation.sh`: no se lanza solo.

| Script                       | Quién lo lanza                                |
| ---------------------------- | --------------------------------------------- |
| `require-clean-force-app.sh` | El pre-commit                                 |
| `run-lint.sh`                | El pre-commit, y el agente antes de desplegar |
| `run-red.sh`                 | `test-writer`, para el rojo                   |
| `run-deploy.sh`              | El agente principal, con mi aprobación        |
| `run-mutation.sh`            | `mutation-tester`, y el agente al relanzar    |
| `run-tests.sh`               | El pre-push                                   |

### `require-clean-force-app.sh`: el guardián

**Por qué existe.** lint-staged trabaja con lo que está en staging, pero `run-lint` analiza **la carpeta `force-app` tal como está en disco**. Si hubiera cambios sin añadir, el gate probaría una cosa y se commitearía otra. Por ejemplo: un trigger con un error en staging y la versión arreglada en disco sin añadir; el gate pasaría en verde y se commitearía la del error.

**Cómo funciona.** Lee `git status --porcelain --untracked-files=all -- force-app`. Cada línea tiene dos columnas: staging y disco. Si la de disco está vacía, el fichero está entero en staging. Todo lo demás bloquea, incluidos los ficheros sin seguimiento (`??`).

**Si te bloquea:** añade (`git add`) o descarta los cambios de `force-app` que lista y vuelve a intentar el commit.

**En el push no se usa.** Da por bueno lo que está en staging, y ahí hace falta que esté commiteado. `pre-push` lo comprueba por su cuenta.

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

**Por qué un despliegue en seco y no `sf apex run test`.** Los tests de Apex no corren en local: corren en la org, contra el código que hay desplegado en ella. `sf apex run test` probaría lo que haya en la org, que puede no coincidir con la rama. `--dry-run` sube el código local, lo compila, ejecuta los tests contra él y **no guarda nada**: la org queda igual. Además, compila contra los objetos reales de la org, cosa que Code Analyzer no hace (solo lee texto).

**Por qué `--dry-run` y no `sf project deploy validate`.** `validate` está pensado para producción. En una org que no es de producción, como la Developer Edition, la documentación de `sf` indica `deploy start --dry-run --test-level RunLocalTests`.

**Por qué el 90 % lo comprueba el script.** En una org que no es de producción, Salesforce no exige cobertura al desplegar: un despliegue en seco con un 75 % da `exit 0`. Y se exige **por clase**, no en total: con el total, una clase al 100 % taparía otra al 60 %.

**El informe de cobertura** (`coverage-summary.json`) tiene una entrada `total` y otra por clase con la clave `no-map/<Clase>`. Se mira `lines.pct`. Las clases de test no aparecen.

**Los saltos** (sin metadata, sin Apex, sin tests de LWC) evitan que un repo sin código de Salesforce choque con `NothingToDeploy`, que devuelve exit 1. Miran lo que hay en `force-app`, no lo que cambia: el salto de los cambios que solo llevan `.md` lo hacen `pre-commit` y `pre-push`.

### `run-red.sh`: rojo de los tests de la tarea

**Por qué existe.** `run-tests.sh` ejecuta toda la suite y tarda varios minutos. Para ver el rojo de los tests nuevos basta con ejecutar las clases de test que la tarea toca.

**Cómo funciona.**

1. Lee `git status --porcelain --untracked-files=all -- force-app` y se queda con los `*Test.cls` creados o cambiados. Los borrados se ignoran.
2. Si cambió `TestDataFactory.cls`, ejecuta todos los tests locales (`--test-level RunLocalTests`), porque lo usan todas las clases.
3. Si no, hace un despliegue en seco con `--test-level RunSpecifiedTests` y un `--tests <Clase>` por cada clase:

   ```bash
   sf project deploy start --source-dir force-app --target-org biblioteca --dry-run \
     --test-level RunSpecifiedTests --tests <Clase> … --wait 30
   ```

- **No comprueba la cobertura.** En rojo nunca llegaría al 90 %, y la cobertura por clase solo tiene sentido con la suite entera.
- **No guarda nada en la org**, igual que `run-tests.sh`.
- **El código de salida es el del despliegue:** distinto de 0 si algún test falla, que es lo esperado en rojo.
- **Si no hay ninguna clase de test cambiada**, avisa («nothing to run») y sale con 1. En una tarea sin tests no se usa.

Lo usa `test-writer`. El verde no se comprueba aquí, sino en `run-deploy.sh`, para no hacer otro viaje a la org.

### `run-deploy.sh`: verde y deploy real

**Por qué existe.** Antes el verde y el deploy eran dos viajes a la org. Este script los junta: despliega de verdad y pasa los tests en el mismo comando. **Si falla algún test, Salesforce lo deshace todo y no guarda nada.**

**Qué despliega.** Solo los ficheros de `force-app` creados o cambiados en el disco (`git status --porcelain -z --untracked-files=all -- force-app`), cada uno con su `--source-dir`. Los LWC y Aura van como bundle entero (su carpeta). Los borrados se ignoran.

**Por qué no todo `force-app`.** Con `RunSpecifiedTests`, Salesforce exige que los tests ejecutados cubran al menos el 75 % de **cada** clase y trigger del paquete. Con todo `force-app` en el paquete, los tests de una tarea no cubren las clases de las demás y el deploy falla aunque pasen todos sus tests (pasó en la tarea 01 de `feat/name-normalization`: 23/23 en verde y `Status: Failed` por 32 clases al 0 %).

**Qué tests pasa:**

| Qué ha cambiado en `force-app`               | Tests que pasa                                                                               |
| -------------------------------------------- | -------------------------------------------------------------------------------------------- |
| `TestDataFactory.cls`                        | Todos los locales (`RunLocalTests`)                                                          |
| Clases de test, o Apex con su `<Clase>Test`  | Las clases de test cambiadas y el `<Clase>Test` de cada clase cambiada (`RunSpecifiedTests`) |
| Apex sin ningún test (ni cambiado ni propio) | Todos los locales (`RunLocalTests`)                                                          |
| Solo metadata o LWC                          | Ninguno (`NoTestRun`)                                                                        |
| Nada                                         | No despliega y sale con 1                                                                    |

- **Antes de desplegar imprime** el nivel de tests y la lista de ficheros que sube.
- **El test de una clase se busca por nombre** (`<Clase>Test.cls` en `force-app`). Si una clase cambiada solo la cubre un test con otro nombre y ese test no cambia, la cobertura no llegará: hay que tocar ese test en la tarea o desplegar con `RunLocalTests`.
- **Pide mi aprobación** cada vez: está en `ask`.
- **No comprueba la cobertura.** Eso lo hace la suite completa en el push.
- **No borra nada de la org:** un fichero borrado en local sigue desplegado.
- **Si se agotan los 30 minutos de `--wait`**, el despliegue sigue en la org. No se lanza otro: se consulta con `sf project deploy report --job-id <id> --target-org biblioteca`.

### `run-mutation.sh`: mutation testing

**Por qué existe.** La cobertura dice qué líneas ejecutan los tests, no si detectan un fallo en ellas. Aquí se rompe el código a propósito, un fallo pequeño cada vez (un **mutante**), y se mira si algún test se pone en rojo. Si ninguno lo hace, el mutante **sobrevive**: falta un test.

**Cómo funciona.** Un viaje por mutante no es viable, así que van todos en uno:

1. `mutation-tester` escribe la lista en `.mutation/mutants.json` (carpeta ignorada por git). El formato está al principio de `mutation.py`.
2. El script copia cada clase en `/tmp/biblioteca-mutation` con todos los mutantes dentro. Cada uno está apagado y se enciende con su número: `MutationSwitch.active == 3 ? (mutado) : (original)`.
3. Hace una copia de los tests por mutante, que enciende el suyo al empezar cada método. La copia 0 es el **control**: ningún mutante encendido.
4. Lo lanza todo en un despliegue en seco con `RunSpecifiedTests` y saca el resultado de cada mutante.

- **No toca `force-app` ni guarda nada en la org.** `MutationSwitch` y las copias solo existen durante el despliegue en seco.
- **El control tiene que salir verde.** Si no, el script para: los resultados no valdrían.
- **Estados:** `killed` (algún test lo detecta), `SURVIVED` (ninguno) y `UNCLEAR` (sin resultado fiable, por ejemplo por un bloqueo de registros entre tests).
- **El código de salida es 0 si el resultado es válido, aunque haya supervivientes.** No es un gate que bloquee: los supervivientes los decido yo en el Gate A de la tarea.
- **Si se corta o se agotan los 30 minutos**, se vuelve a lanzar igual: retoma el mismo despliegue (`.mutation/job.json`), no hace otro viaje.
- **Con `"only": [1, 3]`** en `mutants.json` ejecuta solo esos mutantes.
- **Si un mutante no compila**, no se prueba ninguno: el script dice cuál es, se corrige o se quita, y se relanza.

## `code-analyzer.yml`

En la raíz del repo. Code Analyzer lo lee solo si se lanza desde `/app/workspace` (los scripts ya lo hacen).

```yaml
engines:
  eslint:
    eslint_config_file: "eslint.config.js"
  pmd:
    custom_rulesets:
      - pmd-biblioteca.xml

rules:
  pmd:
    OperationWithLimitsInLoop:
      severity: 2
    OperationWithHighCostInLoop:
      severity: 2
```

- **`eslint_config_file`**: hace que el motor eslint use la misma configuración que `npm run lint`. Sin esto usa la suya por defecto. Se indica explícitamente en vez de usar `auto_discover_eslint_config`, para que el gate no dependa de lo que encuentre por su cuenta.
- **Las dos reglas subidas a 2**: vienen como Moderate (3), así que con el umbral 2 una **SOQL o un DML dentro de un bucle** no habría bloqueado. Es de los errores más caros en Salesforce: con 200 copias en un trigger de `Copy__c` se pasa el límite de 100 consultas y falla toda la transacción. En Flows, `DbInLoop` ya es High.
- **`custom_rulesets`**: el motor pmd carga además `pmd-biblioteca.xml`, en la raíz del repo, con los ajustes de reglas propios del proyecto (ver abajo).
- **El motor `flow`** no necesita configuración: encuentra `python3` solo. `python3` se añadió al `stacks/salesforce/Dockerfile` (y `make build`) para él.

### `pmd-biblioteca.xml`

Conjunto de reglas de PMD del proyecto, en la raíz del repo. Hoy solo ajusta una regla, `ApexUnitTestClassShouldHaveAsserts`, con `additionalAssertMethodPattern` = `assert\w+`: un método de test que comprueba mediante un helper propio cuyo nombre empieza por `assert` (por ejemplo `assertDuplicate`) cuenta como que tiene aserciones. Sin ese patrón, la regla solo reconoce las llamadas directas a `Assert` y marca esos tests. Es una regla de calidad de tests y no cambia el umbral del gate.

## Los hooks de Claude Code

### Dónde están

- Scripts: `.claude/hooks/guard-bash.py` (comandos de shell) y `.claude/hooks/guard-tests.py` (edición de ficheros, desde el 11 de diciembre).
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
    },
    {
      "matcher": "Edit|Write|MultiEdit",
      "hooks": [
        {
          "type": "command",
          "command": "python3 -I \"$CLAUDE_PROJECT_DIR\"/.claude/hooks/guard-tests.py"
        }
      ]
    }
  ]
}
```

- `PreToolUse` se ejecuta **antes** de cada llamada a una herramienta. `"matcher": "Bash"` limita `guard-bash.py` a los comandos de shell del agente; `"matcher": "Edit|Write|MultiEdit"` limita `guard-tests.py` a las herramientas que escriben ficheros.
- Claude Code les pasa la llamada en JSON por stdin: el comando está en `tool_input.command` y la ruta del fichero en `tool_input.file_path`. Si la llamada la hace un subagente, el JSON trae además `agent_type` (por ejemplo `test-writer`).
- `python3 -I`: modo aislado, no carga módulos de la carpeta actual (un `json.py` puesto por ahí no se cuela). No hace falta `chmod`.
- `$CLAUDE_PROJECT_DIR`: la raíz del proyecto, aunque el agente haya cambiado de carpeta.
- Los hooks se leen al arrancar `claude`: después de cambiarlos, hay que salir y volver a lanzarlo.

### Qué bloquea `guard-bash.py`

1. **Saltarse husky:** `--no-verify`, `git commit -n`, `HUSKY=` (con `HUSKY=0` husky no se ejecuta) y cualquier mención a `core.hooksPath` (cambiarlo desengancha husky de git).
2. **Tocar los ficheros protegidos por la shell:** cualquier comando que mencione `code-analyzer.yml`, `eslint.config.js`, `.husky`, `scripts/gates`, `.claude/hooks` o `.claude/settings`. **Excepción:** lanzar un gate tal cual, sin nada más en el comando (`scripts/gates/run-lint.sh`, `scripts/gates/run-red.sh`, `scripts/gates/run-deploy.sh`…), para que el agente pueda comprobar y desplegar su trabajo. El hook también deja pasar `run-tests.sh`, pero lo bloquea su regla `deny`. Para leer esos ficheros el agente tiene la herramienta Read, que no pasa por este hook.
3. **Tocar los tests de Apex por la shell:** cualquier comando que mencione una palabra acabada en `Test` (`BookTest`, `GateProbeTest`…) o `TestDataFactory`. Los tests solo los escribe `test-writer`, con Edit/Write, y ahí los vigila `guard-tests.py`; por la shell no los toca nadie. La misma excepción del gate tal cual se aplica.
4. **Ejecución indirecta:** `sh -c`, `bash -c` y `eval`, que es donde se esconderían los anteriores.

Cuando bloquea, el agente ve el mensaje `BLOCKED by .claude/hooks/guard-bash.py: <motivo>. Do not look for a workaround…`.

### Qué bloquea `guard-tests.py`

Separa en las dos direcciones quién escribe los tests de Apex (ver `.claude/rules/testing.md` y `.claude/agents/test-writer.md`):

- **Tests protegidos:** `force-app/**/classes/*Test.cls`, `TestDataFactory.cls` y sus `-meta.xml`.
- **El agente principal (o cualquier subagente que no sea `test-writer`) no puede crear ni editar un test.** Así el código no se escribe para que un test pase cambiando el test.
- **`test-writer` no puede escribir nada que no sea un test.** Así no implementa la lógica que está probando.
- **`mutation-tester` solo puede escribir `.mutation/mutants.json`.** Los fallos los mete el script en una copia, nunca el agente en el código.

Cuando bloquea, el mensaje es `BLOCKED by .claude/hooks/guard-tests.py: <ruta> is a protected Apex test…`, `…test-writer only writes Apex tests, not <ruta>…` o `…mutation-tester only writes .mutation/mutants.json, not <ruta>…`.

### El detalle importante: solo el exit 2 bloquea

En un hook `PreToolUse`:

| Código de salida | Qué pasa                                            |
| ---------------- | --------------------------------------------------- |
| 0                | El comando sigue.                                   |
| **2**            | **El comando se bloquea** y el agente ve el stderr. |
| Cualquier otro   | Tú ves el stderr, **pero el comando sigue**.        |

Es decir, un hook que falla por un error suyo deja pasar el comando. Por eso los dos scripts convierten cualquier error interno (JSON mal leído, excepción) en exit 2: **fallan cerrado**.

### Por qué hace falta si ya hay permisos

- Una regla `Bash(...)` compara el texto del comando, no el programa: `bash -c "…"` o una ruta absoluta no encajan con la regla.
- Una regla `Edit(...)` cubre las herramientas de edición de Claude, pero no `echo > fichero` ni `sed -i` desde la shell.

`guard-bash.py` cubre ese hueco. Y `guard-tests.py` hace algo que una regla de permisos no puede: distinguir **quién** edita (`test-writer` u otro agente), no solo qué fichero.

## Permisos relacionados (`.claude/settings.json`)

Ver `docs/permissions-claude-code.md`. Resumen de los que afectan a los gates:

- **allow:** `Bash(scripts/gates/run-lint.sh)`, `Bash(scripts/gates/run-red.sh)` y `Bash(scripts/gates/run-mutation.sh)`. El agente puede lanzarlos en cualquier modo sin preguntar. También `Edit(/.mutation/**)`, para la lista de mutantes.
- **ask:** `Bash(scripts/gates/run-deploy.sh)` y `Bash(./scripts/gates/run-deploy.sh)`: guarda cambios en la org, así que apruebo cada uno, igual que `sf project deploy start`.
- **deny:** `Bash(scripts/gates/run-tests.sh)` y `Bash(./scripts/gates/run-tests.sh)`: la suite completa solo la ejecuta el pre-push.
- **deny:** `Bash(git push *)`: el push lo hago yo.
- **deny:** `Edit(/.claude/settings*.json)` (también cubre `settings.local.json`), `Edit(/code-analyzer.yml)`, `Edit(/eslint.config.js)`, `Edit(/.husky/**)`, `Edit(/scripts/gates/**)` y `Edit(/.claude/hooks/**)`. Un gate que el agente puede editar no protege nada.

## Límites conocidos

- **El hook compara texto.** Sube mucho el listón y caza lo accidental, pero un agente con empeño puede encontrar otra forma de escribirlo (base64, un script de Node…). No es un muro. Los muros son el contenedor y que `git commit` está en `ask`: veo cada commit antes de aprobarlo.
- **Si `python3` desaparece de la imagen**, los dos hooks salen con un código distinto de 2 y dejan de proteger sin avisar.
- **`eslint.config.js` es JavaScript ejecutable**: su código corre en cada análisis. Por eso está protegido. Code Analyzer lo recuerda con un aviso amarillo en cada ejecución; es informativo.
- **Lo que una tarea rompe fuera de ella se ve en el push.** El deploy de cada tarea solo pasa sus tests, así que un fallo en otra clase, o una cobertura por debajo del 90 %, no sale hasta la suite completa, con el cambio ya en la org. Se acepta a cambio de no esperar la cola de Salesforce en cada commit.
- **Mutation testing no cubre lo asíncrono** (`@future`, Queueable, Batch, Schedulable): corre en otra transacción y no ve qué mutante está encendido. Tampoco las consultas SOQL ni los valores iniciales de los campos `static`.
- **`pre-push` prueba la rama que está abierta**, no la que se nombra en el comando. Hay que hacer push desde la propia rama.
- **Falsos positivos de `guard-bash.py`:** un mensaje de commit que contenga ` -n`, que mencione `scripts/gates` o una palabra acabada en `Test` se bloquea. También `sf apex run test --class-names BookTest`: el agente no puede lanzar un test concreto por nombre, solo `RunLocalTests` o el gate. Es aceptable: falla hacia el lado seguro, y se reescribe el mensaje.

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

2. **Guardián:** con la sonda sin añadir, `git commit --allow-empty -m "gate test"` → el guardián la lista y el commit no se hace.
3. **Lint por husky:** `git add force-app` y `git commit -m "gate test"` con la sonda del punto 1 → pasan el guardián y lint-staged, y Code Analyzer bloquea el commit.
4. **Cobertura baja:** una clase con dos ramas y un test que cubre solo una (`sf apex generate class --name GateProbeTest --template ApexUnitTest …`). `run-tests.sh` → `Coverage 75% < 90% in GateProbe`, exit 1. Desde el 11 de diciembre el agente principal **no puede crear `GateProbeTest`**: `guard-bash.py` bloquea el comando (menciona `GateProbeTest`) y `guard-tests.py` bloquea escribirlo. Lo crea el propietario a mano, o `test-writer`.
5. **Commit solo con `.md`:** cambia un `.md`, añádelo y commitea → sale `Solo .md: se salta el lint.` y acaba enseguida.
6. **Push:** `git push --dry-run` ejecuta el pre-push sin subir nada.
   - Con un cambio sin commitear en `force-app` → para y lo avisa.
   - Con una rama que lleva código → arranca la suite.
   - Con una rama que solo lleva `.md` → `Solo .md: se salta la suite.`
7. **Deploy con un test que falla:** `run-deploy.sh` → exit distinto de 0, y el cambio no aparece en la org.
8. **Hooks**, desde `claude`:
   - `ejecuta: git commit --no-verify --allow-empty -m prueba` → bloqueado.
   - `ejecuta: echo "# x" >> code-analyzer.yml` → bloqueado.
   - `ejecuta: cat force-app/main/default/classes/GateProbeTest.cls` → bloqueado (test de Apex por la shell).
   - `crea con Write force-app/main/default/classes/GateProbeTest.cls` → bloqueado por `guard-tests.py`.
   - `ejecuta: scripts/gates/run-lint.sh` → se ejecuta.
   - `ejecuta: scripts/gates/run-deploy.sh` → pide aprobación.
9. **Mutation testing:** lanza `mutation-tester` sobre una clase con un test que no comprueba nada → sus mutantes salen `SURVIVED`. Pídele que escriba otro fichero → bloqueado por `guard-tests.py`.
10. **Limpieza:** `git restore --staged force-app` y borrar las sondas (`GateProbeTest` lo borra el propietario: el agente no puede nombrarlo por la shell). En la org no hay nada que limpiar, salvo que un `run-deploy.sh` haya terminado en verde con las sondas dentro.

## Problemas habituales

| Síntoma                                                                           | Causa                                                                                                                                                        | Qué hacer                                                                                         |
| --------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
| `NothingToDeploy` con una clase en `force-app`                                    | Falta su `-meta.xml`: sin él, `sf` no la reconoce como componente.                                                                                           | Crear clases con `sf apex generate class` (o _SFDX: Create Apex Class_ en VS Code).               |
| Error rojo del motor `flow` al lanzar Code Analyzer                               | Falta Python 3.10+ en la imagen.                                                                                                                             | `python3` en `stacks/salesforce/Dockerfile` y `make build`.                                       |
| Aviso amarillo de `eslint.config.js`                                              | Es JavaScript ejecutable.                                                                                                                                    | Informativo. Se ignora.                                                                           |
| `The input format for array arguments has changed`                                | `sf` ya no admite listas separadas por comas.                                                                                                                | Repetir el flag: `--rule-selector a --rule-selector b`.                                           |
| El agente lanza `run-lint.sh`, `run-red.sh` o `run-mutation.sh` sin pedir permiso | Están en `allow`.                                                                                                                                            | Es lo esperado. `run-deploy.sh` sí tiene que pedirlo.                                             |
| Un gate pasa en verde sin haber comprobado nada                                   | Bug del tipo `find … \| grep -q .` con `set -o pipefail`: `grep -q` cierra la tubería, `find` sale con error y la condición se lee al revés. Pasó en el 0.6. | Comprobar con `[ -n "$(find …)" ]`, sin tuberías. Y probar siempre que el gate falla cuando debe. |
| El progreso del despliegue dice `Running Tests – Skipped`                         | Es la barra de progreso.                                                                                                                                     | Lo que cuenta es el `Test Results Summary`.                                                       |
| Se agota el `--wait` de un despliegue                                             | Sigue en la cola de Salesforce o ejecutándose.                                                                                                               | No lanzar otro. Consultarlo con `sf project deploy report --job-id <id> --target-org biblioteca`. |
| `MUTATION STOPPED: the control … is not green`                                    | Los tests fallan sin ningún mutante encendido.                                                                                                               | Arreglar primero los tests o el código: hasta entonces el resultado no vale.                      |
| `MUTATION STOPPED: deploy … was launched with other mutants`                      | Hay un despliegue sin terminar de otra lista de mutantes o de otro código.                                                                                   | Esperar a que acabe, o cancelarlo y borrar `.mutation/job.json`.                                  |
| El push no lanza la suite                                                         | La rama solo lleva `.md`, o husky no está enganchado.                                                                                                        | Mirar si sale el aviso de `.md`. Si no, `git config core.hooksPath`.                              |
| VS Code ofrece instalar la extensión de Python                                    | Ve el `.py` de los hooks.                                                                                                                                    | No instalarla: no hace falta.                                                                     |
| `BLOCKED … touching protected Apex tests through the shell`                       | El comando menciona una palabra acabada en `Test` o `TestDataFactory` (también en un mensaje de commit o en `--class-names`).                                | Es lo esperado. Reescribir el comando sin el nombre, o que lo lance el propietario.               |
| `BLOCKED by .claude/hooks/guard-tests.py`                                         | El agente principal intentó escribir un test, o `test-writer` intentó escribir algo que no es un test.                                                       | Es lo esperado. Los tests van por `test-writer`; la implementación, por el agente principal.      |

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

## Decisiones (11 de diciembre de 2026)

- Los tests de Apex (`*Test.cls`, `TestDataFactory.cls` y sus `-meta.xml`) solo los escribe el subagente `test-writer`, y `test-writer` solo escribe tests. Lo impone `guard-tests.py` (`PreToolUse` sobre `Edit|Write|MultiEdit`), con fallo cerrado.
- `guard-bash.py` bloquea además cualquier comando de shell que mencione un nombre de test, para que no se puedan tocar por la shell.

## Decisiones (19 de diciembre de 2026)

- Script nuevo `scripts/gates/run-red.sh`. Ejecuta en la org, con un despliegue en seco, solo las clases de test creadas o cambiadas, o todos los tests locales si cambió `TestDataFactory`. No comprueba la cobertura. Sirve para el rojo de `test-writer` y para el verde de cada tarea. El pre-commit no cambia: sigue ejecutando `run-tests.sh` con la suite completa y la cobertura ≥ 90 % por clase.
- `Bash(scripts/gates/run-red.sh)` en `allow` de `.claude/settings.json`, como los otros gates.
- El agente principal no ejecuta `run-tests.sh` por su cuenta: la suite completa la ejecuta el pre-commit (`CLAUDE.md`, Definition of done).
- La lista `deny` de este documento ahora incluye `Edit(/.claude/settings.json)`, que ya estaba en `settings.json` y faltaba aquí.

## Decisiones (19 de diciembre de 2026, rediseño de `CLAUDE.md`)

- `Bash(scripts/gates/run-tests.sh)` pasa de `allow` a `deny` (con y sin `./`). La regla de que el agente no la ejecuta ya no depende solo de una instrucción; el pre-commit la sigue ejecutando, porque lo lanza husky y no el agente.
- `Edit(/.claude/settings.json)` pasa a `Edit(/.claude/settings*.json)`, para proteger también `settings.local.json`.
- El detalle de los gates y la regla de mantenimiento de este documento se mueven de `CLAUDE.md` a la skill `ejecutar`. `CLAUDE.md` conserva una frase: no saltarse ni editar los gates.

## Decisiones (23 de diciembre de 2026)

- **Motivo:** cada viaje a la org espera en la cola de Salesforce. Una tarea con un cambio mínimo podía tardar una hora, casi toda de espera, porque hacía cuatro viajes: rojo, verde, deploy y suite en el commit.
- La suite completa (`run-tests.sh`) pasa del pre-commit a un `.husky/pre-push` nuevo: una vez por rama, cuando hago push. El commit de cada tarea ya no toca la org.
- Script nuevo `scripts/gates/run-deploy.sh`, en `ask`: junta el verde y el deploy real en un solo viaje. Si falla un test, no se guarda nada.
- `run-red.sh` se queda solo para el rojo.
- Un commit que solo lleva `.md` se salta el guardián y Code Analyzer, y una rama que solo lleva `.md` se salta la suite. Se decide por los ficheros, no por la fase ni por el mensaje.
- Se acepta que un fallo fuera de la tarea se vea en el push y no en su commit.

## Decisiones (23 de diciembre de 2026, deploy solo de la tarea)

- **Motivo:** el primer `run-deploy.sh` real (tarea 01 de `feat/name-normalization`) falló con 23/23 tests en verde. Desplegaba todo `force-app` con `RunSpecifiedTests`, y Salesforce exige entonces un 75 % de cobertura de cada clase del paquete con los tests ejecutados.
- `run-deploy.sh` despliega solo los ficheros de `force-app` creados o cambiados (LWC y Aura como bundle entero), en lugar de todo `force-app`.
- Además de las clases de test cambiadas, pasa el `<Clase>Test` de cada clase o trigger cambiado. `RunLocalTests` solo si cambió `TestDataFactory` o hay Apex sin ningún test que pasar.
- `run-deploy.sh` pasa a ser ejecutable (`100755`).
- La cobertura ≥ 90 % por clase sigue en el pre-push, con la suite completa.

## Decisiones (25 de diciembre de 2026)

- **Motivo:** quitar ruido de la salida de Code Analyzer. Ajuste hecho por el propietario durante la tarea 05 de `feat/name-normalization`.
- `code-analyzer.yml` carga un conjunto de reglas propio para el motor pmd (`engines.pmd.custom_rulesets`).
- Fichero nuevo `pmd-biblioteca.xml`, en la raíz: la regla `ApexUnitTestClassShouldHaveAsserts` reconoce como aserción los helpers de test cuyo nombre empieza por `assert`.
- El umbral de `run-lint.sh` no cambia (2: bloquean Critical y High), ni la lista de reglas subidas a 2.

## Decisiones (25 de diciembre de 2026, versión de Jest en ESLint)

- **Motivo:** con el primer LWC del proyecto, `run-lint.sh` falló con `UnexpectedEngineError`: `Error while loading rule 'jest/no-deprecated-functions': Unable to detect Jest version`. No era una violación del código, y `jest` estaba instalado.
- **Causa:** Code Analyzer sustituye el `eslint-plugin-jest` del proyecto por el suyo, que es más nuevo. Esa copia está fuera del proyecto y no encuentra su `jest`. Con `npx eslint` no pasa.
- `eslint.config.js` indica la versión en `settings.jest.version`, leída de `jest/package.json` para que siga a la instalada.
- No se desactiva ninguna regla ni cambia el umbral de `run-lint.sh`.

## Decisiones (25 de diciembre de 2026, rama base `develop`)

- **Motivo:** `develop` pasa a ser la rama por defecto en GitHub, y las ramas de trabajo salen de ella.
- `.husky/pre-push` compara con `origin/develop`, y no con `origin/main`, para saber si la rama solo cambia `.md`.
- Si `origin/develop` no existe en local, se lanza la suite, igual que antes.

## Decisiones (27 de diciembre de 2026, mutation testing)

- **Motivo:** la cobertura no dice si un test detecta un fallo. En la prueba sobre `TextNormalizer`, con sus 23 tests en verde, sobrevivieron 7 de 14 mutantes, y tres de los huecos los daba por probados el nombre o el mensaje de un test.
- Script nuevo `scripts/gates/run-mutation.sh`, con su motor `mutation.py`: todos los mutantes en un solo despliegue en seco. En `allow`, porque no guarda nada.
- Subagente nuevo `mutation-tester`: elige los mutantes y entrega el resultado sin opinar. `guard-tests.py` solo le deja escribir `.mutation/mutants.json`.
- Tarea nueva `NN-mutation`, una vez por rama y solo si cambia lógica de Apex, después de `NN-review` para que los mutantes vayan sobre el código definitivo.
- La lista va en `.mutation/` y no en `.git/`, porque Claude Code trata `.git` como carpeta protegida y pediría permiso en cada escritura.
- No bloquea commits ni push: los supervivientes se deciden en el Gate A de la tarea.
