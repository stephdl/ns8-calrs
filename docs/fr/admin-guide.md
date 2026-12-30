# Guide de l'administrateur

[English](../admin-guide.md) · **Français** · [Español](../es/admin-guide.md) · [Italiano](../it/admin-guide.md) · [Deutsch](../de/admin-guide.md)

Ce guide s'adresse à l'administrateur NS8 qui exploite le module. Les hôtes et les invités ont leur
propre [guide de l'utilisateur](user-guide.md). Le fonctionnement interne du module est décrit dans
[architecture](architecture.md).

Les exemples utilisent l'instance `calrs1`.

## Installation

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

La commande renvoie le nom de l'instance, par exemple :

```json
{"module_id": "calrs1", "image_name": "calrs", "image_url": "ghcr.io/stephdl/calrs:latest"}
```

Plusieurs instances peuvent fonctionner sur un nœud, chacune avec son propre nom d'hôte.

## Pages du module

**État** affiche les services, l'image et le volume, avec un bouton pour ouvrir calrs.

**Paramètres** contient le nom d'hôte, Let's Encrypt, le compte administrateur, et sous Avancé
l'adresse d'expédition et les serveurs CalDAV privés.

**À propos** affiche la version du module et ses liens.

## Paramètres

Remplissez la page Paramètres, ou exécutez `configure-module` :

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

Lisez les paramètres avec `api-cli run module/calrs1/get-configuration`. La commande renvoie
l'email de l'administrateur une fois que le module l'a créé, jamais le mot de passe.

### Champs

Seul `host` est exigé par le schéma. Les autres dépendent de l'état de calrs.

- `host` : nom d'hôte de calrs, avec au moins un point. Il ne doit pas être utilisé par une autre
  route de Traefik. HTTP est toujours redirigé vers HTTPS, et calrs construit ses liens sur
  `https://<host>`.
- `lets_encrypt` : demander un certificat Let's Encrypt (true/false). Nécessite un nom public qui
  pointe vers le nœud.
- `mail_from` : adresse d'expédition des emails de réservation. Vide signifie `noreply@<host>`.
- `allow_private_hosts` : noms d'hôte ou adresses IP des serveurs d'agenda sur un réseau privé.
  Voir [Serveurs CalDAV privés](#serveurs-caldav-privés).
- `admin_email`, `admin_name`, `admin_password` : le premier administrateur. Voir ci-dessous.

Chaque enregistrement redémarre calrs.

## Compte administrateur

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

calrs donne le rôle d'administrateur au premier compte qui s'inscrit. Une instance publiée avec
une base de données vide appartiendrait au premier arrivé. Le module le refuse :

- `admin_email` sans `admin_password` échoue à la validation du schéma d'entrée.
- Tant que calrs n'a aucun compte, les deux sont obligatoires.
- `admin_name` est facultatif pour l'API : omis, le compte prend l'email comme nom. La page
  Paramètres le demande quand même.
- Le mot de passe doit contenir au moins 12 caractères, avec une lettre minuscule, une lettre
  majuscule, un chiffre et un symbole.

Avec ces identifiants, le module ferme les inscriptions libres et crée le compte, dans cet ordre et
avant le démarrage de calrs. Une exécution qui échoue à mi-chemin ne laisse rien à s'approprier, et
l'exécution suivante referme la porte. Le module n'enregistre `CALRS_ADMIN_EMAIL` qu'après une
création réelle. Le mot de passe est utilisé une fois et n'est jamais stocké dans l'environnement
du module.

Une fois qu'un compte existe, le module ne touche plus jamais aux inscriptions. Cela relève du
tableau de bord d'administration de calrs.

### Mot de passe perdu

Une fois que le module a créé l'administrateur, `admin_password` seul définit un nouveau mot de
passe sur ce compte. La page Paramètres l'affiche derrière
**Changer le mot de passe de l'administrateur**. L'opération échoue quand le compte n'existe plus,
par exemple après un changement de son email dans calrs. Les sessions déjà ouvertes restent
valides.

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "admin_password": "New,strong-pass1"}'
```

## Comptes utilisateurs

Les inscriptions sont fermées. Un nouvel utilisateur ne peut donc pas s'inscrire seul.
L'administrateur gère les utilisateurs dans le tableau de bord d'administration de calrs, à
l'adresse `https://<host>/dashboard/admin` : promouvoir, désactiver, supprimer, ou se faire passer
pour un utilisateur afin de l'aider.

Pour créer un utilisateur, utilisez la ligne de commande de calrs. Elle demande le mot de passe :

```sh
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user create --email alice@example.org --name Alice'
runagent -m calrs1 bash -c 'podman run --rm -it --volume calrs-data:/var/lib/calrs:z ${CALRS_IMAGE} user list'
```

calrs propose aussi par lui-même, sans le module : la réouverture des inscriptions, mais limitée à
votre domaine de messagerie, et la connexion par authentification unique OIDC. Les deux se règlent
dans le tableau de bord d'administration de calrs, sous **Connexion et sécurité**. Voir le
[guide d'authentification de calrs](https://github.com/olivierlambert/calrs/blob/main/docs/src/authentication.md).
Le module ne les gère pas.

## Serveurs CalDAV privés

Les adresses des agendas sont saisies par les utilisateurs. calrs refuse donc une adresse dont le
nom d'hôte se résout en une adresse IP privée ou réservée : loopback, RFC1918, link-local, ULA.
Cela protège contre la falsification de requête côté serveur.

Un serveur d'agenda sur votre LAN, comme un Nextcloud ou un SOGo interne, est refusé par ce même
contrôle. Indiquez son nom d'hôte dans `allow_private_hosts` pour lever le contrôle pour cet hôte
uniquement. Tous les autres hôtes restent vérifiés. La correspondance est exacte et insensible à la
casse : pas de joker, pas de sous-domaine. Gardez la liste courte.

```json
"allow_private_hosts": ["nextcloud.lan", "192.168.1.10"]
```

Avec une liste, le module la définit dans l'environnement de calrs, et le tableau de bord
d'administration de calrs l'affiche en lecture seule. Avec une liste vide, le module ne définit
rien, et la liste du tableau de bord de calrs s'applique.

Avec `ns8-sogo`, définissez aussi `dav: true` dans sa propre configuration. Cette option pilote
`SOGoCalendarDAVAccessEnabled`, et CalDAV est fermé tant qu'elle vaut false.

## Email

calrs envoie les emails de réservation par le smarthost du cluster. Ses paramètres ne font pas
partie de `configure-module`. À chaque démarrage, le module les écrit dans calrs. Quand le
smarthost du cluster change, le module redémarre calrs.

Avec un smarthost, le tableau de bord de calrs affiche les paramètres SMTP en lecture seule. Sans
smarthost, le module n'écrit rien, et calrs utilise les paramètres SMTP de son propre tableau de
bord d'administration, si vous les y définissez.

Le paramètre NS8 `encrypt_smtp` (`none`, `starttls`, `tls`) devient le chiffrement de calrs.
L'interrupteur NS8 `tls_verify` n'a pas d'équivalent dans calrs : calrs vérifie toujours le
certificat du relais, par rapport aux autorités publiques qu'il intègre, et non au magasin de
confiance du système. Ajouter votre propre autorité au nœud ne change rien.

Un relais avec un certificat auto-signé ou privé ne peut donc pas être joint en `starttls` ou
`tls`. Deux solutions :

- Déclarez le smarthost avec `encrypt_smtp: none` quand le relais est votre propre serveur de
  messagerie, sur un réseau privé de confiance. Le serveur de messagerie achemine ensuite l'email
  vers l'extérieur par sa propre connexion vérifiée.
- Donnez au relais un certificat d'une autorité publique, comme Let's Encrypt, pour le nom exact
  auquel calrs se connecte.

Le module affiche un avertissement dans le journal quand le smarthost combine un mode chiffré avec
`tls_verify: false`.

calrs fonctionne dans son propre espace de noms réseau. Un hôte smarthost `127.0.0.1` désigne le
pod de calrs lui-même, pas le nœud. Donnez au smarthost l'adresse ou le nom du serveur de
messagerie.

## Sauvegarde, restauration, clonage et déplacement

La sauvegarde contient un instantané cohérent de la base de données, pris à chaud, et le volume
`calrs-data`. Le volume porte `secret.key`, sans lequel les mots de passe d'agenda et SMTP
enregistrés ne peuvent pas être lus.

Une restauration remet l'instantané à la place de la base de données, puis configure à nouveau
l'instance avec son hôte, son expéditeur et ses serveurs privés. Un clonage copie les mêmes
paramètres et le volume.

Une restauration et un clonage désactivent Let's Encrypt, parce que le DNS peut encore pointer
vers l'ancien nœud. Réactivez-le dans Paramètres quand le nom d'hôte pointe vers le nouveau.

Le clonage et la restauration ne transmettent aucun identifiant, et passent le contrôle de
l'administrateur car les comptes sont déjà là. Le seul cas qui bloque est la restauration d'une
sauvegarde faite avant qu'un compte existe. Exécutez alors `configure-module` avec `admin_email`
et `admin_password`.

## Mise à niveau

Renovate ouvre les pull requests pour les nouvelles images de calrs. Une mise à jour redémarre
calrs avec la nouvelle image. Sauvegardez l'instance avant une nouvelle version majeure de calrs :
calrs le conseille, car un calrs plus ancien ne peut pas lire une base de données plus récente.

## Désinstallation

```sh
remove-module --no-preserve calrs1
```

## Dépannage

Affichez l'environnement du module :

```sh
runagent -m calrs1 env
```

Inspectez le conteneur :

```sh
runagent -m calrs1 podman ps
runagent -m calrs1 podman exec calrs-app env
```

L'utilisateur du module ne peut pas lire le journal. Suivez donc les logs en tant que root.
L'étiquette est le nom de l'instance, ici `calrs1` :

```sh
journalctl -t calrs1 -f
```

Un utilisateur ne peut pas ajouter un agenda sur le LAN : indiquez son hôte dans
`allow_private_hosts`, puis enregistrez.

Aucun email n'arrive : vérifiez le smarthost du cluster, l'avertissement du module dans le journal,
et le paramètre `encrypt_smtp` ci-dessus.
