# Guía del usuario

[English](../user-guide.md) · [Français](../fr/user-guide.md) · **Español** · [Italiano](../it/user-guide.md) · [Deutsch](../de/user-guide.md)

Esta guía es para dos tipos de personas. Los **anfitriones** tienen una cuenta de calrs:
publican cuándo están libres y comparten un enlace de reserva. Los **invitados** no tienen
cuenta: abren el enlace y reservan un hueco. Su administrador entrega a los anfitriones la
dirección, como `https://calrs.example.org/`, y su cuenta.

Los menús que se citan aquí proceden de la documentación de calrs. Para más información, véase
la [documentación de calrs](https://github.com/olivierlambert/calrs/tree/main/docs/src) (en
inglés).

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

## Para los anfitriones

### Iniciar sesión

Abra la dirección e inicie sesión con el correo electrónico y la contraseña que le dio su
administrador. Llega a su panel, en `/dashboard`. Su menú enlaza con sus tipos de evento,
reservas, fuentes de calendario, enlaces compartidos, equipos y ajustes.

Abra primero **Perfil y ajustes**. Defina su nombre, su nombre de usuario, su zona horaria, su
idioma y su horario laboral predeterminado. Su nombre de usuario forma parte de sus enlaces.
Allí también puede activar el inicio de sesión en dos pasos.

### Conectar su calendario

calrs lee su calendario para saber cuándo está ocupado, y escribe en él cada reserva confirmada.

1. Abra **Fuentes de calendario** y después **+ Añadir**.
2. Elija su proveedor. calrs rellena la dirección de los más habituales.
3. Escriba su nombre de usuario y su contraseña del calendario y después **Añadir la fuente de
   calendario**.

calrs prueba la conexión antes de guardar. Las direcciones de los servidores habituales:

| Servidor | Dirección CalDAV |
| --- | --- |
| Nextcloud | `https://cloud.example.com/remote.php/dav` |
| SOGo | `https://mail.example.com/SOGo/dav/` |
| Fastmail | `https://caldav.fastmail.com/dav/calendars/user/you@fastmail.com/` |
| iCloud | `https://caldav.icloud.com/` |

Si su servidor lo ofrece, es preferible una contraseña de aplicación. Haga clic en
**Calendarios** en una fuente para elegir qué calendarios lee calrs. Haga clic en
**Sincronizar** para leerlos de nuevo ahora.

Si calrs rechaza la dirección de un servidor de calendario de su empresa, es que está en una red
privada. Pida a su administrador que la autorice.

### Crear un tipo de evento

Un tipo de evento es una clase de reunión que usted ofrece, como una llamada de 30 minutos.

1. Abra **Tipos de evento** y después **+ Nuevo**.
2. Póngale un título y un slug. El slug `intro` da el enlace `/u/<your user name>/intro`.
3. Defina la duración, los márgenes antes y después, y la antelación mínima.
4. Defina los días y las horas en que está libre para él. Parte de su horario laboral
   predeterminado.
5. Elija la ubicación: un enlace de videollamada, un número de teléfono o una dirección.
6. En **Calendarios**, elija qué calendarios bloquean sus huecos y cuál recibe las reservas.

Marque **Requiere confirmación** para aprobar usted cada reserva. El invitado espera entonces su
respuesta, por correo.

### Compartir su enlace

Su página muestra todas las reuniones públicas que ofrece: `https://calrs.example.org/u/alice`.
Cada reunión tiene su propio enlace: `https://calrs.example.org/u/alice/intro`. Envíelo por
correo, póngalo en su firma o en su sitio web.

### Gestionar sus reservas

La página **Reservas** muestra las próximas citas. Puede cancelar una reserva indicando un
motivo. Ambos reciben un correo, y calrs elimina el evento de su calendario. También puede
cambiar una reserva a otra hora.

## Para los invitados

No necesita ninguna cuenta.

1. Abra el enlace que le envió el anfitrión.
2. Compruebe la zona horaria. calrs toma la de su navegador. Cámbiela en la lista si es
   necesario.
3. Elija un día y después un hueco libre.
4. Escriba su nombre y su correo electrónico, y responda a las preguntas del anfitrión, si las
   hay.
5. Confirme.

Obtiene una página de confirmación, con una descarga **Añadir al calendario**. También recibe un
correo con un enlace para cancelar o cambiar la reunión. Cuando el anfitrión aprueba cada
reserva, el correo lo indica, y un segundo correo llega con la respuesta.

## Cuando falla

| Lo que ve | Qué hacer |
| --- | --- |
| Ningún hueco libre | El anfitrión no tiene tiempo libre en ese intervalo, o la antelación mínima oculta los próximos días. Pruebe fechas posteriores |
| No llega el correo de confirmación | Revise su carpeta de correo no deseado. El correo procede de la dirección de remitente del servidor |
| Una fuente de calendario muestra un error | Compruebe su dirección y su contraseña. Pregunte a su administrador si está en la red de la empresa |
| Una reserva no está en su calendario | Compruebe qué calendario recibe las reservas, en el tipo de evento |
