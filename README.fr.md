# ns8-calrs

[English](README.md) · **Français** · [Español](README.es.md) · [Italiano](README.it.md) · [Deutsch](README.de.md)

[calrs](https://cal.rs/) empaqueté pour [NethServer 8](https://github.com/NethServer/ns8-core).
calrs est une plateforme de prise de rendez-vous auto-hébergée, écrite en Rust. Publiez vos
disponibilités, partagez un lien de réservation et laissez les gens choisir un créneau. calrs lit
vos propres agendas pour savoir quand vous êtes occupé, et y écrit les réservations confirmées.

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

Le module exécute un seul conteneur dans un pod rootless, avec une base de données SQLite dans le
volume `calrs-data`. Traefik le publie en HTTPS sur son propre nom d'hôte.

calrs donne le rôle d'administrateur au premier compte qui s'inscrit. Le module ne laisse jamais
cette porte ouverte : il ferme les inscriptions libres et crée l'administrateur avant le démarrage
de calrs.

## Documentation

- [Guide de l'administrateur](docs/fr/admin-guide.md) : pour l'administrateur NS8. Installation,
  paramètres, compte administrateur, comptes utilisateurs, serveurs CalDAV privés, email,
  sauvegarde, dépannage.
- [Guide de l'utilisateur](docs/fr/user-guide.md) : pour les hôtes qui publient leurs disponibilités,
  et les invités qui réservent. Se connecter, relier un agenda, créer un type d'événement,
  partager le lien, réserver un créneau.
- [Architecture](docs/fr/architecture.md) : conteneur, réseau, environnement, création de
  l'administrateur, découverte de l'email, sauvegarde et actions.

## Démarrage rapide

```sh
add-module ghcr.io/stephdl/calrs:latest 1
```

La commande renvoie le nom de l'instance, par exemple `calrs1`. Remplissez ensuite la page
Paramètres, ou exécutez :

```sh
api-cli run module/calrs1/configure-module --data '{"host": "calrs.example.org", "lets_encrypt": false, "admin_email": "admin@example.org", "admin_name": "Administrator", "admin_password": "Choose,a-strong1"}'
```

Let's Encrypt exige pour `host` un nom de domaine public valide, qui pointe vers le nœud. Ne
mettez `lets_encrypt` à `true` que dans ce cas, sinon la demande de certificat échoue.

Ouvrez `https://calrs.example.org/` et connectez-vous avec l'email et le mot de passe de
l'administrateur. Configurez le smarthost du cluster, sinon calrs n'envoie aucun email.

## Limites connues

- Chaque enregistrement des paramètres redémarre calrs.
- calrs vérifie le certificat du relais de messagerie uniquement par rapport aux autorités
  publiques. Un relais avec un certificat auto-signé ou privé ne fonctionne que sans chiffrement.
- Les nouveaux utilisateurs ne s'inscrivent pas eux-mêmes : l'administrateur les crée, ou rouvre
  les inscriptions dans calrs.
- Le module ne définit que l'hôte, l'expéditeur, les serveurs CalDAV privés et le premier
  administrateur. Le reste se règle dans le tableau de bord d'administration de calrs.

## Tests

Les tests Robot Framework de [tests/](tests/) s'exécutent dans l'ordre des noms de fichiers. Ils
installent et configurent le module, vérifient les refus de `configure-module`, l'administrateur,
le changement de mot de passe, la page de réservation et l'export de la sauvegarde. Puis ils
installent un serveur de messagerie et suivent une réservation jusqu'à la remise de ses emails. La dernière suite supprime tout. Utilisez donc un nœud jetable.

La CI exécute deux scénarios dans une machine virtuelle QEMU : `install`, et `update` depuis la
version publiée sur la forge stephdl vers l'image testée. La suite UI prend les captures d'écran du
centre logiciel. Elle s'exécute à la demande, ou sur une branche Renovate qui a modifié `ui/` ou
`build-images.sh`.

Pour exécuter les tests à la main, installez une fois le lanceur partagé :

```sh
curl -o /tmp/run-ns8-tests https://raw.githubusercontent.com/NethServer/ns8-github-actions/v1/scripts/test-module.sh
install -m 0755 -Z /tmp/run-ns8-tests ~/.local/bin
run-ns8-tests <NODE_ADDR> ghcr.io/stephdl/calrs:latest
```

Ajoutez `RUN_UI_TESTS=true` devant pour exécuter la suite UI. Elle nécessite l'image Playwright.

## Traductions

L'interface est traduite en anglais, français, italien, allemand, espagnol, portugais, portugais
du Brésil et basque, dans `ui/public/i18n/<lang>/translation.json`. Ce README et les pages de
`docs/` sont traduits en français, espagnol, italien et allemand, dans `README.<lang>.md` et
`docs/<lang>/`.
