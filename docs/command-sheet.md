# Chuleta de comandos — Biblioteca

Comandos usados en el proyecto, por dónde se ejecutan. Se amplía al cerrar cada punto del roadmap.

## En el Mac (carpeta del proyecto)

| Comando           | Para qué                                                                                             | Punto |
| ----------------- | ---------------------------------------------------------------------------------------------------- | ----- |
| `./init.sh`       | Genera el proyecto dockerizado (stack `salesforce`). Sin `REPO_URL` hasta decidir el token de GitHub | 0.1   |
| `make build`      | Construye la imagen del contenedor. Necesario tras cambiar el Dockerfile                             | 0.1   |
| `make shell`      | Abre una terminal dentro del contenedor como `workshop`                                              | 0.1   |
| `make proxy-logs` | Muestra las peticiones que pasan (o se bloquean) en el proxy Squid                                   | 0.1   |

## VS Code (Mac)

| Acción                                                                           | Para qué                                                                           | Punto |
| -------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------- | ----- |
| `Cmd+Shift+P` → _Dev Containers: Attach to Running Container_ → `/app/workspace` | Trabajar dentro del contenedor desde el editor (perfil "Salesforce")               | 0.1   |
| `Cmd+Shift+P` → _Preferences: File Icon Theme_                                   | Elegir el tema de iconos (p. ej. Material Icon Theme)                              | 0.1   |
| `Cmd+Shift+P` → _SFDX: Create Apex Class_                                        | Crear una clase de Apex con su `-meta.xml` (lo mismo que `sf apex generate class`) | 0.6   |

## Dentro del contenedor (como `workshop`)

### Proyecto y git

| Comando                                               | Para qué                                                                   | Punto |
| ----------------------------------------------------- | -------------------------------------------------------------------------- | ----- |
| `whoami`                                              | Confirmar que eres `workshop`                                              | 0.1   |
| `ls -la /app/workspace`                               | Comprobar que el workspace está vacío antes de generar                     | 0.1   |
| `bash /app/scripts/stacks/salesforce/init-project.sh` | `sf project generate` + `npm install` + `git init` (sin commit)            | 0.1   |
| `git -C <ruta> status`                                | Estado del repo. `-C <ruta>` ejecuta git como si estuvieras en esa carpeta | 0.1   |
| `git commit -am "<mensaje>"`                          | Commitear todos los ficheros ya seguidos que se hayan modificado           | 0.2   |
| `git restore --staged <ruta>`                         | Sacar ficheros de staging sin tocar el disco                               | 0.6   |
| `git config core.hooksPath`                           | Comprobar que husky está enganchado a git (debe devolver `.husky/_`)       | 0.6   |
| `echo "exit: $?"`                                     | Ver el código de salida del último comando (0 = bien, otro = falló)        | 0.6   |

### Orgs y conexión

| Comando                                                                        | Para qué                                                                                                                          | Punto |
| ------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------- | ----- |
| `sf org login web --alias biblioteca --set-default --set-default-dev-hub`      | Autenticar la org. Lanzar desde la terminal de VS Code: VS Code ofrece abrir la URL en el navegador del Mac y reenvía el callback | 0.1   |
| `sf org list`                                                                  | Orgs autenticadas: 🍁 = org por defecto, 🌳 = Dev Hub por defecto                                                                 | 0.1   |
| `sf config list`                                                               | Configuración de `sf` y dónde está guardada (`Local` = este proyecto, `Global` = todo el contenedor)                              | 0.1   |
| `sf data query --query "SELECT Name, OrganizationType FROM Organization"`      | SOQL contra la org; sirve como prueba real de conexión. Añadir `--target-org <alias>` para otra org                               | 0.1   |
| `SFDX_DISABLE_DNS_CHECK=true <comando sf>`                                     | Salta la comprobación DNS de `sf`, que falla en la red aislada. Ya no hace falta: está fijada en el Dockerfile desde 0.1          | 0.1   |
| `sf project retrieve start --metadata <Tipo>:<Nombre> --target-org biblioteca` | Bajar de la org un componente concreto (p. ej. StandardValueSet:LeadSource)                                                       | 0.2   |
| `sf project deploy start --source-dir force-app --target-org biblioteca`       | Subir a la org todo force-app. En la Developer Edition siempre hay que decir qué se sube                                          | 0.2   |
| `sf org list limits --target-org biblioteca`                                   | Límites de la org; las filas `DataStorageMB` y `FileStorageMB` dicen cuánto almacenamiento queda (Max / Remaining, en MB enteros) | 1.2   |

### Datos

| Comando                                      | Para qué                                                                                                                                                                          | Punto |
| -------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| `sf data import tree --files <fichero>.json` | Cargar en la org los datos semilla (el autor VV.AA.). Es una escritura de datos: pide aprobación                                                                                  | 1.5   |
| `node scripts/sample-data.js load`           | Cargar los datos de ejemplo de `data/sample/` en `biblioteca` y guardar sus Ids en `data/sample/loaded-ids.json`. Si ese fichero ya existe, no carga nada                         | 1.13  |
| `node scripts/sample-data.js clean`          | Borrar solo los registros cuyos Ids están en `data/sample/loaded-ids.json`, de los hijos a los padres, y eliminar el fichero. Si se para a medias, se relanza y sigue donde quedó | 1.13  |

### Código

| Comando                                                                                                          | Para qué                                                                                                                                                                         | Punto |
| ---------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| `sf apex generate class --name <Nombre> --output-dir force-app/main/default/classes`                             | Crear una clase de Apex con su `-meta.xml`. Sin él, la clase no se despliega                                                                                                     | 0.6   |
| `sf apex generate class --name <Nombre>Test --template ApexUnitTest --output-dir force-app/main/default/classes` | Crear una clase de test de Apex. Ya no se usa desde el 1.6: los tests los escribe el subagente test-writer con Write, y `guard-bash.py` bloquea los comandos que nombran un test | 0.6   |
| `sf static-resource generate --name <Nombre> --type <mime> --output-dir force-app/main/default/staticresources`  | Crear un static resource con su `-meta.xml` (comando deprecado, aún válido)                                                                                                      | 1.7   |

### Gates y calidad

| Comando                                                                                                                                                | Para qué                                                                                            | Punto |
| ------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------- | ----- |
| `scripts/gates/require-clean-force-app.sh`                                                                                                             | Gate: comprobar que todo `force-app` está en staging                                                | 0.6   |
| `scripts/gates/run-lint.sh`                                                                                                                            | Gate de análisis estático (Code Analyzer)                                                           | 0.6   |
| `scripts/gates/run-tests.sh`                                                                                                                           | Gate de tests: Jest, despliegue en seco con tests de Apex y cobertura ≥ 90 % por clase              | 0.6   |
| `sf plugins install code-analyzer`                                                                                                                     | Instalar Code Analyzer v5 como plugin de `sf`                                                       | 0.6   |
| `sf plugins`                                                                                                                                           | Ver los plugins instalados y su versión                                                             | 0.6   |
| `sf code-analyzer rules [--rule-selector <motor>:<regla>]`                                                                                             | Listar reglas y motores, y comprobar severidades. Varios selectores: repetir el flag, no usar comas | 0.6   |
| `sf code-analyzer run --rule-selector Recommended --target force-app --severity-threshold 2 --view table`                                              | Análisis estático; falla si hay algo Critical o High                                                | 0.6   |
| `sf project deploy start --source-dir force-app --dry-run --test-level RunLocalTests --coverage-formatters json-summary --results-dir <dir> --wait 30` | Compilar y ejecutar los tests de Apex en la org contra el código local, sin guardar nada            | 0.6   |

### Ya no existen

| Comando               | Nota                                                           |
| --------------------- | -------------------------------------------------------------- |
| `sf org login device` | Salesforce retiró el flujo de dispositivo a principios de 2026 |
