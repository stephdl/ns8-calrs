# Guide de l'utilisateur

[English](../user-guide.md) · **Français** · [Español](../es/user-guide.md) · [Italiano](../it/user-guide.md) · [Deutsch](../de/user-guide.md)

Ce guide s'adresse à deux sortes de personnes. Les **hôtes** ont un compte calrs : ils publient
leurs disponibilités et partagent un lien de réservation. Les **invités** n'ont pas de compte : ils
ouvrent le lien et réservent un créneau. Votre administrateur donne aux hôtes l'adresse, par
exemple `https://calrs.example.org/`, et leur compte.

Les menus ci-dessous viennent de la documentation de calrs. Pour en savoir plus, voir la
[documentation de calrs](https://github.com/olivierlambert/calrs/tree/main/docs/src).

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

## Pour les hôtes

### Se connecter

Ouvrez l'adresse et connectez-vous avec l'email et le mot de passe que votre administrateur vous a
donnés. Vous arrivez sur votre tableau de bord, à `/dashboard`. Son menu mène à vos types
d'événement, réservations, sources d'agenda, liens partagés, équipes et paramètres.

Ouvrez d'abord **Profil et paramètres**. Définissez votre nom, votre nom d'utilisateur, votre
fuseau horaire, votre langue et vos heures de travail par défaut. Votre nom d'utilisateur fait
partie de vos liens. Vous pouvez aussi y activer la connexion à deux facteurs.

### Relier votre agenda

calrs lit votre agenda pour savoir quand vous êtes occupé, et y écrit chaque réservation
confirmée.

1. Ouvrez **Sources d'agenda**, puis **+ Ajouter**.
2. Choisissez votre fournisseur. calrs remplit l'adresse pour les plus courants.
3. Saisissez le nom d'utilisateur et le mot de passe de votre agenda, puis
   **Ajouter la source d'agenda**.

calrs teste la connexion avant d'enregistrer. Les adresses des serveurs courants :

| Serveur | Adresse CalDAV |
| --- | --- |
| Nextcloud | `https://cloud.example.com/remote.php/dav` |
| SOGo | `https://mail.example.com/SOGo/dav/` |
| Fastmail | `https://caldav.fastmail.com/dav/calendars/user/you@fastmail.com/` |
| iCloud | `https://caldav.icloud.com/` |

Préférez un mot de passe d'application quand votre serveur en propose un. Cliquez sur **Agendas**
sur une source pour choisir les agendas que calrs lit. Cliquez sur **Synchroniser** pour les relire
immédiatement.

Si calrs refuse l'adresse d'un serveur d'agenda de votre entreprise, c'est qu'il se trouve sur un
réseau privé. Demandez à votre administrateur de l'autoriser.

### Créer un type d'événement

Un type d'événement est un genre de rendez-vous que vous proposez, comme un appel de 30 minutes.

1. Ouvrez **Types d'événement**, puis **+ Nouveau**.
2. Donnez-lui un titre et un slug. Le slug `intro` donne le lien `/u/<your user name>/intro`.
3. Définissez la durée, les marges avant et après, et le préavis minimum.
4. Définissez les jours et les heures où vous êtes libre pour lui. Au départ, ce sont vos heures de travail
   par défaut.
5. Choisissez le lieu : un lien vidéo, un numéro de téléphone ou une adresse.
6. Sous **Agendas**, choisissez les agendas qui bloquent vos créneaux, et celui qui reçoit les
   réservations.

Cochez **Confirmation requise** pour approuver vous-même chaque réservation. L'invité attend alors
votre réponse, par email.

### Partager votre lien

Votre page liste tous les rendez-vous publics que vous proposez :
`https://calrs.example.org/u/alice`. Chaque rendez-vous a son propre lien :
`https://calrs.example.org/u/alice/intro`. Envoyez-le par email, mettez-le dans votre signature, ou
sur votre site web.

### Gérer vos réservations

La page **Réservations** liste ce qui est à venir. Vous pouvez annuler une réservation, avec un
motif. Vous recevez tous les deux un email, et calrs retire l'événement de votre agenda. Vous
pouvez aussi déplacer une réservation à une autre heure.

## Pour les invités

Vous n'avez besoin d'aucun compte.

1. Ouvrez le lien que l'hôte vous a envoyé.
2. Vérifiez le fuseau horaire. calrs prend celui de votre navigateur. Changez-le dans la liste si
   nécessaire.
3. Choisissez un jour, puis un créneau libre.
4. Saisissez votre nom et votre email, et répondez aux questions que l'hôte pose, s'il y en a.
5. Confirmez.

Vous obtenez une page de confirmation, avec un téléchargement **Ajouter à l'agenda**. Vous recevez
aussi un email avec un lien pour annuler ou déplacer le rendez-vous. Quand l'hôte approuve chaque
réservation, l'email le dit, et un second email arrive avec la réponse.

## En cas d'échec

| Vous constatez | À faire |
| --- | --- |
| Aucun créneau libre | L'hôte n'a pas de temps libre dans la période, ou le préavis minimum masque les prochains jours. Essayez des dates plus tardives |
| Aucun email de confirmation | Vérifiez votre dossier de spam. L'email vient de l'adresse d'expédition du serveur |
| Une source d'agenda affiche une erreur | Vérifiez son adresse et son mot de passe. Demandez à votre administrateur si elle est sur le réseau de l'entreprise |
| Une réservation n'est pas dans votre agenda | Vérifiez quel agenda reçoit les réservations, dans le type d'événement |
