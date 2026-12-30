# User guide

**English** · [Français](fr/user-guide.md) · [Español](es/user-guide.md) · [Italiano](it/user-guide.md) · [Deutsch](de/user-guide.md)

This guide is for two kinds of people. The **hosts** have a calrs account: they publish when they
are free and share a booking link. The **guests** have no account: they open the link and book a
slot. Your administrator gives the hosts the address, like `https://calrs.example.org/`, and
their account.

The menus below come from the calrs documentation. For more, see the
[calrs documentation](https://github.com/olivierlambert/calrs/tree/main/docs/src).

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

## For the hosts

### Log in

Open the address and log in with the email and password your administrator gave you. You land on
your dashboard, at `/dashboard`. Its menu links to your event types, bookings, calendar sources,
shared links, teams and settings.

Open **Profile and settings** first. Set your name, your user name, your timezone, your language and
your default working hours. Your user name is part of your links. You can also turn on two-factor
login there.

### Connect your calendar

calrs reads your calendar to know when you are busy, and writes each confirmed booking into it.

1. Open **Calendar sources**, then **+ Add**.
2. Pick your provider. calrs fills in the address for the common ones.
3. Type your calendar user name and password, then **Add calendar source**.

calrs tests the connection before it saves. The addresses of common servers:

| Server | CalDAV address |
| --- | --- |
| Nextcloud | `https://cloud.example.com/remote.php/dav` |
| SOGo | `https://mail.example.com/SOGo/dav/` |
| Fastmail | `https://caldav.fastmail.com/dav/calendars/user/you@fastmail.com/` |
| iCloud | `https://caldav.icloud.com/` |

Prefer an app password when your server offers one. Click **Calendars** on a source to choose
which calendars calrs reads. Click **Sync** to read them again now.

If calrs refuses the address of a calendar server of your company, it is on a private network.
Ask your administrator to allow it.

### Create an event type

An event type is a kind of meeting you offer, like a 30 minute call.

1. Open **Event types**, then **+ New**.
2. Give it a title and a slug. The slug `intro` gives the link `/u/<your user name>/intro`.
3. Set the duration, the buffers before and after, and the minimum notice.
4. Set the days and hours you are free for it. It starts from your default working hours.
5. Choose the location: a video link, a phone number or an address.
6. Under **Calendars**, choose which calendars block your slots, and which one receives the
   bookings.

Check **Requires confirmation** to approve each booking yourself. The guest then waits for your
answer, by mail.

### Share your link

Your page lists every public meeting you offer: `https://calrs.example.org/u/alice`. Each meeting
has its own link: `https://calrs.example.org/u/alice/intro`. Send it by mail, put it in your
signature, or on your website.

### Manage your bookings

The **Bookings** page lists what is coming. You can cancel a booking, with a reason. Both of you
get a mail, and calrs removes the event from your calendar. You can also move a booking to another
time.

## For the guests

You need no account.

1. Open the link the host sent you.
2. Check the timezone. calrs takes the one of your browser. Change it in the list if needed.
3. Pick a day, then a free slot.
4. Type your name and email, and answer the questions the host asks, if any.
5. Confirm.

You get a confirmation page, with an **Add to calendar** download. You also get a mail with a link
to cancel or to move the meeting. When the host approves each booking, the mail says so, and a
second mail comes with the answer.

## When it fails

| You see | Do |
| --- | --- |
| No free slot | The host has no free time in the range, or the minimum notice hides the next days. Try later dates |
| No confirmation mail | Check your spam folder. The mail comes from the sender address of the server |
| A calendar source shows an error | Check its address and password. Ask your administrator if it is on the company network |
| A booking is not in your calendar | Check which calendar receives the bookings, in the event type |
