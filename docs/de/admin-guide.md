# Administratorhandbuch

[English](../admin-guide.md) · [Français](../fr/admin-guide.md) · [Español](../es/admin-guide.md) · [Italiano](../it/admin-guide.md) · **Deutsch**

Dieses Handbuch ist für den NS8-Administrator, der das Modul betreibt. Die Gastgeber und die
Gäste haben ihr eigenes [Benutzerhandbuch](user-guide.md). Wie das Modul intern funktioniert,
steht in [Architektur](architecture.md).

Die Beispiele verwenden die Instanz `calrs1`.

## Installation

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

Die Ausgabe des Befehls liefert den Namen der Instanz, zum Beispiel:

```json
{"module_id": "calrs1", "image_name": "calrs", "image_url": "ghcr.io/stephdl/calrs:latest"}
```

Auf einem Knoten können mehrere Instanzen laufen, jede mit eigenem Hostnamen.

## Seiten des Moduls

**Status** zeigt die Dienste, das Abbild und das Volume, mit einer Schaltfläche zum Öffnen von
calrs.

**Einstellungen** enthält den Hostnamen, Let's Encrypt, das Administratorkonto und unter
Erweitert die Absenderadresse und die privaten CalDAV-Hosts.

**Über** zeigt die Version des Moduls und seine Links.

## Einstellungen

Füllen Sie die Seite Einstellungen aus, oder führen Sie `configure-module` aus:

```sh
api-cli run module/calrs1/configure-module --data - <<EOF
{
  "host": "calrs.example.org",
  "lets_encrypt": false,
  "mail_from": "calrs@example.org",
  "allow_private_hosts": ["nextcloud.example.org"],
  "admin_email": "admin@example.org",
  "admin_name": "Administrator",
  "admin_password": "Choose,a-strong1"
}
EOF
```

Lesen Sie die Einstellungen mit `api-cli run module/calrs1/get-configuration`. Der Befehl gibt die
E-Mail-Adresse des Administrators zurück, sobald das Modul ihn angelegt hat, nie das Passwort.

### Felder

Nur `host` wird vom Schema verlangt. Die anderen hängen vom Zustand von calrs ab.

- `host`: Hostname von calrs, mit mindestens einem Punkt. Er darf nicht von einer anderen Route
  von Traefik verwendet werden. HTTP wird immer auf HTTPS umgeleitet, und calrs bildet seine
  Links mit `https://<host>`.
- `lets_encrypt`: ein Let's-Encrypt-Zertifikat anfordern (true/false). Benötigt einen
  öffentlichen Namen, der auf den Knoten zeigt.
- `mail_from`: Absenderadresse der Buchungs-E-Mails. Leer bedeutet `noreply@<host>`.
- `allow_private_hosts`: Hostnamen oder IP-Adressen von Kalenderservern in einem privaten
  Netzwerk. Siehe [Private CalDAV-Hosts](#private-caldav-hosts).
- `admin_email`, `admin_name`, `admin_password`: der erste Administrator. Siehe unten.

Jedes Speichern startet calrs neu.

## Administratorkonto

```mermaid
flowchart TD
    A["configure-module"] --> B{"Administrator<br/>created by the module?"}
    B -- yes --> C{"admin_password<br/>given?"}
    C -- yes --> D["Set the new password"]
    C -- no --> E["Nothing to do"]
    B -- no --> F{"Email and<br/>password given?"}
    F -- yes --> G{"calrs holds<br/>an account?"}
    G -- no --> H["Close registration,<br/>create the administrator"]
    G -- yes --> E
    F -- no --> I{"calrs holds<br/>an account?"}
    I -- yes --> E
    I -- no --> J["Refuse the configuration"]
```

calrs vergibt die Administratorrolle an das erste Konto, das sich registriert. Eine mit einer
leeren Datenbank veröffentlichte Instanz würde demjenigen gehören, der zuerst dort ankommt. Das
Modul verweigert das:

- `admin_email` ohne `admin_password` wird vom Eingabeschema abgelehnt.
- Solange calrs kein Konto enthält, sind beide erforderlich.
- `admin_name` ist für die API optional: Fehlt er, erhält das Konto die E-Mail-Adresse als
  Namen. Die Seite Einstellungen fragt trotzdem danach.
- Das Passwort benötigt mindestens 12 Zeichen, mit einem Kleinbuchstaben, einem
  Großbuchstaben, einer Ziffer und einem Sonderzeichen.

Mit den Zugangsdaten schließt das Modul die offene Registrierung und legt das Konto an, in
dieser Reihenfolge und bevor calrs startet. Ein Durchlauf, der auf halbem Weg fehlschlägt,
hinterlässt nichts, was jemand übernehmen könnte, und der nächste Durchlauf schließt die Tür
erneut. Das
Modul speichert `CALRS_ADMIN_EMAIL` erst nach einer tatsächlichen Anlage. Das Passwort wird
einmal verwendet und nie in der Umgebung des Moduls gespeichert.

Sobald ein Konto existiert, rührt das Modul die Registrierung nie wieder an. Sie gehört zum
Administrations-Dashboard von calrs.

### Verlorenes Passwort

Sobald das Modul den Administrator angelegt hat, setzt `admin_password` allein ein neues
Passwort für dieses Konto. Die Seite Einstellungen zeigt dies hinter
**Administratorpasswort ändern**. Es schlägt fehl, wenn das Konto nicht mehr vorhanden ist, zum
Beispiel nachdem seine E-Mail-Adresse in calrs geändert wurde. Bereits offene Sitzungen bleiben
gültig.

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "admin_password": "New,strong-pass1"}'
```

## Benutzerkonten

Die Registrierung ist geschlossen, ein neuer Benutzer kann sich also nicht allein anmelden. Der
Administrator verwaltet die Benutzer im Administrations-Dashboard von calrs, unter
`https://<host>/dashboard/admin`: befördern, deaktivieren, löschen oder die Identität
übernehmen, um einem Benutzer zu helfen.

Um einen Benutzer anzulegen, führen Sie die Befehlszeile von calrs aus. Sie fragt nach dem
Passwort:

```sh
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user create --email alice@example.org --name Alice'
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user list'
```

calrs selbst bietet außerdem: eine wieder geöffnete, aber auf Ihre Mail-Domäne beschränkte
Registrierung und die Anmeldung über OIDC-Single-Sign-on. Beides wird im
Administrations-Dashboard von calrs eingestellt, unter **Anmeldung und Sicherheit**. Siehe die
[calrs-Anleitung zur Authentifizierung](https://github.com/olivierlambert/calrs/blob/main/docs/src/authentication.md).
Das Modul verwaltet sie nicht.

## Private CalDAV-Hosts

Die Kalenderadressen werden von den Benutzern eingegeben. Deshalb lehnt calrs eine Adresse ab,
deren Hostname zu einer privaten oder reservierten IP-Adresse aufgelöst wird: Loopback,
RFC1918, Link-Local, ULA. Das schützt vor Server-Side Request Forgery.

Ein Kalenderserver in Ihrem LAN, zum Beispiel eine interne Nextcloud oder SOGo, wird von
derselben Prüfung abgelehnt. Tragen Sie seinen Hostnamen in `allow_private_hosts` ein, um die
Prüfung nur für diesen Host aufzuheben. Jeder andere Host wird weiterhin geprüft. Der Abgleich
ist exakt und unterscheidet nicht zwischen Groß- und Kleinschreibung: keine Platzhalter, keine
Subdomains. Halten Sie die Liste kurz.

```json
"allow_private_hosts": ["nextcloud.lan", "192.168.1.10"]
```

Mit einer Liste setzt das Modul sie in der Umgebung von calrs, und das Administrations-Dashboard
von calrs zeigt sie schreibgeschützt an. Mit einer leeren Liste setzt das Modul nichts, und die
Liste des calrs-Dashboards gilt.

Mit `ns8-sogo` setzen Sie außerdem `dav: true` in dessen eigener Konfiguration. Das Flag
steuert `SOGoCalendarDAVAccessEnabled`, und CalDAV ist geschlossen, solange es false ist.

## E-Mail

calrs versendet die Buchungs-E-Mails über den Smarthost des Clusters. Dessen Einstellungen
gehören nicht zu `configure-module`. Bei jedem Start überträgt das Modul sie an calrs. Wenn
sich der Smarthost des Clusters ändert, startet das Modul calrs neu.

Mit einem Smarthost zeigt das calrs-Dashboard die SMTP-Einstellungen schreibgeschützt an. Ohne
einen schreibt das Modul nichts, und calrs verwendet die SMTP-Einstellungen seines eigenen
Administrations-Dashboards, wenn Sie diese dort gesetzt haben.

Die NS8-Einstellung `encrypt_smtp` (`none`, `starttls`, `tls`) wird zur Verschlüsselung von
calrs. Der NS8-Schalter `tls_verify` hat in calrs keine Entsprechung: calrs prüft das
Zertifikat des Relays immer, gegen die in calrs eingebauten öffentlichen
Zertifizierungsstellen, nicht gegen den Vertrauensspeicher des Systems. Eine eigene
Zertifizierungsstelle auf dem Knoten hinzuzufügen ändert nichts.

Ein Relay mit einem selbstsignierten oder privaten Zertifikat kann also nicht über `starttls`
oder `tls` erreicht werden. Zwei Auswege:

- Geben Sie den Smarthost mit `encrypt_smtp: none` an, wenn das Relay Ihr eigener Mailserver in
  einem vertrauenswürdigen privaten Netzwerk ist. Der Mailserver befördert die E-Mail dann über
  seine eigene geprüfte Verbindung nach außen.
- Geben Sie dem Relay ein Zertifikat einer öffentlichen Zertifizierungsstelle, etwa Let's
  Encrypt, auf genau den Namen, mit dem calrs sich verbindet.

Das Modul gibt eine Warnung im Journal aus, wenn der Smarthost einen verschlüsselten Modus mit
`tls_verify: false` kombiniert.

calrs läuft in seinem eigenen Netzwerk-Namespace. Ein Smarthost-Host `127.0.0.1` zeigt auf den
calrs-Pod selbst, nicht auf den Knoten. Geben Sie dem Smarthost die Adresse oder den Namen des
Mailservers.

## Backup, Wiederherstellung, Klonen und Verschieben

Das Backup enthält einen konsistenten, im laufenden Betrieb erstellten Snapshot der Datenbank
und das Volume `calrs-data`. Das Volume enthält `secret.key`, ohne den die gespeicherten
Kalender- und SMTP-Passwörter nicht gelesen werden können.

Eine Wiederherstellung setzt den Snapshot an die Stelle der Datenbank zurück und konfiguriert
die Instanz dann erneut mit ihrem Host, Absender und ihren privaten Hosts. Ein Klon kopiert
dieselben Einstellungen und das Volume.

Eine Wiederherstellung und ein Klon schalten Let's Encrypt aus, weil das DNS noch auf den alten
Knoten zeigen kann. Schalten Sie es in den Einstellungen wieder ein, sobald der Hostname auf den
neuen zeigt.

Klonen und Wiederherstellung übergeben keine Zugangsdaten und bestehen die Administratorprüfung,
weil die Konten bereits vorhanden sind. Der einzige Fall, der abbricht, ist die
Wiederherstellung eines Backups, das erstellt wurde, bevor irgendein Konto existierte. Führen
Sie dann `configure-module` mit `admin_email` und `admin_password` aus.

## Upgrade

Renovate öffnet die Pull Requests für neue calrs-Images. Ein Update startet calrs mit dem neuen
Image neu. Sichern Sie die Instanz vor einer neuen Hauptversion von calrs: calrs rät dazu, da
ein älteres calrs eine neuere Datenbank nicht lesen kann.

## Deinstallation

```sh
remove-module --no-preserve calrs1
```

## Fehlerbehebung

Die Umgebung des Moduls anzeigen:

```sh
runagent -m calrs1 env
```

Den Container untersuchen:

```sh
runagent -m calrs1 podman ps
runagent -m calrs1 podman exec calrs-app env
```

Der Modulbenutzer kann das Journal nicht lesen, verfolgen Sie die Protokolle daher als root.
Das Tag ist der Name der Instanz, hier `calrs1`:

```sh
journalctl -t calrs1 -f
```

Ein Benutzer kann keinen Kalender im LAN hinzufügen: Tragen Sie dessen Host in
`allow_private_hosts` ein und speichern Sie dann.

Es kommt keine E-Mail an: Prüfen Sie den Smarthost des Clusters, die Warnung des Moduls im
Journal und die oben beschriebene Einstellung `encrypt_smtp`.
