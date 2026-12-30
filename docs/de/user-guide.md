# Benutzerhandbuch

[English](../user-guide.md) · [Français](../fr/user-guide.md) · [Español](../es/user-guide.md) · [Italiano](../it/user-guide.md) · **Deutsch**

Dieses Handbuch ist für zwei Arten von Personen. Die **Gastgeber** haben ein calrs-Konto: Sie
veröffentlichen, wann sie frei sind, und teilen einen Buchungslink. Die **Gäste** haben kein
Konto: Sie öffnen den Link und buchen ein Zeitfenster. Ihr Administrator gibt den Gastgebern
die Adresse, zum Beispiel `https://calrs.example.org/`, und ihr Konto.

Die Menüs unten stammen aus der calrs-Dokumentation. Mehr dazu finden Sie in der
[calrs-Dokumentation](https://github.com/olivierlambert/calrs/tree/main/docs/src).

```mermaid
flowchart LR
    subgraph Host["Host, once"]
        A["Connect<br/>a calendar"] --> B["Create an<br/>event type"] --> C["Share<br/>the link"]
    end
    subgraph Guest["Guest, each booking"]
        D["Open the link"] --> E["Pick a slot"] --> F["Name and email"]
    end
    C --> D
    F --> G["Booking written<br/>to the host calendar,<br/>mail to both"]
```

## Für die Gastgeber

### Anmelden

Öffnen Sie die Adresse und melden Sie sich mit der E-Mail-Adresse und dem Passwort an, die Ihr
Administrator Ihnen gegeben hat. Sie landen auf Ihrem Dashboard, unter `/dashboard`. Sein Menü
verweist auf Ihre Terminarten, Buchungen, Kalenderquellen, geteilten Links, Teams und
Einstellungen.

Öffnen Sie zuerst **Profil & Einstellungen**. Legen Sie Ihren Namen, Ihren Benutzernamen, Ihre
Zeitzone, Ihre Sprache und Ihre üblichen Arbeitszeiten fest. Ihr Benutzername ist Teil Ihrer
Links. Dort können Sie auch die Zwei-Faktor-Anmeldung einschalten.

### Ihren Kalender verbinden

calrs liest Ihren Kalender, um zu wissen, wann Sie belegt sind, und schreibt jede bestätigte
Buchung hinein.

1. Öffnen Sie **Kalenderquellen**, dann **+ Hinzufügen**.
2. Wählen Sie Ihren Anbieter. calrs füllt die Adresse für die gängigen aus.
3. Geben Sie Ihren Kalender-Benutzernamen und Ihr Passwort ein, dann **Kalenderquelle
   hinzufügen**.

calrs testet die Verbindung, bevor es speichert. Die Adressen gängiger Server:

| Server | CalDAV-Adresse |
| --- | --- |
| Nextcloud | `https://cloud.example.com/remote.php/dav` |
| SOGo | `https://mail.example.com/SOGo/dav/` |
| Fastmail | `https://caldav.fastmail.com/dav/calendars/user/you@fastmail.com/` |
| iCloud | `https://caldav.icloud.com/` |

Verwenden Sie möglichst ein App-Passwort, wenn Ihr Server eines anbietet. Klicken Sie bei einer
Quelle auf **Kalender**, um zu wählen, welche Kalender calrs liest. Klicken Sie auf
**Synchronisieren**, um sie jetzt erneut zu lesen.

Wenn calrs die Adresse eines Kalenderservers Ihrer Firma ablehnt, liegt er in einem privaten
Netzwerk. Bitten Sie Ihren Administrator, ihn zuzulassen.

### Eine Terminart anlegen

Eine Terminart ist eine Art von Termin, den Sie anbieten, zum Beispiel ein Anruf von 30
Minuten.

1. Öffnen Sie **Terminarten**, dann **+ Neu**.
2. Vergeben Sie einen Titel und einen Slug. Der Slug `intro` ergibt den Link
   `/u/<your user name>/intro`.
3. Legen Sie die Dauer, die Pufferzeiten davor und danach und die Mindestvorlaufzeit fest.
4. Legen Sie die Tage und Stunden fest, in denen Sie dafür frei sind. Ausgangspunkt sind Ihre
   üblichen Arbeitszeiten.
5. Wählen Sie den Ort: einen Videolink, eine Telefonnummer oder eine Adresse.
6. Wählen Sie unter **Kalender**, welche Kalender Ihre Zeitfenster blockieren und welcher die
   Buchungen erhält.

Aktivieren Sie **Bestätigung erforderlich**, um jede Buchung selbst zu genehmigen. Der Gast
wartet dann per E-Mail auf Ihre Antwort.

### Ihren Link teilen

Ihre Seite listet alle öffentlichen Termine auf, die Sie anbieten:
`https://calrs.example.org/u/alice`. Jeder Termin hat einen eigenen Link:
`https://calrs.example.org/u/alice/intro`. Senden Sie ihn per E-Mail, fügen Sie ihn in Ihre
Signatur ein oder setzen Sie ihn auf Ihre Website.

### Ihre Buchungen verwalten

Die Seite **Buchungen** listet auf, was ansteht. Sie können eine Buchung mit Angabe eines
Grundes stornieren. Sie beide erhalten eine E-Mail, und calrs entfernt den Eintrag aus Ihrem
Kalender. Sie können eine Buchung auch auf eine andere Zeit verschieben.

## Für die Gäste

Sie benötigen kein Konto.

1. Öffnen Sie den Link, den Ihnen der Gastgeber geschickt hat.
2. Prüfen Sie die Zeitzone. calrs übernimmt die Ihres Browsers, ändern Sie sie bei Bedarf in
   der Liste.
3. Wählen Sie einen Tag und dann ein freies Zeitfenster.
4. Geben Sie Ihren Namen und Ihre E-Mail-Adresse ein und beantworten Sie gegebenenfalls die
   Fragen des Gastgebers.
5. Bestätigen Sie.

Sie erhalten eine Bestätigungsseite mit einem Download **Zum Kalender hinzufügen**. Außerdem
erhalten Sie eine E-Mail mit einem Link zum Stornieren oder Verschieben des Termins. Wenn der
Gastgeber jede Buchung genehmigt, steht das in der E-Mail, und eine zweite E-Mail bringt die
Antwort.

## Wenn es nicht funktioniert

| Sie sehen | Tun Sie |
| --- | --- |
| Kein freies Zeitfenster | Der Gastgeber hat im Zeitraum keine freie Zeit, oder die Mindestvorlaufzeit blendet die nächsten Tage aus. Versuchen Sie spätere Termine |
| Keine Bestätigungs-E-Mail | Prüfen Sie Ihren Spam-Ordner. Die E-Mail kommt von der Absenderadresse des Servers |
| Eine Kalenderquelle zeigt einen Fehler | Prüfen Sie ihre Adresse und das Passwort. Fragen Sie Ihren Administrator, ob sie im Firmennetzwerk liegt |
| Eine Buchung steht nicht in Ihrem Kalender | Prüfen Sie in der Terminart, welcher Kalender die Buchungen erhält |
