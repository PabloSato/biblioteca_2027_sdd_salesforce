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

| Acción                                                                           | Para qué                                                             | Punto |
| -------------------------------------------------------------------------------- | -------------------------------------------------------------------- | ----- |
| `Cmd+Shift+P` → _Dev Containers: Attach to Running Container_ → `/app/workspace` | Trabajar dentro del contenedor desde el editor (perfil "Salesforce") | 0.1   |
| `Cmd+Shift+P` → _Preferences: File Icon Theme_                                   | Elegir el tema de iconos (p. ej. Material Icon Theme)                | 0.1   |

## Dentro del contenedor (como `workshop`)

### Proyecto y git

| Comando                                               | Para qué                                                                   | Punto |
| ----------------------------------------------------- | -------------------------------------------------------------------------- | ----- |
| `whoami`                                              | Confirmar que eres `workshop`                                              | 0.1   |
| `ls -la /app/workspace`                               | Comprobar que el workspace está vacío antes de generar                     | 0.1   |
| `bash /app/scripts/stacks/salesforce/init-project.sh` | `sf project generate` + `npm install` + `git init` (sin commit)            | 0.1   |
| `git -C <ruta> status`                                | Estado del repo. `-C <ruta>` ejecuta git como si estuvieras en esa carpeta | 0.1   |
| `git commit -am "<mensaje>"`                          | Commitear todos los ficheros ya seguidos que se hayan modificado           | 0.2   |

### Orgs y conexión

| Comando                                                                        | Para qué                                                                                                                          | Punto |
| ------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------- | ----- |
| `sf org login web --alias biblioteca --set-default --set-default-dev-hub`      | Autenticar la org. Lanzar desde la terminal de VS Code: VS Code ofrece abrir la URL en el navegador del Mac y reenvía el callback | 0.1   |
| `sf org list`                                                                  | Orgs autenticadas: 🍁 = org por defecto, 🌳 = Dev Hub por defecto                                                                 | 0.1   |
| `sf config list`                                                               | Configuración de `sf` y dónde está guardada (`Local` = este proyecto, `Global` = todo el contenedor)                              | 0.1   |
| `sf data query --query "SELECT Name, OrganizationType FROM Organization"`      | SOQL contra la org; sirve como prueba real de conexión. Añadir `--target-org <alias>` para otra org                               | 0.1   |
| `SFDX_DISABLE_DNS_CHECK=true <comando sf>`                                     | Salta la comprobación DNS de `sf`, que falla en la red aislada. Pendiente de fijarla en el Dockerfile                             | 0.1   |
| `sf project retrieve start --metadata <Tipo>:<Nombre> --target-org biblioteca` | Bajar de la org un componente concreto (p. ej. StandardValueSet:LeadSource)                                                       | 0.2   |
| `sf project deploy start --source-dir force-app --target-org biblioteca`       | Subir a la org todo force-app. En la Developer Edition siempre hay que decir qué se sube                                          | 0.2   |

### Ya no existen

| Comando               | Nota                                                           |
| --------------------- | -------------------------------------------------------------- |
| `sf org login device` | Salesforce retiró el flujo de dispositivo a principios de 2026 |
