# ns8-calrs

[English](README.md) · [Français](README.fr.md) · **Español** · [Italiano](README.it.md) · [Deutsch](README.de.md)

[calrs](https://cal.rs/) empaquetado para [NethServer 8](https://github.com/NethServer/ns8-core).
calrs es una plataforma autoalojada de planificación de citas escrita en Rust. Publique su
disponibilidad, comparta un enlace de reserva y deje que las personas elijan un hueco. calrs lee
sus propios calendarios para saber cuándo está ocupado, y escribe en ellos las reservas
confirmadas.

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

El módulo ejecuta un contenedor en un pod rootless, con una base de datos SQLite en el volumen
`calrs-data`. Traefik lo publica por HTTPS en su propio nombre de host.

calrs concede el rol de administrador a la primera cuenta que se registra. El módulo nunca deja
esa puerta abierta: cierra el registro abierto y crea el administrador antes de que arranque
calrs.

## Documentación

- [Guía del administrador](docs/es/admin-guide.md): para el administrador de NS8. Instalación,
  ajustes, cuenta de administrador, cuentas de usuario, hosts CalDAV privados, correo, copia de
  seguridad, resolución de problemas.
- [Guía del usuario](docs/es/user-guide.md): para los anfitriones que publican su disponibilidad y
  los invitados que reservan. Iniciar sesión, conectar un calendario, crear un tipo de evento,
  compartir el enlace, reservar un hueco.
- [Arquitectura](docs/es/architecture.md): contenedor, red, entorno, creación del administrador,
  detección del correo, copia de seguridad y acciones.

## Inicio rápido

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

La salida del comando devuelve el nombre de la instancia, por ejemplo `calrs1`. Después, rellene
la página Ajustes, o bien:

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "lets_encrypt": false, "admin_email": "admin@example.org", "admin_name": "Administrator", "admin_password": "Choose,a-strong1"}'
```

Let's Encrypt necesita que `host` sea un nombre de dominio público válido que apunte al nodo.
Ponga `lets_encrypt` a `true` solo en ese caso, o la solicitud del certificado fallará.

Abra `https://calrs.example.org/` e inicie sesión con el correo electrónico y la contraseña del
administrador. Configure el smarthost del clúster, o calrs no enviará ningún correo.

## Limitaciones conocidas

- Cada guardado de los ajustes reinicia calrs.
- calrs comprueba el certificado del relé de correo solo frente a autoridades públicas. Un relé
  con un certificado autofirmado o privado solo funciona sin cifrado.
- Los usuarios nuevos no se registran por sí mismos: el administrador los crea, o vuelve a abrir
  el registro en calrs.
- El módulo solo define el nombre de host, el remitente, los hosts CalDAV privados y el primer
  administrador. El resto se define en el panel de administración de calrs.

## Pruebas

Las pruebas de Robot Framework de [tests/](tests/) se ejecutan en el orden de los nombres de
archivo. Instalan y configuran el módulo, comprueban los rechazos de `configure-module`, el
administrador, el cambio de contraseña, la página de reserva y el volcado de la copia de
seguridad. Después instalan un servidor de correo y siguen una reserva hasta que sus correos se
entregan. La última batería lo elimina todo, así que use un nodo desechable.

La CI ejecuta dos escenarios en una máquina virtual QEMU: `install`, y `update` desde la versión
publicada de la forja stephdl hasta la imagen que se está probando. La batería de pruebas de la
interfaz toma las capturas de pantalla del centro de software. Se ejecuta bajo demanda, o en una
rama de Renovate que haya modificado `ui/` o `build-images.sh`.

Para ejecutar las pruebas a mano, instale una vez el ejecutor compartido:

```sh
curl -o /tmp/run-ns8-tests https://raw.githubusercontent.com/NethServer/ns8-github-actions/v1/scripts/test-module.sh
install -m 0755 -Z /tmp/run-ns8-tests ~/.local/bin
run-ns8-tests <NODE_ADDR> ghcr.io/stephdl/calrs:latest
```

Añada `RUN_UI_TESTS=true` delante para ejecutar la batería de pruebas de la interfaz. Necesita
la imagen de Playwright.

## Traducciones

La interfaz está traducida al inglés, francés, italiano, alemán, español, portugués, portugués
de Brasil y euskera, en `ui/public/i18n/<lang>/translation.json`. Este README y las páginas de
`docs/` están traducidos al francés, español, italiano y alemán, en `README.<lang>.md` y
`docs/<lang>/`.
