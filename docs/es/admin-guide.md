# Guía del administrador

[English](../admin-guide.md) · [Français](../fr/admin-guide.md) · **Español** · [Italiano](../it/admin-guide.md) · [Deutsch](../de/admin-guide.md)

Esta guía es para el administrador de NS8 que gestiona el módulo. Los anfitriones y los
invitados tienen su propia [guía del usuario](user-guide.md). El funcionamiento interno del
módulo se describe en [arquitectura](architecture.md).

Los ejemplos usan la instancia `calrs1`.

## Instalación

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

La salida del comando devuelve el nombre de la instancia, por ejemplo:

```json
{"module_id": "calrs1", "image_name": "calrs", "image_url": "ghcr.io/stephdl/calrs:latest"}
```

En un mismo nodo pueden funcionar varias instancias, cada una con su propio nombre de host.

## Páginas del módulo

**Estado** muestra los servicios, la imagen y el volumen, con un botón para abrir calrs.

**Ajustes** contiene el nombre de host, Let's Encrypt, la cuenta de administrador y, en
Avanzado, la dirección del remitente y los hosts CalDAV privados.

**Acerca de** muestra la versión del módulo y sus enlaces.

## Ajustes

Rellene la página Ajustes, o ejecute `configure-module`:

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

Lea los ajustes con `api-cli run module/calrs1/get-configuration`. Devuelve el correo del
administrador una vez que el módulo lo ha creado, nunca la contraseña.

### Campos

El esquema solo exige `host`. Los demás dependen del estado de calrs.

- `host`: nombre de host de calrs, con al menos un punto. No debe estar usado por otra ruta de
  Traefik. HTTP siempre se redirige a HTTPS, y calrs construye sus enlaces sobre
  `https://<host>`.
- `lets_encrypt`: solicitar un certificado Let's Encrypt (true/false). Necesita un nombre
  público que apunte al nodo.
- `mail_from`: dirección del remitente de los correos de reserva. Vacío significa
  `noreply@<host>`.
- `allow_private_hosts`: nombres de host o direcciones IP de servidores de calendario en una red
  privada. Véase [Hosts CalDAV privados](#hosts-caldav-privados).
- `admin_email`, `admin_name`, `admin_password`: el primer administrador. Véase más abajo.

Cada guardado reinicia calrs.

## Cuenta de administrador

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

calrs concede el rol de administrador a la primera cuenta que se registra. Una instancia
publicada con una base de datos vacía pertenecería a quien llegara primero. El módulo lo impide:

- `admin_email` sin `admin_password` no supera el esquema de entrada.
- Mientras calrs no tenga ninguna cuenta, ambos son obligatorios.
- `admin_name` es opcional en la API: si se omite, la cuenta toma el correo como nombre. La
  página Ajustes lo pide de todos modos.
- La contraseña necesita al menos 12 caracteres, con una letra minúscula, una letra mayúscula,
  un dígito y un símbolo.

Con las credenciales, el módulo cierra el registro abierto y crea la cuenta, en ese orden y
antes de que arranque calrs. Una ejecución que falla a medias no deja nada que reclamar, y la
siguiente vuelve a cerrar la puerta. El módulo registra `CALRS_ADMIN_EMAIL` solo después de una
creación real. La contraseña se usa una vez y nunca se guarda en el entorno del módulo.

Una vez que existe una cuenta, el módulo nunca vuelve a tocar el registro. Este pertenece al
panel de administración de calrs.

### Contraseña perdida

Una vez que el módulo ha creado el administrador, `admin_password` por sí solo define una nueva
contraseña para esa cuenta. La página Ajustes lo muestra tras **Cambiar la contraseña del
administrador**. Falla cuando la cuenta ya no existe, por ejemplo después de cambiar su correo
en calrs. Las sesiones ya abiertas siguen siendo válidas.

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "admin_password": "New,strong-pass1"}'
```

## Cuentas de usuario

El registro está cerrado, por lo que un usuario nuevo no puede darse de alta solo. El
administrador gestiona los usuarios en el panel de administración de calrs, en
`https://<host>/dashboard/admin`: ascender, desactivar, eliminar o suplantar a un usuario para
ayudarle.

Para crear un usuario, ejecute la línea de comandos de calrs. Pide la contraseña:

```sh
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user create --email alice@example.org --name Alice'
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user list'
```

El propio calrs ofrece además dos opciones: volver a abrir el registro, pero restringido a su
dominio de correo, y el inicio de sesión único mediante OIDC. Ambas se configuran en el panel
de administración de calrs, en **Acceso y seguridad**. Véase la [guía de autenticación de
calrs](https://github.com/olivierlambert/calrs/blob/main/docs/src/authentication.md) (en
inglés). El módulo no los gestiona.

## Hosts CalDAV privados

Las direcciones de los calendarios las escriben los usuarios. Por eso calrs rechaza una
dirección cuyo nombre de host se resuelve a una dirección IP privada o reservada: loopback,
RFC1918, link-local, ULA. Esto protege contra la falsificación de solicitudes del lado del
servidor.

Un servidor de calendario de su LAN, como un Nextcloud o un SOGo internos, es rechazado por esa
misma comprobación. Incluya su nombre de host en `allow_private_hosts` para levantar la
comprobación solo para ese host. Todos los demás hosts se siguen comprobando. La coincidencia es
exacta y no distingue mayúsculas de minúsculas: sin comodines ni subdominios. Mantenga la lista
corta.

```json
"allow_private_hosts": ["nextcloud.lan", "192.168.1.10"]
```

Con una lista, el módulo la define en el entorno de calrs, y el panel de administración de calrs
la muestra en solo lectura. Con una lista vacía, el módulo no define nada y se aplica la lista
del panel de calrs.

Con `ns8-sogo`, defina además `dav: true` en su propia configuración. Este indicador controla
`SOGoCalendarDAVAccessEnabled`, y CalDAV está cerrado mientras sea false.

## Correo

calrs envía los correos de reserva a través del smarthost del clúster. Sus ajustes no forman
parte de `configure-module`. En cada arranque, el módulo los escribe en calrs. Cuando cambia el
smarthost del clúster, el módulo reinicia calrs.

Con un smarthost, el panel de calrs muestra los ajustes SMTP en solo lectura. Sin él, el módulo
no escribe nada, y calrs usa los ajustes SMTP de su propio panel de administración, si los ha
definido allí.

El valor `encrypt_smtp` de NS8 (`none`, `starttls`, `tls`) pasa a ser el cifrado de calrs. El
interruptor `tls_verify` de NS8 no tiene equivalente en calrs: calrs siempre comprueba el
certificado del relé, frente a las autoridades públicas que lleva integradas, no frente al
almacén de confianza del sistema. Añadir su propia autoridad al nodo no cambia nada.

Por tanto, no se puede llegar a un relé con un certificado autofirmado o privado mediante
`starttls` o `tls`. Hay dos salidas:

- Declare el smarthost con `encrypt_smtp: none` cuando el relé sea su propio servidor de correo,
  en una red privada de confianza. El servidor de correo lleva entonces el correo hacia el
  exterior a través de su propia conexión comprobada.
- Dé al relé un certificado de una autoridad pública, como Let's Encrypt, para el nombre exacto
  al que se conecta calrs.

El módulo muestra una advertencia en el journal cuando el smarthost combina un modo cifrado con
`tls_verify: false`.

calrs se ejecuta en su propio espacio de nombres de red. Un host de smarthost
igual a `127.0.0.1` apunta al propio pod de calrs, no al nodo. Indique en el smarthost la dirección o el
nombre del servidor de correo.

## Copia de seguridad, restauración, clonación y traslado

La copia de seguridad contiene una instantánea coherente de la base de datos, tomada en
caliente, y el volumen `calrs-data`. El volumen incluye `secret.key`, sin el cual no se pueden
leer las contraseñas de calendario y SMTP guardadas.

Una restauración vuelve a poner la instantánea en lugar de la base de datos y después configura
de nuevo la instancia con su nombre de host, su remitente y sus hosts privados. Una clonación
copia los mismos ajustes y el volumen.

Una restauración y una clonación desactivan Let's Encrypt, porque el DNS puede seguir apuntando
al nodo antiguo. Vuelva a activarlo en Ajustes cuando el nombre de host apunte al nuevo.

La clonación y la restauración no transmiten credenciales, y superan la comprobación del
administrador porque las cuentas ya están. El único caso que se detiene es la restauración de
una copia de seguridad hecha antes de que existiera ninguna cuenta. En ese caso, ejecute
`configure-module` con `admin_email` y `admin_password`.

## Actualización

Renovate abre las pull requests para las nuevas imágenes de calrs. Una actualización reinicia
calrs con la nueva imagen. Haga una copia de seguridad de la instancia antes de una nueva
versión mayor de calrs: calrs lo recomienda, ya que un calrs anterior no puede leer una base de
datos más reciente.

## Desinstalación

```sh
remove-module --no-preserve calrs1
```

## Resolución de problemas

Muestre el entorno del módulo:

```sh
runagent -m calrs1 env
```

Inspeccione el contenedor:

```sh
runagent -m calrs1 podman ps
runagent -m calrs1 podman exec calrs-app env
```

El usuario del módulo no puede leer el journal, así que siga los registros como root. La
etiqueta es el nombre de la instancia, aquí `calrs1`:

```sh
journalctl -t calrs1 -f
```

Un usuario no puede añadir un calendario de la LAN: incluya su host en `allow_private_hosts` y
después guarde.

No llega ningún correo: compruebe el smarthost del clúster, la advertencia del módulo en el
journal y el ajuste `encrypt_smtp` descrito más arriba.
