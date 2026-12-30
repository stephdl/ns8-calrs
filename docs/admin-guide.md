# Admin guide

**English** · [Français](fr/admin-guide.md) · [Español](es/admin-guide.md) · [Italiano](it/admin-guide.md) · [Deutsch](de/admin-guide.md)

This guide is for the NS8 administrator who runs the module. The hosts and the guests have their
own [user guide](user-guide.md). How the module works inside is in
[architecture](architecture.md).

The examples use the instance `calrs1`.

## Install

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

The output of the command returns the instance name, for example:

```json
{"module_id": "calrs1", "image_name": "calrs", "image_url": "ghcr.io/stephdl/calrs:latest"}
```

Several instances can run on one node, each with its own host name.

## Pages of the module

**Status** shows the services, the image and the volume, with a button to open calrs.

**Settings** holds the host name, Let's Encrypt, the administrator account, and under Advanced the
sender address and the private CalDAV hosts.

**About** shows the module version and its links.

## Settings

Fill in the Settings page, or run `configure-module`:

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

Read the settings with `api-cli run module/calrs1/get-configuration`. It returns the administrator
email once the module created it, never the password.

### Fields

Only `host` is required by the schema. The others depend on the state of calrs.

- `host`: host name of calrs, with at least one dot. It must not be used by another route of
  Traefik. HTTP is always redirected to HTTPS, and calrs builds its links on
  `https://<host>`.
- `lets_encrypt`: request a Let's Encrypt certificate (true/false). Needs a public name pointing
  to the node.
- `mail_from`: sender address of the booking mails. Empty means `noreply@<host>`.
- `allow_private_hosts`: host names or IP addresses of calendar servers on a private network. See
  [Private CalDAV hosts](#private-caldav-hosts).
- `admin_email`, `admin_name`, `admin_password`: the first administrator. See below.

Every save restarts calrs.

## Administrator account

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

calrs gives the administrator role to the first account that registers. An instance published
with an empty database would belong to whoever gets there first. The module refuses that:

- `admin_email` without `admin_password` fails the input schema.
- While calrs holds no account, both are required.
- `admin_name` is optional for the API: left out, the account takes the email as its name. The
  Settings page asks for it all the same.
- The password needs at least 12 characters, with a lowercase letter, an uppercase letter, a digit
  and a symbol.

With the credentials, the module closes open registration and creates the account, in that order
and before calrs starts. A run that fails halfway leaves nothing to claim, and the next run closes
the door again. The module records `CALRS_ADMIN_EMAIL` only after a real creation. The password is
used once and never stored in the module environment.

Once an account exists, the module never touches registration again. It belongs to the calrs
admin dashboard.

### Lost password

Once the module created the administrator, `admin_password` alone sets a new password on that
account. The Settings page shows it behind **Change administrator password**. It fails when the
account is gone, for example after its email was changed in calrs. Sessions already open stay
valid.

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "admin_password": "New,strong-pass1"}'
```

## User accounts

Registration is closed, so a new user cannot sign up alone. The administrator manages users in the
calrs admin dashboard, at `https://<host>/dashboard/admin`: promote, disable, delete, or
impersonate to help a user.

To create a user, run the calrs command line. It asks for the password:

```sh
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user create --email alice@example.org --name Alice'
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user list'
```

calrs also offers, upstream: registration open again but restricted to your mail domain, and
login through OIDC single sign-on. Both are set in the calrs admin dashboard, under **Sign-in and
security**. See the [calrs authentication guide](https://github.com/olivierlambert/calrs/blob/main/docs/src/authentication.md).
The module does not manage them.

## Private CalDAV hosts

The calendar addresses are typed by the users. So calrs refuses an address whose host name
resolves to a private or reserved IP address: loopback, RFC1918, link-local, ULA. This guards
against server-side request forgery.

A calendar server on your LAN, like an internal Nextcloud or SOGo, is refused by that same check.
List its host name in `allow_private_hosts` to lift the check for that host only. Every other
host is still checked. Matching is exact and case-insensitive: no wildcards, no subdomains. Keep
the list short.

```json
"allow_private_hosts": ["nextcloud.lan", "192.168.1.10"]
```

With a list, the module sets it in the environment of calrs, and the calrs admin dashboard shows
it read-only. With an empty list, the module sets nothing, and the list of the calrs dashboard
applies.

With `ns8-sogo`, also set `dav: true` in its own configuration. The flag drives
`SOGoCalendarDAVAccessEnabled`, and CalDAV is closed while it is false.

## Mail

calrs sends the booking mails through the cluster smarthost. Its settings are not part of
`configure-module`. At each start, the module writes them to calrs. When the cluster smarthost
changes, the module restarts calrs.

With a smarthost, the calrs dashboard shows the SMTP settings read-only. Without one, the module
writes nothing, and calrs uses the SMTP settings of its own admin dashboard, if you set them there.

NS8 `encrypt_smtp` (`none`, `starttls`, `tls`) becomes the encryption of calrs. The NS8
`tls_verify` switch has no calrs counterpart: calrs always checks the certificate of the relay,
against the public authorities built into it, not the trust store of the system. Adding your own
authority to the node changes nothing.

So a relay with a self-signed or private certificate cannot be reached over `starttls` or `tls`.
Two ways out:

- Declare the smarthost with `encrypt_smtp: none` when the relay is your own mail server, on a
  trusted private network. The mail server then carries the mail outward over its own checked
  connection.
- Give the relay a certificate from a public authority, like Let's Encrypt, on the very name calrs
  connects to.

The module warns in the journal when the smarthost combines an encrypted mode with `tls_verify:
false`.

calrs runs in its own network namespace. A smarthost host of `127.0.0.1` points to the calrs pod
itself, not to the node. Give the smarthost the address or name of the mail server.

## Backup, restore, clone and move

The backup holds a consistent snapshot of the database, taken live, and the `calrs-data` volume.
The volume carries `secret.key`, without which the stored calendar and SMTP passwords cannot be
read.

A restore puts the snapshot back in place of the database, then configures the instance again
with its host, sender and private hosts. A clone copies the same settings and the volume.

A restore and a clone turn Let's Encrypt off, because the DNS may still point to the old node.
Turn it on again in Settings when the host name points to the new one.

Clone and restore pass no credentials, and pass the administrator check because the accounts are
already there. The one case that stops is the restore of a backup taken before any account
existed. Then run `configure-module` with `admin_email` and `admin_password`.

## Upgrade

Renovate opens the pull requests for new calrs images. An update restarts calrs on the new image.
Back up the instance before a new major calrs version: calrs advises it, since an older calrs
cannot read a newer database.

## Uninstall

```sh
remove-module --no-preserve calrs1
```

## Troubleshooting

Show the module environment:

```sh
runagent -m calrs1 env
```

Inspect the container:

```sh
runagent -m calrs1 podman ps
runagent -m calrs1 podman exec calrs-app env
```

The module user cannot read the journal, so follow the logs as root. The tag is the instance
name, here `calrs1`:

```sh
journalctl -t calrs1 -f
```

A user cannot add a calendar on the LAN: list its host in `allow_private_hosts`, then save.

No mail arrives: check the cluster smarthost, the warning of the module in the journal, and the
`encrypt_smtp` setting above.
