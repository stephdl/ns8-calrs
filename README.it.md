# ns8-calrs

[English](README.md) · [Français](README.fr.md) · [Español](README.es.md) · **Italiano** · [Deutsch](README.de.md)

[calrs](https://cal.rs/) pacchettizzato per [NethServer 8](https://github.com/NethServer/ns8-core).
calrs è una piattaforma di pianificazione self-hosted scritta in Rust. Si pubblica la propria
disponibilità, si condivide un link di prenotazione e si lascia che le persone scelgano un
orario. calrs legge i calendari dell'utente per sapere quando è occupato, e vi scrive le
prenotazioni confermate.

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

Il modulo esegue un solo container in un pod rootless, con un database SQLite nel volume
`calrs-data`. Traefik lo pubblica in HTTPS sul proprio nome host.

calrs assegna il ruolo di amministratore al primo account che si registra. Il modulo non lascia
mai aperta questa porta: chiude la registrazione libera e crea l'amministratore prima che calrs
si avvii.

## Documentazione

- [Guida per l'amministratore](docs/it/admin-guide.md): per l'amministratore NS8. Installazione,
  impostazioni, account amministratore, account utente, host CalDAV privati, email, backup,
  risoluzione dei problemi.
- [Guida utente](docs/it/user-guide.md): per gli organizzatori che pubblicano la propria
  disponibilità, e per gli ospiti che prenotano. Accedere, collegare un calendario, creare un
  tipo di evento, condividere il link, prenotare un orario.
- [Architettura](docs/it/architecture.md): container, rete, ambiente, creazione dell'amministratore,
  rilevamento della posta, backup e azioni.

## Avvio rapido

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

L'output del comando restituisce il nome dell'istanza, per esempio `calrs1`. Compilare poi la
pagina Impostazioni, oppure:

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "lets_encrypt": false, "admin_email": "admin@example.org", "admin_name": "Administrator", "admin_password": "Choose,a-strong1"}'
```

Let's Encrypt richiede per `host` un nome di dominio pubblico valido, che punti al nodo.
Impostare `lets_encrypt` a `true` solo in questo caso, altrimenti la richiesta del certificato
fallisce.

Aprire `https://calrs.example.org/` e accedere con l'email e la password dell'amministratore.
Configurare lo smarthost del cluster, altrimenti calrs non invia alcuna email.

## Limiti noti

- Ogni salvataggio delle impostazioni riavvia calrs.
- calrs verifica il certificato del relay di posta solo rispetto alle autorità pubbliche. Un
  relay con un certificato autofirmato o privato funziona solo senza cifratura.
- I nuovi utenti non si registrano da soli: li crea l'amministratore, oppure riapre la
  registrazione in calrs.
- Il modulo imposta solo l'host, il mittente, gli host CalDAV privati e il primo amministratore.
  Il resto si imposta nel pannello di amministrazione di calrs.

## Test

I test Robot Framework in [tests/](tests/) vengono eseguiti in ordine di nome file. Installano e
configurano il modulo, verificano i rifiuti di `configure-module`, l'amministratore, la modifica
della password, la pagina di prenotazione e il dump del backup. Poi installano un server di posta
e seguono una prenotazione fino alla consegna delle sue email. L'ultima suite rimuove tutto,
quindi usare un nodo usa e getta.

La CI esegue due scenari in una macchina virtuale QEMU: `install`, e `update` dalla release della
forge stephdl all'immagine in prova. La suite dell'interfaccia cattura le schermate per il
software center. Viene eseguita su richiesta, oppure su un branch di Renovate che ha modificato
`ui/` o `build-images.sh`.

Per eseguire i test a mano, installare una volta il runner condiviso:

```sh
curl -o /tmp/run-ns8-tests https://raw.githubusercontent.com/NethServer/ns8-github-actions/v1/scripts/test-module.sh
install -m 0755 -Z /tmp/run-ns8-tests ~/.local/bin
run-ns8-tests <NODE_ADDR> ghcr.io/stephdl/calrs:latest
```

Aggiungere `RUN_UI_TESTS=true` all'inizio per eseguire la suite dell'interfaccia. Richiede
l'immagine di Playwright.

## Traduzioni

L'interfaccia è tradotta in inglese, francese, italiano, tedesco, spagnolo, portoghese,
portoghese brasiliano e basco, in `ui/public/i18n/<lang>/translation.json`. Questo README e le
pagine di `docs/` sono tradotti in francese, spagnolo, italiano e tedesco, in `README.<lang>.md`
e `docs/<lang>/`.
