# Architektur

[English](../architecture.md) · [Français](../fr/architecture.md) · [Español](../es/architecture.md) · [Italiano](../it/architecture.md) · **Deutsch**

Wie ns8-calrs intern funktioniert. Zur täglichen Nutzung des Moduls siehe das
[Administratorhandbuch](admin-guide.md).

## Netzwerk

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

Der Core vergibt einen TCP-Port. Der Pod veröffentlicht calrs damit auf `127.0.0.1` des
Knotens. Die Traefik-Route leitet HTTP auf HTTPS um, daher läuft calrs mit
`CALRS_BASE_URL=https://<host>`.

Der Pod verwendet slirp4netns mit `allow_host_loopback`. Innerhalb des Pods ist `127.0.0.1` der
Pod selbst, und der Knoten ist `10.0.2.2`.

## Komponenten

| Container | Image | Aufgabe |
| --- | --- | --- |
| `calrs-app` | `ghcr.io/olivierlambert/calrs` | Web-App, CalDAV-Synchronisierung, E-Mails |

Das Image ist in `build-images.sh` festgelegt. Renovate hält es aktuell.

`calrs.service` erstellt den Pod, dann führt `calrs-app.service` den Container aus. Vor jedem
Start schreibt `discover-smarthost` die Datei `state/discovery.env`, dann liest der Container
sie mit `--env-file`. calrs protokolliert auf der Stufe `info`.

## Umgebung von calrs

| Variable | Gesetzt von | Quelle |
| --- | --- | --- |
| `CALRS_BASE_URL` | der Unit | `https://` und `TRAEFIK_HOST` |
| `CALRS_SMTP_HOST`, `_PORT`, `_TLS_MODE` | `discover-smarthost` | Smarthost des Clusters |
| `CALRS_SMTP_USERNAME`, `_PASSWORD` | `discover-smarthost` | Smarthost des Clusters, wenn er einen Benutzernamen hat |
| `CALRS_SMTP_FROM_EMAIL` | `discover-smarthost` | `mail_from`, oder `noreply@<host>` |
| `CALRS_SMTP_FROM_NAME` | `discover-smarthost` | immer `calrs` |
| `CALRS_ALLOW_PRIVATE_HOSTS` | `discover-smarthost` | `allow_private_hosts`, nur wenn nicht leer |

calrs gibt der Umgebung Vorrang vor seiner Datenbank und zeigt diese Einstellungen in seinem
Administrations-Dashboard schreibgeschützt an. Der SMTP-Block wird nur geschrieben, wenn der
Smarthost eingeschaltet ist und einen Host hat. `discovery.env` enthält das Passwort des
Smarthosts, daher lässt das Backup die Datei aus: Sie wird bei jedem Start neu geschrieben.

Das Ereignis `smarthost-changed` startet den Pod neu, damit calrs die neuen Einstellungen
liest.

## Anlegen des Administrators

`configure-module/70create_admin` läuft, bevor `80start_services` calrs neu startet. Bei einer
ersten Konfiguration ist das Volume noch unbenutzt: Die Befehlszeile von calrs erstellt die
Datenbank selbst. Das Hilfsprogramm `bin/create-admin` führt die Befehlszeile von calrs in
einem temporären Container ohne Netzwerk auf dem Volume `calrs-data` aus.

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

`calrs user create` und `calrs user set-password` lesen das Passwort nur von einem Terminal,
daher antwortet das Hilfsprogramm über ein Pseudoterminal. Das Hilfsprogramm endet mit 0, wenn
es das Konto anlegt, mit 3, wenn bereits ein Konto existiert, und mit 2 bei einem Fehler.
`--check` meldet nur, mit denselben Codes. `--set-password` ändert das Passwort eines
vorhandenen Kontos. calrs endet bei einer unbekannten E-Mail-Adresse mit 0, daher liest das
Hilfsprogramm dessen Meldung, um das Ergebnis zu erkennen.

## Backup und Wiederherstellung

```mermaid
flowchart LR
    D["module-dump-state"] -- "SQLite online backup,<br/>under podman unshare" --> S["state/calrs-backup.db"]
    S --> R[("Restic backup")]
    V[("volume calrs-data")] --> R
    R -- "restore" --> X["40restore_database:<br/>snapshot replaces calrs.db"]
```

Vor dem Backup kopiert `module-dump-state` die laufende Datenbank mit der
Online-Backup-API von SQLite. Es läuft unter `podman unshare`, da die Dateien des Volumes einer
Sub-UID gehören. `module-cleanup-state` löscht den Snapshot danach. Das Backup enthält den
Snapshot und das Volume `calrs-data`, das `secret.key` enthält.

Bei der Wiederherstellung setzt `40restore_database` den Snapshot an die Stelle von
`calrs.db`, entfernt die veralteten WAL-Dateien und gibt die Datei an den calrs-Benutzer
zurück. Es läuft im calrs-Image, ohne Netzwerk. Dann führt `50traefik` `configure-module` mit
dem Host, dem Absender und den privaten Hosts aus.

## Update

`update-module.d/20restart` startet den Pod mit dem neuen Image neu.

## Aktionen

| Aktion | Funktion |
| --- | --- |
| `configure-module` | validiert, setzt die Route und die Umgebung, legt den Administrator an oder ändert sein Passwort, startet calrs neu |
| `get-configuration` | Host, Let's Encrypt, Absender, private Hosts, E-Mail-Adresse des Administrators |
| `clone-module`, `restore-module` | erneut mit den gespeicherten Einstellungen konfigurieren, ohne Zugangsdaten |
| `destroy-module` | nichts Eigenes: Der Core entfernt die Route |
