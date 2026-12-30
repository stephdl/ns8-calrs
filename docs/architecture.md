# Architecture

**English** · [Français](fr/architecture.md) · [Español](es/architecture.md) · [Italiano](it/architecture.md) · [Deutsch](de/architecture.md)

How ns8-calrs works inside. For the daily use of the module, see the
[admin guide](admin-guide.md).

## Network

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

The core gives one TCP port. The pod publishes calrs on `127.0.0.1` of the node with it. The
Traefik route redirects HTTP to HTTPS, so calrs runs with `CALRS_BASE_URL=https://<host>`.

The pod uses slirp4netns with `allow_host_loopback`. Inside the pod, `127.0.0.1` is the pod
itself, and the node is `10.0.2.2`.

## Components

| Container | Image | Role |
| --- | --- | --- |
| `calrs-app` | `ghcr.io/olivierlambert/calrs` | web app, CalDAV sync, mails |

The image is pinned in `build-images.sh`. Renovate follows it.

`calrs.service` creates the pod, then `calrs-app.service` runs the container. Before each start,
`discover-smarthost` writes `state/discovery.env`, then the container reads it with
`--env-file`. calrs logs at `info` level.

## Environment of calrs

| Variable | Set by | From |
| --- | --- | --- |
| `CALRS_BASE_URL` | the unit | `https://` and `TRAEFIK_HOST` |
| `CALRS_SMTP_HOST`, `_PORT`, `_TLS_MODE` | `discover-smarthost` | cluster smarthost |
| `CALRS_SMTP_USERNAME`, `_PASSWORD` | `discover-smarthost` | cluster smarthost, when it has a user name |
| `CALRS_SMTP_FROM_EMAIL` | `discover-smarthost` | `mail_from`, or `noreply@<host>` |
| `CALRS_SMTP_FROM_NAME` | `discover-smarthost` | always `calrs` |
| `CALRS_ALLOW_PRIVATE_HOSTS` | `discover-smarthost` | `allow_private_hosts`, only when not empty |

calrs gives the environment precedence over its database, and shows those settings read-only in
its admin dashboard. The SMTP block is written only when the smarthost is on and has a host.
`discovery.env` holds the smarthost password, so the backup leaves it out: it is written again at
each start.

The `smarthost-changed` event restarts the pod, so calrs reads the new settings.

## Administrator creation

`configure-module/70create_admin` runs before `80start_services` restarts calrs. On a first
configuration the volume is still cold: the calrs command line creates the database itself.
The helper `bin/create-admin` runs the calrs command line in a temporary container with no
network, on the `calrs-data` volume.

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

`calrs user create` and `calrs user set-password` read the password from a terminal only, so the
helper answers through a pseudo terminal. The helper exits 0 when it creates the account, 3 when
an account already exists, and 2 on failure. `--check` only reports, with the same codes.
`--set-password` changes the password of an existing account. calrs exits 0 on an unknown email,
so the helper reads its message to tell the outcome.

## Backup and restore

```mermaid
flowchart LR
    D["module-dump-state"] -- "SQLite online backup,<br/>under podman unshare" --> S["state/calrs-backup.db"]
    S --> R[("Restic backup")]
    V[("volume calrs-data")] --> R
    R -- "restore" --> X["40restore_database:<br/>snapshot replaces calrs.db"]
```

Before the backup, `module-dump-state` copies the live database with the SQLite online backup API.
It runs under `podman unshare`, since the volume files belong to a sub-uid.
`module-cleanup-state` deletes the snapshot after. The backup holds the snapshot and the
`calrs-data` volume, which carries `secret.key`.

On restore, `40restore_database` puts the snapshot in place of `calrs.db`, drops the stale WAL
files, and gives the file back to the calrs user. It runs in the calrs image, with no network.
Then `50traefik` runs `configure-module` with the host, the sender and the private hosts.

## Update

`update-module.d/20restart` restarts the pod on the new image.

## Actions

| Action | Does |
| --- | --- |
| `configure-module` | validates, sets the route and the environment, creates the administrator or changes its password, restarts calrs |
| `get-configuration` | host, Let's Encrypt, sender, private hosts, administrator email |
| `clone-module`, `restore-module` | configure again with the saved settings, no credentials |
| `destroy-module` | nothing of its own: the core removes the route |
