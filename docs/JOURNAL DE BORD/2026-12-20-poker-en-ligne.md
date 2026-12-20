# Journal de bord — Poker en ligne entre amis (`poker.elmzn.be`) — 20 décembre 2026

## Objectif

Héberger *The High Roller*, un Texas Hold'em entre amis (2 à 6 joueurs, jetons fictifs, inscription
sur invitation), dépôt `dexteee-r/poker_online`. Même modèle que les autres sites : un LXC dédié,
NPM devant, déploiement par tirage.

## 1. Ce que le dépôt impose

- **Next.js 16 + serveur Node maison + Socket.io + Prisma 7 + SQLite.** Le serveur est un fichier
  `server/index.ts`, pas `next start` : c'est lui qui porte les WebSockets.
- **Un seul processus.** Les tables vivent en mémoire. Un redémarrage annule les parties en cours
  et rembourse les mises. Pas de mode cluster.
- **HTTPS obligatoire** : le cookie de session est réservé aux pages sécurisées. En HTTP simple la
  connexion échoue sans message d'erreur.
- **`TRUSTED_PROXIES=1`** derrière NPM, sinon tous les joueurs partagent la même limite de
  tentatives de connexion.
- **WebSockets** à laisser passer dans le proxy.
- Le serveur refuse de démarrer en production sans `JWT_SECRET` assez long, ou si un admin a encore
  le mot de passe par défaut de l'ancien seed.

## 2. Ce qui a été monté

- LXC 110 `poker` sur le Beelink : Debian 13, non privilégié, 2 vCPU, 2 Go de RAM (le build Next.js
  en consomme), 1 Go de swap, 10 Go, démarrage automatique. Node 20.19 vient de Debian, assez
  récent pour le projet (≥ 20.9).
- Utilisateur système `poker`, code dans `/opt/poker/app`, base SQLite dans `/var/lib/poker`,
  réglages dans `/etc/poker/poker.env` (lisible par root et le groupe du service seulement).
  Le `JWT_SECRET` est tiré au hasard **sur le serveur**, il n'apparaît dans aucun dépôt.
- Service systemd durci : pas de nouveaux privilèges, `/tmp` privé, système de fichiers en lecture
  seule sauf la base et le cache de build.
- Pare-feu nftables dans le conteneur, calqué sur celui du convertisseur : le port de l'appli est
  réservé au reverse proxy et à la supervision, et le conteneur ne peut ouvrir aucune connexion
  vers le réseau local (IPv4 privé et IPv6 voisin direct). Le DNS reste public.
- Compte admin créé par le seed, mot de passe tiré au hasard et écrit une seule fois dans un
  fichier réservé à root du conteneur, à lire puis à changer (`npm run set-password`).
- Exposition : CNAME OVH vers l'adresse dynamique, hôte NPM avec **Websockets Support**, certificat
  Let's Encrypt, Force SSL, champ Advanced laissé vide (bug NPM déjà documenté).

## 3. Déploiement automatique à chaque push

Le dépôt n'a **pas de CI GitHub**, donc le schéma « on tire seulement si la CI est verte » des
autres sites n'est pas possible. Le script `poker-deploy` (timer d'une minute) fait à la place :

1. `git fetch` ; s'il n'y a rien de nouveau, il s'arrête en silence.
2. Si une partie est en cours (`Game.status = playing`), il attend : un redémarrage la tuerait.
3. Copie de la base (`sqlite3 .backup`), 10 copies gardées.
4. `npm ci`, génération du client Prisma, **tests Vitest** (sur des bases temporaires), build,
   migrations, redémarrage.
5. Contrôle de santé sur `/login` pendant 40 secondes ; sinon retour au commit précédent.

Testé de bout en bout : retour volontaire d'un commit, puis passage du script (2 min 19 s au total,
dont les tests et le build). Le second passage est silencieux. **Non testés** : le refus sur tests
rouges et le retour arrière sur contrôle de santé raté. Limite connue : un retour arrière remet le
code, pas la base ; si une migration a déjà été appliquée, la copie d'avant déploiement sert à
restaurer à la main.

**Mise à jour du soir : la CI existe.** Le projet a reçu un workflow GitHub (lint, tests, build,
types, migrations, démarrage en production). Le script ne déploie donc plus qu'un commit dont tous
les contrôles sont terminés et verts ; en cas de doute (rouge, annulé, en cours, API injoignable)
il n'installe rien. Toujours sans runner : c'est le serveur qui interroge GitHub. Deux détails :
l'API anonyme est limitée à 60 requêtes par heure et par IP (partagée avec les autres sites), donc
le verdict est mémorisé par commit ; un commit refusé n'est plus retenté chaque minute. Les tests
locaux restent : ils avaient déjà refusé un commit (course dans un test, corrigée ensuite) et la
CI tourne sur un autre Node que le serveur.

## 4. Vérifications faites

- 238 tests du projet verts sur le serveur.
- Connexion admin : 401 avec un mauvais mot de passe, 200 avec le bon, cookie `Secure; HttpOnly`.
- Depuis l'extérieur de l'appli (à travers NPM) : HTTPS 200, certificat Let's Encrypt valide,
  HTTP redirigé en HTTPS, poignée de main WebSocket en 101, aucun avertissement de proxy dans les
  journaux.
- Pare-feu : le PC est bloqué sur le port de l'appli, NPM passe, le conteneur n'atteint pas le LAN
  mais joint GitHub.
- **Pas vérifié** : une vraie partie à plusieurs joueurs.

## 5. Pièges rencontrés

1. **`NODE_ENV=production` avant `npm ci`.** Je l'avais mis dans le fichier de réglages chargé avant
   l'installation : npm a sauté les dépendances de développement, dont Tailwind, et le build a
   échoué avec « Cannot find module '@tailwindcss/postcss' ». Le script `start` fixe déjà
   `NODE_ENV` : ne pas le mettre dans le fichier de réglages.
2. **Cache `.next` périmé.** Après le build raté, le second a donné la même erreur alors que le
   module était bien installé. Il faut supprimer `.next` avant de relancer. Le script de
   déploiement le fait à chaque fois.
3. **`apt install nftables` écrase `/etc/nftables.conf`** avec le fichier par défaut (règles
   vides). Les règles semblaient chargées, le port restait ouvert. Réinstaller son fichier **après**
   le paquet, puis tester depuis une machine bloquée.
4. **Hairpin NAT.** Depuis le réseau local, l'adresse publique ne répond pas : les tests HTTPS se
   font en forçant le nom vers le reverse proxy (`curl --resolve nom:443:<IP_NPM>`).
5. **npm 9** (celui de Debian) affiche un avertissement de version pour un paquet. Sans conséquence.

## 6. Reste

- Une vraie partie à deux ou trois, pour valider le temps réel de bout en bout.
- Copie de la base hors du Beelink (aujourd'hui : sauvegarde nocturne locale + sauvegarde
  hebdomadaire Proxmox, donc même disque).
- Pas de sonde de supervision pour ce site (choix du propriétaire).
