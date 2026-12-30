# Guida per l'amministratore

[English](../admin-guide.md) · [Français](../fr/admin-guide.md) · [Español](../es/admin-guide.md) · **Italiano** · [Deutsch](../de/admin-guide.md)

Questa guida è per l'amministratore NS8 che gestisce il modulo. Gli organizzatori e gli ospiti
hanno una propria [guida utente](user-guide.md). Il funzionamento interno del modulo è descritto
in [architettura](architecture.md).

Gli esempi usano l'istanza `calrs1`.

## Installazione

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

L'output del comando restituisce il nome dell'istanza, per esempio:

```json
{"module_id": "calrs1", "image_name": "calrs", "image_url": "ghcr.io/stephdl/calrs:latest"}
```

Su un nodo possono funzionare più istanze, ciascuna con il proprio nome host.

## Pagine del modulo

**Stato** mostra i servizi, l'immagine e il volume, con un pulsante per aprire calrs.

**Impostazioni** contiene il nome host, Let's Encrypt, l'account amministratore, e in Avanzate
l'indirizzo mittente e gli host CalDAV privati.

**Informazioni** mostra la versione del modulo e i relativi link.

## Impostazioni

Compilare la pagina Impostazioni, oppure eseguire `configure-module`:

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

Leggere le impostazioni con `api-cli run module/calrs1/get-configuration`. Restituisce l'email
dell'amministratore dopo che il modulo lo ha creato, mai la password.

### Campi

Lo schema richiede solo `host`. Gli altri dipendono dallo stato di calrs.

- `host`: nome host di calrs, con almeno un punto. Non deve essere usato da un'altra rotta di
  Traefik. HTTP viene sempre reindirizzato a HTTPS, e calrs costruisce i suoi link su
  `https://<host>`.
- `lets_encrypt`: richiede un certificato Let's Encrypt (true/false). Richiede un nome pubblico
  che punti al nodo.
- `mail_from`: indirizzo mittente delle email di prenotazione. Se vuoto equivale a
  `noreply@<host>`.
- `allow_private_hosts`: nomi host o indirizzi IP di server di calendario su una rete privata.
  Vedere [Host CalDAV privati](#host-caldav-privati).
- `admin_email`, `admin_name`, `admin_password`: il primo amministratore. Vedere sotto.

Ogni salvataggio riavvia calrs.

## Account amministratore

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

calrs assegna il ruolo di amministratore al primo account che si registra. Un'istanza pubblicata
con un database vuoto apparterrebbe a chi arriva per primo. Il modulo lo impedisce:

- `admin_email` senza `admin_password` non supera lo schema di input.
- Finché calrs non ha alcun account, entrambi sono obbligatori.
- `admin_name` è facoltativo per l'API: se omesso, l'account usa l'email come nome. La pagina
  Impostazioni lo chiede comunque.
- La password richiede almeno 12 caratteri, con una lettera minuscola, una maiuscola, una cifra
  e un simbolo.

Con le credenziali, il modulo chiude la registrazione libera e crea l'account, in quest'ordine e
prima che calrs si avvii. Un'esecuzione che fallisce a metà non lascia nulla di cui
impossessarsi, e l'esecuzione successiva chiude di nuovo la porta. Il modulo registra
`CALRS_ADMIN_EMAIL` solo dopo una creazione effettiva. La password viene usata una sola volta e
non viene mai salvata nell'ambiente del modulo.

Una volta che esiste un account, il modulo non tocca più la registrazione. Questa spetta al
pannello di amministrazione di calrs.

### Password persa

Dopo che il modulo ha creato l'amministratore, il solo `admin_password` imposta una nuova
password su quell'account. La pagina Impostazioni lo mostra dietro **Cambia la password
dell'amministratore**. Fallisce quando l'account non esiste più, per esempio dopo che la sua
email è stata modificata in calrs. Le sessioni già aperte restano valide.

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "admin_password": "New,strong-pass1"}'
```

## Account utente

La registrazione è chiusa, quindi un nuovo utente non può iscriversi da solo. L'amministratore
gestisce gli utenti nel pannello di amministrazione di calrs, all'indirizzo
`https://<host>/dashboard/admin`: promuovere, disabilitare, eliminare, oppure impersonare un
utente per aiutarlo.

Per creare un utente, eseguire la riga di comando di calrs. Chiede la password:

```sh
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user create --email alice@example.org --name Alice'
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user list'
```

Il progetto calrs offre inoltre: la registrazione di nuovo aperta ma limitata al proprio dominio
di posta, e l'accesso tramite single sign-on OIDC. Entrambi si impostano nel pannello di
amministrazione di calrs, in **Accesso e sicurezza**. Vedere la
[guida all'autenticazione di calrs](https://github.com/olivierlambert/calrs/blob/main/docs/src/authentication.md) (in inglese).
Il modulo non li gestisce.

## Host CalDAV privati

Gli indirizzi dei calendari vengono digitati dagli utenti. Per questo calrs rifiuta un indirizzo
il cui nome host si risolve in un indirizzo IP privato o riservato: loopback, RFC1918,
link-local, ULA. Questa è una protezione contro il server-side request forgery.

Un server di calendario nella propria LAN, come un Nextcloud o un SOGo interno, viene rifiutato
dallo stesso controllo. Elencare il suo nome host in `allow_private_hosts` per rimuovere il
controllo solo per quell'host. Ogni altro host continua a essere controllato. La corrispondenza è
esatta e non distingue maiuscole e minuscole: nessun carattere jolly, nessun sottodominio.
Mantenere breve l'elenco.

```json
"allow_private_hosts": ["nextcloud.lan", "192.168.1.10"]
```

Con un elenco, il modulo lo imposta nell'ambiente di calrs, e il pannello di amministrazione di
calrs lo mostra in sola lettura. Con un elenco vuoto, il modulo non imposta nulla, e si applica
l'elenco del pannello di calrs.

Con `ns8-sogo`, impostare anche `dav: true` nella sua configurazione. Questo flag controlla
`SOGoCalendarDAVAccessEnabled`, e CalDAV è chiuso finché è false.

## Email

calrs invia le email di prenotazione tramite lo smarthost del cluster. Le sue impostazioni non
fanno parte di `configure-module`. A ogni avvio, il modulo le scrive in calrs. Quando lo
smarthost del cluster cambia, il modulo riavvia calrs.

Con uno smarthost, il pannello di calrs mostra le impostazioni SMTP in sola lettura. Senza, il
modulo non scrive nulla, e calrs usa le impostazioni SMTP del proprio pannello di
amministrazione, se sono state impostate lì.

`encrypt_smtp` di NS8 (`none`, `starttls`, `tls`) diventa la cifratura di calrs. L'interruttore
`tls_verify` di NS8 non ha un corrispettivo in calrs: calrs verifica sempre il certificato del
relay, rispetto alle autorità pubbliche incorporate, non all'archivio di attendibilità del
sistema. Aggiungere la propria autorità al nodo non cambia nulla.

Quindi un relay con un certificato autofirmato o privato non può essere raggiunto tramite
`starttls` o `tls`. Ci sono due soluzioni:

- Dichiarare lo smarthost con `encrypt_smtp: none` quando il relay è il proprio server di posta,
  su una rete privata attendibile. Il server di posta inoltra poi le email verso l'esterno con la
  propria connessione verificata.
- Fornire al relay un certificato di un'autorità pubblica, come Let's Encrypt, proprio sul nome a
  cui calrs si connette.

Il modulo scrive un avviso nel journal quando lo smarthost combina una modalità cifrata con
`tls_verify: false`.

calrs è eseguito in un proprio namespace di rete. Un host smarthost `127.0.0.1` punta al pod di
calrs stesso, non al nodo. Assegnare allo smarthost l'indirizzo o il nome del server di posta.

## Backup, ripristino, clonazione e spostamento

Il backup contiene uno snapshot coerente del database, preso a caldo, e il volume `calrs-data`.
Il volume include `secret.key`, senza il quale le password salvate dei calendari e di SMTP non
possono essere lette.

Un ripristino rimette lo snapshot al posto del database, poi configura di nuovo l'istanza con il
suo host, il mittente e gli host privati. Una clonazione copia le stesse impostazioni e il
volume.

Un ripristino e una clonazione disattivano Let's Encrypt, perché il DNS può puntare ancora al
vecchio nodo. Riattivarlo in Impostazioni quando il nome host punta a quello nuovo.

La clonazione e il ripristino non passano alcuna credenziale, e superano il controllo
dell'amministratore perché gli account esistono già. L'unico caso che si blocca è il ripristino
di un backup fatto prima che esistesse un qualsiasi account. In tal caso eseguire
`configure-module` con `admin_email` e `admin_password`.

## Aggiornamento

Renovate apre le pull request per le nuove immagini di calrs. Un aggiornamento riavvia calrs
sulla nuova immagine. Fare il backup dell'istanza prima di una nuova versione major di calrs: lo
consiglia calrs, perché un calrs più vecchio non può leggere un database più recente.

## Disinstallazione

```sh
remove-module --no-preserve calrs1
```

## Risoluzione dei problemi

Mostrare l'ambiente del modulo:

```sh
runagent -m calrs1 env
```

Ispezionare il container:

```sh
runagent -m calrs1 podman ps
runagent -m calrs1 podman exec calrs-app env
```

L'utente del modulo non può leggere il journal, quindi seguire i log come root. Il tag è il nome
dell'istanza, qui `calrs1`:

```sh
journalctl -t calrs1 -f
```

Un utente non riesce ad aggiungere un calendario sulla LAN: elencare il suo host in
`allow_private_hosts`, poi salvare.

Non arriva nessuna email: controllare lo smarthost del cluster, l'avviso del modulo nel journal e
l'impostazione `encrypt_smtp` descritta sopra.
