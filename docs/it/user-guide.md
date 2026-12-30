# Guida utente

[English](../user-guide.md) · [Français](../fr/user-guide.md) · [Español](../es/user-guide.md) · **Italiano** · [Deutsch](../de/user-guide.md)

Questa guida è per due tipi di persone. Gli **organizzatori** hanno un account calrs: pubblicano
quando sono liberi e condividono un link di prenotazione. Gli **ospiti** non hanno un account:
aprono il link e prenotano un orario. L'amministratore fornisce agli organizzatori l'indirizzo,
come `https://calrs.example.org/`, e il loro account.

I menu riportati sotto provengono dalla documentazione di calrs. Per saperne di più, vedere la
[documentazione di calrs](https://github.com/olivierlambert/calrs/tree/main/docs/src) (in inglese).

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

## Per gli organizzatori

### Accedere

Aprire l'indirizzo e accedere con l'email e la password fornite dall'amministratore. Si arriva
al proprio pannello, in `/dashboard`. Il suo menu porta ai tipi di evento, alle prenotazioni,
alle origini calendario, ai link condivisi, ai team e alle impostazioni.

Aprire per prima cosa **Profilo e impostazioni**. Impostare il nome, il nome utente, il fuso
orario, la lingua e l'orario di lavoro predefinito. Il nome utente fa parte dei propri link. Lì
si può anche attivare l'autenticazione a due fattori.

### Collegare il calendario

calrs legge il calendario per sapere quando si è occupati, e vi scrive ogni prenotazione
confermata.

1. Aprire **Origini calendario**, poi **+ Aggiungi**.
2. Scegliere il provider. calrs compila l'indirizzo per quelli più comuni.
3. Digitare il nome utente e la password del calendario, poi **Aggiungi l'origine calendario**.

calrs prova la connessione prima di salvare. Gli indirizzi dei server più comuni:

| Server | Indirizzo CalDAV |
| --- | --- |
| Nextcloud | `https://cloud.example.com/remote.php/dav` |
| SOGo | `https://mail.example.com/SOGo/dav/` |
| Fastmail | `https://caldav.fastmail.com/dav/calendars/user/you@fastmail.com/` |
| iCloud | `https://caldav.icloud.com/` |

Preferire una password per le app quando il server la offre. Fare clic su **Calendari** in
un'origine per scegliere quali calendari calrs deve leggere. Fare clic su **Sincronizza** per
rileggerli subito.

Se calrs rifiuta l'indirizzo di un server di calendario della propria azienda, questo si trova su
una rete privata. Chiedere all'amministratore di consentirlo.

### Creare un tipo di evento

Un tipo di evento è un genere di incontro che si offre, come una chiamata di 30 minuti.

1. Aprire **Tipi di evento**, poi **+ Nuovo**.
2. Assegnargli un titolo e un identificativo (slug). L'identificativo `intro` produce il link
   `/u/<your user name>/intro`.
3. Impostare la durata, i margini prima e dopo, e il preavviso minimo.
4. Impostare i giorni e gli orari in cui si è disponibili per questo evento. Si parte dall'orario
   di lavoro predefinito.
5. Scegliere il luogo: un link video, un numero di telefono o un indirizzo.
6. In **Calendari**, scegliere quali calendari bloccano gli orari, e quale riceve le
   prenotazioni.

Selezionare **Richiede conferma** per approvare di persona ogni prenotazione. L'ospite attende
allora la risposta, via email.

### Condividere il link

La propria pagina elenca tutti gli incontri pubblici offerti:
`https://calrs.example.org/u/alice`. Ogni incontro ha un proprio link:
`https://calrs.example.org/u/alice/intro`. Inviarlo per email, inserirlo nella firma, o sul
proprio sito web.

### Gestire le prenotazioni

La pagina **Prenotazioni** elenca gli appuntamenti in arrivo. Si può annullare una
prenotazione, indicando un motivo. Entrambe le parti ricevono un'email, e calrs rimuove l'evento
dal calendario. Si può anche spostare una prenotazione a un altro orario.

## Per gli ospiti

Non serve alcun account.

1. Aprire il link inviato dall'organizzatore.
2. Controllare il fuso orario. calrs usa quello del browser, cambiarlo nell'elenco se necessario.
3. Scegliere un giorno, poi un orario libero.
4. Digitare nome ed email, e rispondere alle eventuali domande dell'organizzatore.
5. Confermare.

Si ottiene una pagina di conferma, con un download **Aggiungi al calendario**. Si riceve anche
un'email con un link per annullare o spostare l'incontro. Quando l'organizzatore approva ogni
prenotazione, l'email lo indica, e una seconda email arriva con la risposta.

## Quando non funziona

| Cosa si vede | Cosa fare |
| --- | --- |
| Nessun orario libero | L'organizzatore non ha tempo libero nel periodo, oppure il preavviso minimo nasconde i prossimi giorni. Provare date successive |
| Nessuna email di conferma | Controllare la cartella dello spam. L'email arriva dall'indirizzo mittente del server |
| Un'origine calendario mostra un errore | Controllare il suo indirizzo e la password. Chiedere all'amministratore se si trova sulla rete aziendale |
| Una prenotazione non compare nel calendario | Controllare nel tipo di evento quale calendario riceve le prenotazioni |
