# ns8-calrs

**English** · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Deutsch](README.de.md)

[calrs](https://cal.rs/) packaged for [NethServer 8](https://github.com/NethServer/ns8-core).
calrs is a self-hosted scheduling platform written in Rust. Publish your availability, share a
booking link, and let people pick a slot. calrs reads your own calendars to know when you are
busy, and writes the confirmed bookings back to them.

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

The module runs one container in a rootless pod, with a SQLite database in the `calrs-data`
volume. Traefik publishes it over HTTPS on its own host name.

calrs gives the administrator role to the first account that registers. The module never leaves
that door open: it closes open registration and creates the administrator before calrs starts.

## Documentation

- [Admin guide](docs/admin-guide.md): for the NS8 administrator. Install, settings, administrator
  account, user accounts, private CalDAV hosts, mail, backup, troubleshooting.
- [User guide](docs/user-guide.md): for the hosts who publish their availability, and the guests
  who book. Log in, connect a calendar, create an event type, share the link, book a slot.
- [Architecture](docs/architecture.md): container, network, environment, administrator creation,
  mail discovery, backup and actions.

## Quick start

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

The output of the command returns the instance name, for example `calrs1`. Then fill in the
Settings page, or:

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "lets_encrypt": false, "admin_email": "admin@example.org", "admin_name": "Administrator", "admin_password": "Choose,a-strong1"}'
```

Let's Encrypt needs a valid public domain name for `host`, pointing to the node. Set
`lets_encrypt` to `true` only then, or the certificate request fails.

Open `https://calrs.example.org/` and log in with the administrator email and password. Set up
the cluster smarthost, or calrs sends no mail.

## Known limits

- Every save of the settings restarts calrs.
- calrs checks the certificate of the mail relay against public authorities only. A relay with a
  self-signed or private certificate works only without encryption.
- New users do not register by themselves: the administrator creates them, or opens registration
  again in calrs.
- The module sets only the host, the sender, the private CalDAV hosts and the first administrator.
  The rest is set in the calrs admin dashboard.

## Testing

The Robot Framework tests in [tests/](tests/) run in filename order. They install and configure
the module, check the refusals of `configure-module`, the administrator, the password change, the
booking page and the backup dump. Then they install a mail server and follow a booking until its
mails are delivered. The last suite removes everything, so use a throwaway node.

The CI runs two scenarios in a QEMU virtual machine: `install`, and `update` from the release of
the stephdl forge to the image under test. The UI suite takes the screenshots of the software
center. It runs on demand, or on a Renovate branch that touched `ui/` or `build-images.sh`.

To run the tests by hand, install the shared runner once:

```sh
curl -o /tmp/run-ns8-tests https://raw.githubusercontent.com/NethServer/ns8-github-actions/v1/scripts/test-module.sh
install -m 0755 -Z /tmp/run-ns8-tests ~/.local/bin
run-ns8-tests <NODE_ADDR> ghcr.io/stephdl/calrs:latest
```

Add `RUN_UI_TESTS=true` in front to run the UI suite. It needs the Playwright image.

## Translations

The UI is translated in English, French, Italian, German, Spanish, Portuguese, Brazilian
Portuguese and Basque, in `ui/public/i18n/<lang>/translation.json`. This README and the pages
of `docs/` are translated in French, Spanish, Italian and German, in `README.<lang>.md` and
`docs/<lang>/`.
