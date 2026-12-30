# Architettura

[English](../architecture.md) · [Français](../fr/architecture.md) · [Español](../es/architecture.md) · **Italiano** · [Deutsch](../de/architecture.md)

Come funziona ns8-calrs al suo interno. Per l'uso quotidiano del modulo, vedere la
[guida per l'amministratore](admin-guide.md).

## Rete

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

Il core fornisce una porta TCP. Con essa il pod pubblica calrs su `127.0.0.1` del nodo. La rotta
di Traefik reindirizza HTTP a HTTPS, quindi calrs è eseguito con `CALRS_BASE_URL=https://<host>`.

Il pod usa slirp4netns con `allow_host_loopback`. All'interno del pod, `127.0.0.1` è il pod
stesso, e il nodo è `10.0.2.2`.

## Componenti

| Container | Immagine | Ruolo |
| --- | --- | --- |
| `calrs-app` | `ghcr.io/olivierlambert/calrs` | app web, sincronizzazione CalDAV, email |

L'immagine è fissata in `build-images.sh`. Renovate la segue.

`calrs.service` crea il pod, poi `calrs-app.service` esegue il container. Prima di ogni avvio,
`discover-smarthost` scrive `state/discovery.env`, poi il container lo legge con `--env-file`.
calrs registra i log al livello `info`.

## Ambiente di calrs

| Variabile | Impostata da | Origine |
| --- | --- | --- |
| `CALRS_BASE_URL` | l'unità | `https://` e `TRAEFIK_HOST` |
| `CALRS_SMTP_HOST`, `_PORT`, `_TLS_MODE` | `discover-smarthost` | smarthost del cluster |
| `CALRS_SMTP_USERNAME`, `_PASSWORD` | `discover-smarthost` | smarthost del cluster, quando ha un nome utente |
| `CALRS_SMTP_FROM_EMAIL` | `discover-smarthost` | `mail_from`, oppure `noreply@<host>` |
| `CALRS_SMTP_FROM_NAME` | `discover-smarthost` | sempre `calrs` |
| `CALRS_ALLOW_PRIVATE_HOSTS` | `discover-smarthost` | `allow_private_hosts`, solo quando non è vuoto |

calrs dà la precedenza all'ambiente rispetto al proprio database, e mostra quelle impostazioni in
sola lettura nel pannello di amministrazione. Il blocco SMTP viene scritto solo quando lo
smarthost è attivo e ha un host. `discovery.env` contiene la password dello smarthost, quindi il
backup lo esclude: viene riscritto a ogni avvio.

L'evento `smarthost-changed` riavvia il pod, così calrs legge le nuove impostazioni.

## Creazione dell'amministratore

`configure-module/70create_admin` viene eseguito prima che `80start_services` riavvii calrs. Alla
prima configurazione il volume è ancora vuoto: la riga di comando di calrs crea da sé il
database. L'helper `bin/create-admin` esegue la riga di comando di calrs in un container
temporaneo senza rete, sul volume `calrs-data`.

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

`calrs user create` e `calrs user set-password` leggono la password solo da un terminale, quindi
l'helper risponde tramite uno pseudo terminale. L'helper termina con 0 quando crea l'account, con
3 quando un account esiste già, e con 2 in caso di errore. `--check` si limita a riferire, con
gli stessi codici. `--set-password` cambia la password di un account esistente. calrs termina con
0 per un'email sconosciuta, quindi l'helper legge il suo messaggio per distinguere l'esito.

## Backup e ripristino

```mermaid
flowchart LR
    D["module-dump-state"] -- "SQLite online backup,<br/>under podman unshare" --> S["state/calrs-backup.db"]
    S --> R[("Restic backup")]
    V[("volume calrs-data")] --> R
    R -- "restore" --> X["40restore_database:<br/>snapshot replaces calrs.db"]
```

Prima del backup, `module-dump-state` copia il database in uso con la SQLite online backup API.
Viene eseguito sotto `podman unshare`, perché i file del volume appartengono a un sub-uid.
`module-cleanup-state` elimina poi lo snapshot. Il backup contiene lo snapshot e il volume
`calrs-data`, che include `secret.key`.

Al ripristino, `40restore_database` mette lo snapshot al posto di `calrs.db`, elimina i file WAL
obsoleti e restituisce il file all'utente calrs. Viene eseguito nell'immagine di calrs, senza
rete. Poi `50traefik` esegue `configure-module` con l'host, il mittente e gli host privati.

## Aggiornamento

`update-module.d/20restart` riavvia il pod sulla nuova immagine.

## Azioni

| Azione | Che cosa fa |
| --- | --- |
| `configure-module` | convalida, imposta la rotta e l'ambiente, crea l'amministratore o ne cambia la password, riavvia calrs |
| `get-configuration` | host, Let's Encrypt, mittente, host privati, email dell'amministratore |
| `clone-module`, `restore-module` | riconfigurano con le impostazioni salvate, senza credenziali |
| `destroy-module` | nulla di proprio: il core rimuove la rotta |
