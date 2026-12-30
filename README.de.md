# ns8-calrs

[English](README.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · **Deutsch**

[calrs](https://cal.rs/) als Paket für [NethServer 8](https://github.com/NethServer/ns8-core).
calrs ist eine selbst gehostete, in Rust geschriebene Plattform für die Terminplanung.
Veröffentlichen Sie Ihre Verfügbarkeit, teilen Sie einen Buchungslink und lassen Sie andere
ein Zeitfenster auswählen. calrs liest Ihre eigenen Kalender, um zu wissen, wann Sie belegt
sind, und schreibt die bestätigten Buchungen dorthin zurück.

```mermaid
flowchart LR
    G["Guest<br/>no account"] -- "https://host/u/alice/intro<br/>picks a slot" --> T["Traefik :443"]
    H["Host<br/>calrs account"] -- "https://host/dashboard" --> T
    subgraph NS8["NS8 node"]
        T --> C["calrs-app<br/>SQLite in calrs-data"]
        C -- "booking mails" --> S["cluster smarthost"]
    end
    C -- "CalDAV: read busy times,<br/>write bookings" --> D["Your calendar server<br/>Nextcloud, SOGo, Fastmail..."]
```

Das Modul führt einen Container in einem rootless Pod aus, mit einer SQLite-Datenbank im
Volume `calrs-data`. Traefik veröffentlicht es über HTTPS unter einem eigenen Hostnamen.

calrs vergibt die Administratorrolle an das erste Konto, das sich registriert. Das Modul lässt
diese Tür nie offen: Es schließt die offene Registrierung und legt den Administrator an, bevor
calrs startet.

## Dokumentation

- [Administratorhandbuch](docs/de/admin-guide.md): für den NS8-Administrator. Installation,
  Einstellungen, Administratorkonto, Benutzerkonten, private CalDAV-Hosts, E-Mail, Backup,
  Fehlerbehebung.
- [Benutzerhandbuch](docs/de/user-guide.md): für die Gastgeber, die ihre Verfügbarkeit
  veröffentlichen, und die Gäste, die buchen. Anmelden, einen Kalender verbinden, eine
  Terminart anlegen, den Link teilen, ein Zeitfenster buchen.
- [Architektur](docs/de/architecture.md): Container, Netzwerk, Umgebung, Anlegen des
  Administrators, Ermittlung der Mail-Einstellungen, Backup und Aktionen.

## Schnellstart

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

Die Ausgabe des Befehls liefert den Namen der Instanz, zum Beispiel `calrs1`. Füllen Sie dann
die Seite Einstellungen aus, oder:

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "lets_encrypt": false, "admin_email": "admin@example.org", "admin_name": "Administrator", "admin_password": "Choose,a-strong1"}'
```

Let's Encrypt benötigt für `host` einen gültigen öffentlichen Domainnamen, der auf den Knoten
zeigt. Setzen Sie `lets_encrypt` nur dann auf `true`, sonst schlägt die Zertifikatsanforderung
fehl.

Öffnen Sie `https://calrs.example.org/` und melden Sie sich mit der E-Mail-Adresse und dem
Passwort des Administrators an. Richten Sie den Smarthost des Clusters ein, sonst versendet
calrs keine E-Mails.

## Bekannte Einschränkungen

- Jedes Speichern der Einstellungen startet calrs neu.
- calrs prüft das Zertifikat des Mail-Relays nur gegen öffentliche Zertifizierungsstellen. Ein
  Relay mit einem selbstsignierten oder privaten Zertifikat funktioniert nur ohne
  Verschlüsselung.
- Neue Benutzer registrieren sich nicht selbst: Der Administrator legt sie an oder öffnet die
  Registrierung in calrs wieder.
- Das Modul setzt nur den Host, den Absender, die privaten CalDAV-Hosts und den ersten
  Administrator. Alles Weitere wird im Administrations-Dashboard von calrs eingestellt.

## Tests

Die Robot-Framework-Tests in [tests/](tests/) laufen in der Reihenfolge der Dateinamen. Sie
installieren und konfigurieren das Modul, prüfen die Ablehnungen von `configure-module`, den
Administrator, die Passwortänderung, die Buchungsseite und den Datenbank-Dump für das Backup.
Dann installieren sie einen Mailserver und verfolgen eine Buchung, bis ihre E-Mails zugestellt
sind. Die letzte Suite entfernt alles, verwenden Sie also einen Wegwerfknoten.

Die CI führt zwei Szenarien in einer virtuellen QEMU-Maschine aus: `install`, und `update` vom
Release der stephdl-Forge auf das zu testende Image. Die UI-Suite erstellt die Screenshots des
Software-Centers. Sie läuft auf Anforderung oder auf einem Renovate-Branch, der `ui/` oder
`build-images.sh` berührt hat.

Um die Tests von Hand auszuführen, installieren Sie einmalig den gemeinsamen Runner:

```sh
curl -o /tmp/run-ns8-tests https://raw.githubusercontent.com/NethServer/ns8-github-actions/v1/scripts/test-module.sh
install -m 0755 -Z /tmp/run-ns8-tests ~/.local/bin
run-ns8-tests <NODE_ADDR> ghcr.io/stephdl/calrs:latest
```

Stellen Sie `RUN_UI_TESTS=true` voran, um die UI-Suite auszuführen. Sie benötigt das
Playwright-Image.

## Übersetzungen

Die Oberfläche ist in Englisch, Französisch, Italienisch, Deutsch, Spanisch, Portugiesisch,
brasilianischem Portugiesisch und Baskisch übersetzt, in `ui/public/i18n/<lang>/translation.json`.
Diese README und die Seiten in `docs/` sind in Französisch, Spanisch, Italienisch und Deutsch
übersetzt, in `README.<lang>.md` und `docs/<lang>/`.
