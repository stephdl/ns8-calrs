# Architecture

[English](../architecture.md) · **Français** · [Español](../es/architecture.md) · [Italiano](../it/architecture.md) · [Deutsch](../de/architecture.md)

Le fonctionnement interne de ns8-calrs. Pour l'utilisation quotidienne du module, voir le
[guide de l'administrateur](admin-guide.md).

## Réseau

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

Le core fournit un port TCP. Le pod publie calrs sur `127.0.0.1` du nœud avec ce port. La route
Traefik redirige HTTP vers HTTPS. calrs fonctionne donc avec `CALRS_BASE_URL=https://<host>`.

Le pod utilise slirp4netns avec `allow_host_loopback`. Dans le pod, `127.0.0.1` est le pod
lui-même, et le nœud est `10.0.2.2`.

## Composants

| Conteneur | Image | Rôle |
| --- | --- | --- |
| `calrs-app` | `ghcr.io/olivierlambert/calrs` | application web, synchronisation CalDAV, emails |

L'image est épinglée dans `build-images.sh`. Renovate la suit.

`calrs.service` crée le pod, puis `calrs-app.service` exécute le conteneur. Avant chaque démarrage,
`discover-smarthost` écrit `state/discovery.env`, puis le conteneur le lit avec `--env-file`. calrs
journalise au niveau `info`.

## Environnement de calrs

| Variable | Définie par | Source |
| --- | --- | --- |
| `CALRS_BASE_URL` | l'unité | `https://` et `TRAEFIK_HOST` |
| `CALRS_SMTP_HOST`, `_PORT`, `_TLS_MODE` | `discover-smarthost` | smarthost du cluster |
| `CALRS_SMTP_USERNAME`, `_PASSWORD` | `discover-smarthost` | smarthost du cluster, quand il a un nom d'utilisateur |
| `CALRS_SMTP_FROM_EMAIL` | `discover-smarthost` | `mail_from`, ou `noreply@<host>` |
| `CALRS_SMTP_FROM_NAME` | `discover-smarthost` | toujours `calrs` |
| `CALRS_ALLOW_PRIVATE_HOSTS` | `discover-smarthost` | `allow_private_hosts`, seulement s'il n'est pas vide |

calrs donne à l'environnement la priorité sur sa base de données, et affiche ces paramètres en
lecture seule dans son tableau de bord d'administration. Le bloc SMTP n'est écrit que lorsque le
smarthost est activé et a un hôte.
`discovery.env` contient le mot de passe du smarthost. La sauvegarde l'exclut donc : il est réécrit
à chaque démarrage.

L'événement `smarthost-changed` redémarre le pod. calrs lit ainsi les nouveaux paramètres.

## Création de l'administrateur

`configure-module/70create_admin` s'exécute avant que `80start_services` redémarre calrs. Lors
d'une première configuration, le volume est encore vierge : la ligne de commande de calrs crée
elle-même la base de données.
Le script auxiliaire `bin/create-admin` exécute la ligne de commande de calrs dans un conteneur temporaire
sans réseau, sur le volume `calrs-data`.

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

`calrs user create` et `calrs user set-password` ne lisent le mot de passe que depuis un terminal.
Le script auxiliaire répond donc à travers un pseudo-terminal. Il se termine avec 0 quand il crée
le compte, 3 quand un compte existe déjà, et 2 en cas d'échec. `--check` indique seulement l'état,
avec les mêmes codes.
`--set-password` change le mot de passe d'un compte existant. calrs se termine avec 0 sur un email
inconnu. Le script auxiliaire lit donc son message pour connaître le résultat.

## Sauvegarde et restauration

```mermaid
flowchart LR
    D["module-dump-state"] -- "SQLite online backup,<br/>under podman unshare" --> S["state/calrs-backup.db"]
    S --> R[("Restic backup")]
    V[("volume calrs-data")] --> R
    R -- "restore" --> X["40restore_database:<br/>snapshot replaces calrs.db"]
```

Avant la sauvegarde, `module-dump-state` copie la base de données active avec l'API de sauvegarde à
chaud de SQLite. Il s'exécute sous `podman unshare`, car les fichiers du volume appartiennent à un
sub-uid.
`module-cleanup-state` supprime ensuite l'instantané. La sauvegarde contient l'instantané et le
volume `calrs-data`, qui porte `secret.key`.

À la restauration, `40restore_database` met l'instantané à la place de `calrs.db`, supprime les
fichiers WAL périmés et rend le fichier à l'utilisateur calrs. Il s'exécute dans l'image de calrs,
sans réseau.
Puis `50traefik` exécute `configure-module` avec l'hôte, l'expéditeur et les serveurs privés.

## Mise à jour

`update-module.d/20restart` redémarre le pod avec la nouvelle image.

## Actions

| Action | Effet |
| --- | --- |
| `configure-module` | valide, définit la route et l'environnement, crée l'administrateur ou change son mot de passe, redémarre calrs |
| `get-configuration` | hôte, Let's Encrypt, expéditeur, serveurs privés, email de l'administrateur |
| `clone-module`, `restore-module` | configurent à nouveau avec les paramètres enregistrés, sans identifiants |
| `destroy-module` | aucun traitement propre : le core supprime la route |
