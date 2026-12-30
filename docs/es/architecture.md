# Arquitectura

[English](../architecture.md) · [Français](../fr/architecture.md) · **Español** · [Italiano](../it/architecture.md) · [Deutsch](../de/architecture.md)

Cómo funciona ns8-calrs por dentro. Para el uso diario del módulo, véase la
[guía del administrador](admin-guide.md).

## Red

```mermaid
flowchart LR
    B[Browser]
    CAL["CalDAV servers"]
    subgraph NS8["NS8 node"]
        T["Traefik :443"]
        subgraph Pod["rootless pod calrs, slirp4netns"]
            C["calrs-app :3000"]
        end
        V[("calrs-data<br/>calrs.db, secret.key")]
        C --- V
    end
    SH["smarthost"]
    B -- "https://host/" --> T -- "127.0.0.1:TCP_PORT" --> C
    C -- "CalDAV" --> CAL
    C -- "SMTP" --> SH
```

El core asigna un puerto TCP. El pod publica calrs en `127.0.0.1` del nodo a través de ese puerto. La ruta de
Traefik redirige HTTP a HTTPS, por lo que calrs se ejecuta con `CALRS_BASE_URL=https://<host>`.

El pod usa slirp4netns con `allow_host_loopback`. Dentro del pod, `127.0.0.1` es el propio pod,
y el nodo es `10.0.2.2`.

## Componentes

| Contenedor | Imagen | Función |
| --- | --- | --- |
| `calrs-app` | `ghcr.io/olivierlambert/calrs` | aplicación web, sincronización CalDAV, correos |

La imagen está fijada en `build-images.sh`. Renovate la sigue.

`calrs.service` crea el pod y después `calrs-app.service` ejecuta el contenedor. Antes de cada
arranque, `discover-smarthost` escribe `state/discovery.env`, y el contenedor lo lee con
`--env-file`. calrs escribe sus logs con el nivel `info`.

## Entorno de calrs

| Variable | La define | A partir de |
| --- | --- | --- |
| `CALRS_BASE_URL` | la unidad | `https://` y `TRAEFIK_HOST` |
| `CALRS_SMTP_HOST`, `_PORT`, `_TLS_MODE` | `discover-smarthost` | smarthost del clúster |
| `CALRS_SMTP_USERNAME`, `_PASSWORD` | `discover-smarthost` | smarthost del clúster, cuando tiene un nombre de usuario |
| `CALRS_SMTP_FROM_EMAIL` | `discover-smarthost` | `mail_from`, o `noreply@<host>` |
| `CALRS_SMTP_FROM_NAME` | `discover-smarthost` | siempre `calrs` |
| `CALRS_ALLOW_PRIVATE_HOSTS` | `discover-smarthost` | `allow_private_hosts`, solo cuando no está vacío |

calrs da prioridad al entorno sobre su base de datos, y muestra esos ajustes en solo lectura en
su panel de administración. El bloque SMTP solo se escribe cuando el smarthost está activado y
tiene un nombre de host. `discovery.env` contiene la contraseña del smarthost, por lo que la
copia de seguridad lo excluye: se vuelve a escribir en cada arranque.

El evento `smarthost-changed` reinicia el pod, para que calrs lea los nuevos ajustes.

## Creación del administrador

`configure-module/70create_admin` se ejecuta antes de que `80start_services` reinicie calrs. En
una primera configuración el volumen todavía está sin inicializar: la propia línea de comandos
de calrs crea la base de datos.
El script auxiliar `bin/create-admin` ejecuta la línea de comandos de calrs en un contenedor
temporal sin red, sobre el volumen `calrs-data`.

```mermaid
sequenceDiagram
    participant A as 70create_admin
    participant H as create-admin
    participant C as calrs CLI
    A->>H: email, name, password on stdin
    H->>C: user list
    C-->>H: no account
    H->>C: config auth --registration false
    H->>C: user create --admin, password on a PTY
    C-->>H: created
    H-->>A: exit 0
    A->>A: set CALRS_ADMIN_EMAIL
```

`calrs user create` y `calrs user set-password` solo leen la contraseña desde un terminal, así
que el script auxiliar responde a través de un pseudoterminal. El script termina con 0 cuando
crea la cuenta, con 3 cuando ya existe una cuenta, y con 2 en caso de fallo. `--check` solo
informa, con los mismos códigos.
`--set-password` cambia la contraseña de una cuenta existente. calrs termina con 0 ante un
correo desconocido, así que el script auxiliar lee su mensaje para saber el resultado.

## Copia de seguridad y restauración

```mermaid
flowchart LR
    D["module-dump-state"] -- "SQLite online backup,<br/>under podman unshare" --> S["state/calrs-backup.db"]
    S --> R[("Restic backup")]
    V[("volume calrs-data")] --> R
    R -- "restore" --> X["40restore_database:<br/>snapshot replaces calrs.db"]
```

Antes de la copia de seguridad, `module-dump-state` copia la base de datos en uso con la API de
copia de seguridad en caliente de SQLite. Se ejecuta bajo `podman unshare`, ya que los archivos
del volumen pertenecen a un sub-uid.
`module-cleanup-state` borra después la instantánea. La copia de seguridad contiene la
instantánea y el volumen `calrs-data`, que incluye `secret.key`.

Al restaurar, `40restore_database` pone la instantánea en lugar de `calrs.db`, elimina los
archivos WAL obsoletos y devuelve el archivo al usuario calrs. Se ejecuta en la imagen de calrs,
sin red.
Después, `50traefik` ejecuta `configure-module` con el nombre de host, el remitente y los hosts
privados.

## Actualización

`update-module.d/20restart` reinicia el pod con la nueva imagen.

## Acciones

| Acción | Qué hace |
| --- | --- |
| `configure-module` | valida, define la ruta y el entorno, crea el administrador o cambia su contraseña, reinicia calrs |
| `get-configuration` | nombre de host, Let's Encrypt, remitente, hosts privados, correo del administrador |
| `clone-module`, `restore-module` | configuran de nuevo con los ajustes guardados, sin credenciales |
| `destroy-module` | nada propio: el core elimina la ruta |
