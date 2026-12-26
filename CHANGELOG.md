# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [3.15.0] - 2026-12-26

### Panneau web Minecraft et sauvegardes des mondes sur le NAS

#### Added
- Nouveau conteneur LXC `panneau-minecraft` (203) sur `srv2` : page web `mc.intranet.elmzn.be` (LAN/VPN, mot de passe), pilotage du serveur par une cle SSH bridee a une liste fermee de commandes.
- Fonctions : etat, demarrage et arret, mise a jour du mod, sauvegarde et restauration, liste blanche, admins, expulsion, message en jeu, temps par tick, alertes Discord.
- Sauvegarde quotidienne des mondes sur `srv2` (7 gardees), copiee sur le disque 4 To du NAS (14 gardees).
- Tuto `docs/tutos/panneau-minecraft.md` et recherche `docs/materiel-serveur-minecraft-modde.md`.

#### Changed
- Serveur Minecraft : profil actif `fushia` (Forge 1.20.1), profil `demon-slayer` supprime, console reliee au panneau.
- LXC `nomad` (202) : demarrage manuel.

#### Notes
- Non teste : restauration depuis la copie du NAS, actions sur les joueurs en conditions reelles.

---

## [3.14.1] - 2026-12-20

### Poker : deploiement conditionne a la CI GitHub

#### Changed
- `poker-deploy` ne deploie un commit que si **tous les controles de sa CI GitHub sont termines et verts**. Rouge, annule, pas encore termine ou API injoignable : rien n'est deploye (l'API injoignable n'est jamais traitee comme un feu vert). Le depot n'a toujours pas de runner : le serveur interroge GitHub, GitHub ne joint jamais le reseau local.
- Les tests locaux restent en plus (autre version de Node, autre machine : ils ont deja refuse un commit que la CI n'aurait pas vu).
- L'API anonyme de GitHub est limitee a 60 requetes par heure et par adresse IP, partagee avec les autres sites. Le script n'interroge donc l'API que lorsqu'un nouveau commit attend, memorise le verdict (vert, rouge) et ralentit a une requete toutes les 10 minutes si la CI n'arrive jamais.
- Un commit refuse (CI rouge, tests locaux rouges, bascule echouee) n'est plus retente chaque minute : il faut un nouveau commit.

#### Notes
- Teste de bout en bout : verdict vert reel (deploiement complet), commit marque rouge (ignore, rien deploye), verdicts rouge et « sha inconnu » sur de vrais commits. Non teste en conditions reelles : le verdict « pas termine » et l'API injoignable dans le cycle complet.

## [3.14.0] - 2026-12-20

### Poker en ligne entre amis (`poker.elmzn.be`)

#### Added
- Nouveau conteneur LXC `poker` (110) sur le Beelink : Debian 13, non privilegie, 2 vCPU, 2 Go de RAM, 10 Go, demarrage automatique. Il heberge *The High Roller* (depot `dexteee-r/poker_online` : Next.js, Socket.io, Prisma, SQLite), public, inscription sur invitation.
- Service systemd durci (utilisateur systeme dedie, systeme de fichiers en lecture seule sauf la base et le cache de build), secret de session tire au hasard sur le serveur et jamais ecrit dans un depot.
- Pare-feu nftables dans le conteneur : le port de l'appli n'est ouvert qu'au reverse proxy ; aucune connexion sortante vers le reseau local (le DNS reste public).
- Deploiement automatique a chaque push sur `main` (`poker-deploy.timer`, une verification par minute). Le depot n'ayant pas de CI GitHub, le script lance lui-meme les tests avant de basculer. Il saute le redemarrage tant qu'une partie est en cours, sauvegarde la base avant chaque deploiement (10 copies gardees) et revient au commit precedent si le build, les migrations ou le controle de sante echouent.
- Sauvegarde nocturne de la base SQLite (`sqlite3 .backup`, 14 jours). Le conteneur est aussi dans la sauvegarde hebdomadaire Proxmox.
- Exposition : CNAME OVH vers l'adresse dynamique, hote proxy NPM avec **WebSockets actives**, certificat Let's Encrypt, HTTPS force.

#### Notes
- Verifie : 238 tests du projet verts sur le serveur, connexion (401 puis 200), cookie `Secure; HttpOnly`, poignee de main WebSocket en 101 a travers NPM, redirection HTTP vers HTTPS, certificat valide. Non verifie : une vraie partie a plusieurs joueurs ; les chemins d'echec du deploiement (tests rouges, controle de sante) ne sont ecrits que sur le papier.
- Piege 1 : ne jamais mettre `NODE_ENV=production` dans l'environnement charge avant `npm ci`. npm saute alors les dependances de developpement et le build Tailwind echoue (« Cannot find module @tailwindcss/postcss »).
- Piege 2 : apres un build rate, supprimer `.next` avant de relancer, sinon la meme erreur revient.
- Piege 3 : installer le paquet `nftables` ecrase `/etc/nftables.conf` par le fichier par defaut ; remettre ses propres regles apres l'installation.
- Piege 4 : le cookie de session est reserve au HTTPS ; en HTTP simple la connexion echoue sans message.
- Piege 5 : depuis le reseau local, l'adresse publique ne repond pas (hairpin NAT) ; tester avec le nom force vers le reverse proxy.

## [3.13.2] - 2026-12-10

### Copie des sauvegardes du coffre de mots de passe sur le disque 4 To du NAS

#### Added
- 3e copie des sauvegardes du coffre (Vaultwarden) sur le disque de 4 To du NAS ZimaOS. Chaine : le Beelink sauvegarde chaque nuit, `srv2` en tire une copie verifiee (deja en place), puis `srv2` la pousse vers le NAS.
- Dossier d'export NFS dedie, **separe** de celui des photos et ouvert a une seule machine (`srv2`), en lecture/ecriture, droits root seul : la machine qui heberge Immich n'a donc aucun acces aux copies du coffre.
- Le script de copie se lance toutes les 15 minutes tant que `srv2` est allume ; il ne fait rien si le NAS est eteint, copie via un dossier temporaire, verifie l'archive (`zstd -t`) et la compare octet par octet a la source avant de l'accepter, et garde 12 copies.

#### Notes
- Les 5 sauvegardes existantes ont ete copiees ; l'empreinte SHA-256 de la derniere est identique sur `srv2` et sur le NAS.
- Pour que la copie arrive sur le NAS, il faut que `srv2` et le NAS soient allumes en meme temps (le rappel mensuel du PC le dit).
- Le minuteur systemd declenche une passe des son activation si le delai de demarrage est deja depasse : ne pas lancer de verification en meme temps.
- `systemctl is-active` renvoie un code different de 0 pour l'etat `activating` : pour attendre la fin d'un service, comparer le texte, pas le code retour.

## [3.13.1] - 2026-12-10

### Sauvegarde Immich vers le NAS : lancement automatique mensuel

#### Added
- `scripts/backup-immich-zima-auto.sh` : lance la sauvegarde seulement si la derniere reussie date de plus de 28 jours. Appele par cron toutes les 30 minutes : il demarre dans la demi-heure qui suit l'allumage des deux machines (NAS et machine des photos, pas toujours allumes). Sans effet tant que ce n'est pas l'heure.
- Rappel sur le PC (tache planifiee) : fenetre « allume le serveur et le NAS » quand la derniere sauvegarde a plus de 30 jours, relancee tous les 3 jours, puis « sauvegarde faite, tu peux eteindre ». Reste hors du depot (contient des adresses du reseau local).

#### Changed
- `scripts/backup-immich-zima.sh` ecrit la date de la derniere sauvegarde reussie dans `/var/lib/backup-immich-zima.last-ok`.
- Tuto `docs/tutos/nas-zimaos.md` : etape 6.6. README : sauvegarde automatique mensuelle.

## [3.13.0] - 2026-12-10

### Disque de sauvegarde 4 To dans le NAS ZimaOS + 2e copie Immich

#### Added
- Disque de 4 To dans le NAS ZimaOS (Machine #3), volume `4To-HDD` en Btrfs, alimente par un repartiteur SATA 1 vers 2 au bout du cable existant.
- Export NFS dedie `/media/4To-HDD/backups`, ouvert a une seule machine (la VM de sauvegarde).
- Second depot Restic des photos Immich sur ce disque (`scripts/backup-immich-zima.sh`) : dump PostgreSQL, configuration et photos (670 Go, 52 853 fichiers), retention 7 jours / 4 semaines / 3 mois. Verifie : `restic check` sans erreur, dump SQL lisible, restauration d'une photo identique a l'originale.
- Tuto `docs/tutos/nas-zimaos.md` : etapes 5 (ajouter un disque) et 6 (sauvegarde Immich vers le NAS).
- Journal de bord `docs/JOURNAL DE BORD/2026-12-10-disque-de-sauvegarde-nas-zimaos.md`.

#### Changed
- La limite connue du README (depot Restic sur le meme disque que les photos) est levee pour Immich : il existe maintenant une copie sur un autre disque, dans une autre machine. L'ancien depot et son cron de 2h sont inchanges.

#### Notes
- Un cable « mini 6 broches » generique ne convient pas au port `SATA_PWR` de l'OptiPlex 7040 (connecteur proprietaire Dell, plusieurs fiches l'excluent) : un repartiteur en bout de cable evite le risque.
- La 1re copie (~670 Go) a fige le NAS (interface, ping et NFS morts, cause non identifiee) : redemarrage au bouton, `restic repair index` (1 paquet manquant, aucune donnee supprimee), puis relance avec `--limit-upload` (~20 Mo/s) qui est allee au bout en ~8 h 45.
- Aucune planification pour l'instant : le NAS et la machine des photos sont eteints la nuit ; l'heure reste a choisir. Le script ne fait rien si l'un d'eux est injoignable.
- Reste : sauvegarder aussi les invites du Beelink et le coffre de mots de passe sur ce disque.

## [3.12.0] - 2026-11-30

### Correctifs de securite et maintenance (du 20 au 30 novembre)

#### Changed
- Checkmk 2.5.0p12 -> 2.5.0p20 (CVE-2026-121374).
- Nginx Proxy Manager 2.17.1 sur `vm-extranet` (depuis 2.14.0) et `vm-intranet` (depuis 2.15.1).
- wg-easy 15.4.0 -> 15.5.0 ; ancien portfolio en Next.js 16.4.6.
- nginx corrige contre « nginx2root » sur `lxc-web`, `mytcg` et le conteneur web de `watchlist`.
- `srv2` et ses invites mis a jour (sauf le conteneur Minecraft, eteint) : PVE 9.3.1, noyau 7.0.14-30, redemarre.
- Beelink mis a jour et redemarre : PVE 9.3.1, noyau 7.0.14-31.
- Disque systeme du Beelink : une ancienne sauvegarde n8n et 3 noyaux 6.17 supprimes (91 % -> 76 %).
- Convertisseur video/audio : port de l'application reserve au reverse proxy et a la supervision (nftables).
- Job de sauvegarde hebdomadaire du Beelink : exclut Vaultwarden (job quotidien dedie) et n8n (eteint).
- Portail `home.elmzn.be` : favicon, tuile Vaultwarden active avec etat en direct.

#### Added
- Checkmk : verification du convertisseur video/audio (nom public en `401` attendu + `/api/health`).

#### Notes
- Compte rendu detaille, procedure et pieges : `docs/JOURNAL DE BORD/2026-11-30-correctifs-securite-et-maintenance.md`.

## [3.11.1] - 2026-11-12

### Retrait des adresses IP du reseau local

#### Changed
- Les adresses IP privees du reseau local (et le nom du sous-reseau) ne sont plus publiees : remplacees par des placeholders par role (`<IP_VM_EXTRANET>`, `<IP_SRV2>`, `<LAN>/24`...) dans le README, le CHANGELOG, les tutos, les ADR, le journal, les archives et les configs d'exemple.
- Convention des tutos mise a jour (`docs/tutos/_TEMPLATE.md`) : IP publique **et** IP privees redactees.

#### Removed
- `docs/web-server-doc-v2.pdf` retire du depot (il contenait l'IP publique et des IP privees en clair). Le tuto `docs/tutos/serveur-web.md`, redige a partir de lui, reste la reference.

#### Notes
- Les anciens commits contiennent toujours ces adresses : l'historique n'a pas ete reecrit.
- `scripts/backup-m2-to-m1.sh` et les fichiers de `configs/` sont des archives ou des exemples : remplacer les placeholders par les vraies valeurs avant tout usage.

## [3.11.0] - 2026-11-06

### Mise a jour de securite de tout le parc (APT CVE-2026-109518)

#### Changed
- Correctif d'apt (DSA-6607-1, CVE-2026-109518 : remplacement d'un paquet apres sa verification par un attaquant sur le reseau, execution de code en root) sur les 2 hotes Proxmox et sur tous leurs invites : apt 3.0.3 -> 3.0.4 (Debian 13), 2.6.1 -> 2.6.2 (Debian 12), 2.8.3 -> 2.8.4ubuntu0.1 (Ubuntu 24.04). Applique en premier sur chaque machine, avant le reste.
- Mises a jour completes de toutes les machines : autres correctifs de securite Debian (nss, brotli, vim) et mises a jour Proxmox. Plus aucun paquet en attente nulle part.
- Hotes Proxmox (Beelink et srv2) : PVE 9.2.21 -> 9.2.26, noyau 7.0.14-28, redemarres. Tous les invites configures pour demarrer seuls sont revenus seuls.
- VM Debian 13 `vm-extranet` et `vm-intranet` : noyau 6.12.115 (DSA-6602-1), redemarrees. Docker 29.9.3 et containerd 2.4 sur les machines qui en ont.
- Conteneurs normalement eteints (`minecraft-cobblemon`, `n8n`) : demarres le temps de la mise a jour, puis eteints de nouveau (`onboot` inchange).
- `vm-extranet` : ligne `fstab` obsolete `/mnt/logs` (export NFS disparu) commentee ; elle rallongeait le demarrage d'environ 90 s.

#### Notes
- Compte rendu detaille, versions avant/apres et procedure : `docs/JOURNAL DE BORD/2026-11-06-mise-a-jour-securite-parc.md`.
- Une VM avec agent QEMU doit etre mise a jour via `systemd-run` : le paquet `qemu-guest-agent` relance l'agent et tuerait un `apt` lance par lui.
- Debian ne cree pas `/var/run/reboot-required` : comparer `uname -r` aux `/boot/vmlinuz-*` pour savoir si un nouveau noyau attend un redemarrage.
- Mettre a jour Docker redemarre tous les conteneurs de la machine (pas de `live-restore`) ; ils reviennent seuls grace a leur politique de redemarrage.
- Sur un hote en EFI, la mise a jour de GRUB lance `grub-install` : sauvegarder la partition EFI avant et verifier `shimx64.efi` apres.
- A surveiller au prochain lancement de Minecraft : Java est passe en Temurin 21.0.13 (meme version majeure).
- A envisager : sources APT en `https://` (non fait).

## [3.10.1] - 2026-10-26

### Liberation de RAM sur srv2

#### Changed
- LXC 200 `minecraft-cobblemon` : demarrage automatique desactive (on l'allume dans Proxmox pour jouer, on l'eteint apres), limite memoire 12 -> 8 Go. Java des 3 profils passe de `-Xms10G -Xmx10G` a `-Xms2G -Xmx6G` (anciens `start.sh` gardes en `.bak`). Le serveur reservait 7,4 Go en continu, sans joueur.
- VM 101 `vm-intranet` : RAM 6 -> 4 Go (en utilisait ~2,5). Redemarrage fait, NFS, Immich et NPM intranet verifies.

#### Notes
- RAM disponible sur srv2 : ~1,8 Go -> ~8,9 Go (Minecraft eteint). Prepare l'arrivee d'une VM Windows 11 (non permanente).
- A verifier a la prochaine partie : que le pack cobbleverse tient dans 6 Go de heap ; sinon remonter `-Xmx` (8 Go max avec la limite du LXC).

## [3.10.0] - 2026-10-26

### Deploiement de Project NOMAD (srv2)

#### Added
- LXC 202 `nomad` sur srv2 (`<IP_LXC_NOMAD>`, Debian 12, 2 coeurs, 3 Go de RAM, 16 Go, non privilegie, `nesting=1,keyctl=1`, demarrage auto) : Project NOMAD installe avec l'installeur officiel (Docker, 6 conteneurs : admin, MySQL, Redis, Dozzle, updater, disk-collector). Command Center sur `:8080`, logs Dozzle sur `:9999`, LAN uniquement.
- Dataset ZFS `data-pool/nomad` (quota 200 Go) monte sur `/opt/project-nomad` dans le LXC : le contenu hors ligne (Wikipedia, cartes, livres) va sur le disque de 4 To, pas sur le SSD.
- Page de lecture du depot sur `:80` (nginx + docsify) : accueil genere (version, dernier commit, liens, commandes utiles), menu de toutes les pages Markdown (doc utilisateur en tete, tests exclus), recherche, code source brut sous `/src/` (`.git` bloque).
- `project-nomad-pull.timer` : `git pull --ff-only` du depot le 1er du mois a 10:00 (`Persistent=true`, srv2 n'etant pas allume en permanence), puis regeneration de la page. Refuse de tirer s'il trouve des modifications locales.

- Proxy hosts sur le NPM intranet (vm-intranet) : `nomad.intranet.elmzn.be` -> `<IP_LXC_NOMAD>:8080` et `nomad-docs.intranet.elmzn.be` -> `<IP_LXC_NOMAD>:80`, certificat wildcard `*.intranet.elmzn.be` existant, Force SSL. Dozzle (`:9999`, sans authentification) volontairement non expose.

#### Notes
- `*.intranet.elmzn.be` resout publiquement vers une IP privee (`<IP_VM_INTRANET>`) : ces sous-domaines marchent depuis tout le LAN (telephones compris) et via le VPN, sans fichier hosts ni hairpin NAT, et restent injoignables depuis Internet. A privilegier pour tout nouveau service purement interne.
- **Isolement volontaire** : NOMAD donne le socket Docker a 3 conteneurs (equivalent root sur l'hote) et se met a jour seul depuis des images `:latest`. Il est donc sur un LXC dedie plutot que sur vm-intranet, qui heberge Immich.
- L'installeur utilise `/opt/project-nomad` comme dossier d'installation et de donnees : le clone du depot est a part, dans `/opt/project-nomad-src`.
- Le `git pull` mensuel ne met a jour que le code et la doc ; l'application se met a jour depuis le Command Center ou `update_nomad.sh`.
- Pas de backup vzdump (srv2 n'a aucun job) ; le contenu est re-telechargeable.

## [3.9.1] - 2026-10-26

### Resynchronisation de la documentation avec l'infra reelle

#### Added
- Fichier `LICENSE` (MIT), annonce dans le README mais absent du depot.

#### Changed
- README : deploiements du portfolio et de `watchlist` decrits par tirage (timers systemd) au lieu du runner self-hosted ; Vaultwarden, Checkmk et l'acces distant WireGuard marques operationnels ; noyau de srv2 et base Immich (VectorChord) mis a jour ; section Backups reecrite selon les jobs reels ; liste des tutos completee ; restes d'un brouillon retires en fin de fichier.
- ADR-006 (Prometheus + Grafana) marquee comme remplacee par Checkmk.

#### Notes
- Backup vzdump hebdomadaire du Beelink du 2026-10-25 14:00 termine en OK, aucun invite verrouille.
- Scrub ZFS de `data-pool` (srv2) lance le 2026-10-23 : termine en 3 h 07, 0 octet repare, 0 erreur.

## [3.9.0] - 2026-10-23

### Durcissement securite, monitoring, acces amis par VPN, stabilite et strategie de sauvegarde

#### Added
- Durcissement des hotes Proxmox (2026-10-04) : fail2ban, SSH par cle uniquement (mot de passe coupe), mises a jour + redemarrage des 2 hotes (noyau 7.0), export NFS de srv2 restreint a vm-intranet, Samba desactive, Dependabot active sur les depots applicatifs.
- Passe de correctifs d'octobre (2026-10-22) : Checkmk sur PHP 8.4.27, linktree-host passe de Node 20 a Node 22, portfolio sur Node 24.22.1, et `ELMZN_VERSION` propage jusque dans l'image runtime du portfolio (le deploiement echouait a la validation).
- Vaultwarden (LXC 100) en ligne sur `https://vault.elmzn.be` : inscriptions fermees, 2FA, backup vzdump quotidien (2026-10-15).
- Monitoring Checkmk : 8 hotes piggyback crees (sans IP, donnees recues via l'hote Proxmox) + hote `sites-web` qui surveille en HTTP et certificats les sous-domaines publics (2026-10-23).
- Acces des amis a une salle de jeu multijoueur hebergee sur un PC du LAN, via WireGuard (`wg-easy`) : pare-feu par client, aucun port ouvert sur la box (2026-10-23).
- Log thermique du Beelink (`/var/log/thermal.csv`, une ligne par minute) pour correler bruit des ventilateurs et charge.
- Portail `home.elmzn.be` : refonte de l'interface et pastilles d'etat en direct des services (`status.json` regenere par cron) (2026-10-05).

#### Changed
- Deploiement du portfolio : le runner GitHub Actions self-hosted est retire (utilisateur supprime) et remplace par un timer systemd `elmzn-deploy` qui tire les changements toutes les 2 minutes (2026-10-10).
- Deploiement de `watchlist` (LXC 105) : meme correction que le portfolio (2026-10-23). Le runner self-hosted est retire et remplace par `watchlist-autodeploy.timer` (toutes les 3 minutes) : le serveur interroge GitHub, ne deploie un commit que si sa CI est verte, puis reconstruit la stack. Le script et les unites sont versionnes dans `deploy/` du depot applicatif. Teste de bout en bout (commit pousse, CI verte, deploiement automatique). Cela clot la note du 3.8.0 sur le risque d'un runner self-hosted sur depot public.
- Backup vzdump hebdomadaire du Beelink deplace du dimanche 03:00 au dimanche 14:00 : les arrets nocturnes tombaient 3 minutes apres le debut du backup. Gouverneur CPU en `powersave`.
- Immich : 3.1.0 vers 3.2.4 (2026-10-04).
- srv2 mis a jour (2026-10-23) : 20 paquets (correctifs de securite Debian : curl, expat, xz, bind9, ca-certificates ; Proxmox dont le noyau 7.0.14-25) puis redemarrage ; invites, NFS et Immich 3.2.4 verifies apres coup.
- srv2 : quota du dataset ZFS `data-pool/backups` releve de 700 a 800 Go (il etait a 91 %, un quota plein avait deja bloque un backup Immich pendant plus de 11 h).

#### Removed
- Prometheus et Grafana retires de vm-intranet (inutilises, la supervision passe par Checkmk) : conteneurs et volumes supprimes le 2026-10-23. Reste `node_exporter`.

#### Notes
- **Incident (2026-10-18 au 23)** : le LXC 102 `lxc-web` est reste verrouille et arrete 5 jours apres un arret de l'hote pendant un vzdump (snapshot-delete orphelin). Repare le 2026-10-23. Regle : ne jamais eteindre un hote pendant un backup, et verifier `pct list` (colonne Lock) apres tout arret.
- **Strategie de sauvegarde, constat** : le depot Restic d'Immich (~640 Go) est sur le meme disque ZFS que les photos (~600 Go). Il protege d'une erreur ou d'un bug applicatif, pas d'une panne du disque, et double l'espace occupe. Decision : le conserver tel quel en attendant une machine de sauvegarde dediee (support separe, idealement en miroir, d'au moins 4 To). A court terme : snapshots ZFS sur `photos`, et sauvegarde des petites donnees vitales (dump de la base Immich, vzdump des invites) sur le disque systeme.
- srv2 n'avait aucun job vzdump. Avant la mise a jour de l'hote (2026-10-23), dumps manuels de vm-intranet (17 Go) et de `filestore` (323 Mo) dans `data-pool/backups/pre-upgrade`, integrite verifiee, puis supprimes apres la mise a jour reussie (le dossier est vide). Le LXC 200 `minecraft-cobblemon` n'est volontairement pas sauvegarde (choix assume). Son volume LVM-thin affiche ~93 % d'occupation alors que le systeme de fichiers n'est qu'a ~47 % (blocs liberes jamais rendus au pool thin) : `pct fstrim 200` a rendu 27 Go au pool et ramene l'affichage a ~46 % (2026-10-23). Images Docker inutilisees de vm-intranet purgees (~3,9 Go).

## [3.8.0] - 2026-10-01

### Portail renommé `home.elmzn.be`, `elmzn.be` devient le portfolio personnel

#### Added
- LXC 104 `portfolio` (`<IP_LXC_PORTFOLIO>`, pve-extranet) : Debian 12, Docker Engine + plugin compose. Portfolio personnel Next.js (image `ghcr.io/dexteee-r/portfolio`, [repo dédié](https://github.com/dexteee-r/Portfolio)), conteneur durci (lecture seule, `cap_drop ALL`, `no-new-privileges`), public sur `https://elmzn.be` (port 3000).
- CI/CD via runner GitHub Actions self-hosted (label `portfolio`) installé dans le LXC sous un utilisateur dédié (groupe `docker`). Le déploiement se déclenche uniquement après une CI verte sur `main`, vérifie explicitement que le dépôt d'origine n'est jamais un fork, ne porte aucun token (`permissions: {}`) et ne fait aucun checkout — durci spécifiquement parce que le dépôt applicatif est public (un runner self-hosted classique y serait exploitable via une pull request de fork). Un timer systemd horaire rejoue le déploiement en filet de secours si le runner le manque.
- `www.elmzn.be` : redirection 301 (Redirection Host NPM dédié, chemin préservé) vers `https://elmzn.be`, plutôt qu'un proxy partagé — nécessaire pour que l'authentification OAuth du CMS (qui n'accepte que `elmzn.be` en callback) ne casse pas.
- CMS Sveltia (`/admin`) configuré via une OAuth App GitHub dédiée, jeton sans expiration (le flux de rafraîchissement de token n'est pas compatible avec une OAuth App GitHub classique).

#### Changed
- Portail homelab (ex-`elmzn.be`) renommé en `home.elmzn.be` — même LXC (`lxc-web`, 102), même Access List LAN-only, seul le nom de domaine change.
- HSTS active sur `elmzn.be` (sans `includeSubDomains` tant que tous les sous-domaines ne sont pas en HTTPS).

#### Notes
- Aucun changement DNS necessaire pour le renommage : `home.elmzn.be` etait deja l'enregistrement dynamique reel (mis a jour par `ddclient`), `elmzn.be`/`www.elmzn.be` pointent vers la meme IP publique — toute la bascule s'est jouee au niveau du routage NPM (Host header).
- Meme faille de securite (runner self-hosted sur depot public) potentiellement presente sur `watchlist.elmzn.be` (`dexteee-r/watch_list`, egalement public) — pas encore corrigee, a reprendre separement.

## [3.7.0] - 2026-09-22

### Mise a jour de suivi — monitoring, filestore, linktree en prod, n8n a l'arret

#### Added
- LXC 108 `monitoring` (`<IP_LXC_MONITORING>`, pve-extranet) : Checkmk 2.5.0p12 Community (natif, OMD). Special Agent Proxmox VE configure et fonctionnel sur l'hote `pve-extranet` — supervision de l'hote + piggyback pour les 8 LXC/VM. En cours : creation manuelle des hotes piggyback dans l'UI (pas d'auto-discovery de ces hotes dans cette version de Checkmk).
- LXC 201 `filestore` (`<IP_LXC_FILESTORE>`, srv2) : FileBrowser Quantum (natif, systemd), interface web de stockage sur le dataset ZFS deja existant `data-pool/files` (512 Go). Public LAN-only sur `https://files.elmzn.be`. Migration du dossier de montage personnel (418 Go / 13 862 fichiers) terminee.

#### Changed
- `links.elmzn.be` (linktree-host) passe en production complete : DNS OVH + Proxy Host NPM (public, sans Access List). Lien Twitch ajoute, page `/stats` entierement refaite (metriques par evenement horodate plutot que compteurs cumules), backup CSV quotidien des statistiques, liens reordonnes par priorite metier.
- n8n (LXC 106) arrete volontairement (inutilise pour l'instant) — `onboot` desactive pour qu'il ne redemarre plus automatiquement avec le Beelink. Le conteneur, ses workflows et ses credentials restent en place pour une reprise future.

#### Notes
- Ce depot de documentation avait pris du retard sur plusieurs services reels deployes ou arretes entre le 12 et le 21 septembre — mise a jour de rattrapage pour que README et CHANGELOG refletent l'etat actuel de l'infrastructure.
- Le diagramme d'architecture et les tables de services du README ont ete corriges sur un point herite : le port forwarding WAN listait encore OpenVPN (abandonne depuis longtemps au profit de WireGuard) au lieu du vrai port 51820/udp.

## [3.6.0] - 2026-09-19

### Nouveau repo `linktree-host` — page link-in-bio (préparation)

#### Added
- Repo dédié créé : `github.com/dexteee-r/linktree-host` (public) — Node.js/Express + SQLite, page de liens auto-hébergée pour `links.elmzn.be`, prévue sur `vm-extranet` aux côtés de NPM (conteneur Docker, aucun port exposé sur le LAN, réseau Docker partagé avec NPM).

#### Notes
- Suit le pattern déjà établi pour watchlist/n8n/MyTCG : le code applicatif vit dans son propre repo, ce dépôt ne garde que le CHANGELOG + le README.
- Corrections apportées avant publication du repo : image Docker passée d'Alpine à `node:20-slim` (le module natif `better-sqlite3` a des binaires précompilés surtout pour glibc, Alpine/musl risquait de forcer une compilation à la volée sans toolchain dans l'image) ; déploiement par défaut basculé sur `root@<IP_VM_EXTRANET>` plutôt qu'un compte `webadmin` non confirmé sur cette VM (seul `webadmin@lxc-web` est vérifié) ; `NPM_NETWORK_NAME` rendu obligatoire dans le `docker-compose.yml` pour éviter un déploiement silencieux sur le mauvais réseau Docker (l'ancien fallback `vm-extranet_default` n'était qu'une supposition, jamais vérifiée).
- Déploiement effectif sur `vm-extranet` **fait** le même jour : réseau Docker NPM réel identifié en live (`extranet_default` — ni l'hypothèse du code ni l'ancien fichier de doc n'étaient corrects), conteneur `linktree-host` construit et démarré, healthy. Deux bugs corrigés en cours de route : le volume `data/` était créé root:root par Docker (SQLite ne pouvait pas ouvrir son fichier tant que le conteneur tourne en non-root) → fixé en réutilisant l'utilisateur `node` intégré à l'image `node:20-slim` (UID/GID 1000) plutôt que d'en créer un nouveau (qui entrait en conflit de GID) ; `deploy.sh` dépendait de `rsync`, absent de Git Bash sous Windows → remplacé par un transfert `tar` sur `ssh`.
- Reste à faire (hors de portée sans les identifiants du compte utilisateur) : enregistrement DNS `links.elmzn.be` chez OVH (CNAME vers le DDNS, comme pour MyTCG) + création du Proxy Host NPM — **volontairement public, sans Access List LAN-only**, contrairement à `elmzn.be`/n8n/files, puisque c'est un lien de bio destiné aux réseaux sociaux.

## [3.5.2] - 2026-09-11

### MyTCG — cotes japonaises + resynchronisation du dépôt sur `/opt`

#### Added
- Rafraîchissement automatique des cotes de cartes **japonaises** (`mytcg-prices-jp.timer`, source yuyu-tei.jp), tous les 3 jours — même mécanisme que les cotes anglaises existantes (`mytcg-prices.timer`).

#### Changed
- Le dépôt applicatif `MyTGC` (units systemd, `deploy.sh`/`autodeploy.sh`, conf Nginx, README) référence désormais `/opt/mytcg` au lieu de `/srv/mytcg` — la dérive laissée ouverte par la migration du `[3.5.1]` (seule la machine avait été patchée à la main) est maintenant résolue à la source.
- `mytcg-backup.service` durci : 7 directives systemd supplémentaires, dont `RestrictAddressFamilies=AF_UNIX` — plus strict que l'unit API, car ce job ne doit jamais ouvrir de connexion réseau.

#### Notes
- La nouvelle unit `mytcg-prices-jp` avait `/srv/mytcg` codé en dur **sans repli**, contrairement aux 4 units historiques qui lisent une variable d'environnement en priorité. Son premier lancement a échoué (binaire introuvable) — c'est ce qui a révélé que la dérive `/srv`→`/opt` n'avait jamais été reportée dans le dépôt.
- Le durcissement du backup a été validé par un run réel, pas seulement « le service démarre » : le fichier produit a été vérifié avec `gzip -t` et `PRAGMA integrity_check`.

## [3.5.1] - 2026-09-06

### MyTCG — migration `/srv/mytcg` → `/opt/mytcg`

#### Changed
- Le code de MyTCG (LXC 107) vit désormais dans `/opt/mytcg`, alignant enfin ce service sur la convention du reste de l'infra (`/opt/watchlist`, `/opt/n8n`). L'écart signalé dans les Notes du `[3.5.0]` est résolu.

#### Notes
- Les 4 units systemd (`mytcg-api`, `mytcg-autodeploy`, `mytcg-backup`, `mytcg-prices`) et la conf Nginx ont été repointées vers `/opt/mytcg`, l'utilisateur système `mytcg` a son `home` mis à jour (`/etc/passwd`), et le virtualenv Python a été **reconstruit** (son binaire `uvicorn` porte un shebang absolu — un simple déplacement de dossier l'aurait cassé).
- Le dépôt applicatif `MyTGC` (units et conf Nginx sous `deploy/`) référence encore `/srv/mytcg` en dur. Plutôt que de corriger des scripts que le prochain `git reset --hard` du déploiement automatique aurait de toute façon écrasés, deux variables (`MYTCG_APP_DIR`, `MYTCG_WEB_DIR`) ont été ajoutées à `/etc/mytcg/mytcg.env` — hors du checkout, donc stables face aux redéploiements. `deploy.sh`/`autodeploy.sh` les lisaient déjà en priorité sur leur valeur par défaut.
- Effet de bord attendu : le contrôle de dérive intégré à `deploy.sh` signalera désormais les 4 units comme « differs from the installed copy » à chaque déploiement, tant que les templates du dépôt ne sont pas mis à jour côté `MyTGC`. Non bloquant (avertissement seul), mais à corriger en amont pour faire taire le bruit.
- Validé de bout en bout : `backup.sh` et `deploy.sh` rejoués manuellement depuis le nouvel emplacement (build, 213 tests front + suite pytest, redémarrage API, `/health` correct), puis **`pct reboot 107`** pour prouver que nginx, l'API et les 3 timers remontent seuls sans unit en échec — même rigueur que le bug de boot Nginx du 2026-08-15.

## [3.5.0] - 2026-08-07

### Déploiement MyTCG — gestionnaire de collection de cartes

#### Added
- **MyTCG** déployé sur `pve-extranet` (Beelink) : LXC 107 dédié, **stack native (sans Docker)** — uvicorn/FastAPI + Nginx + SQLite
  - LXC non-privilégié, `nesting=1`, 4 Go RAM / 2 cœurs / 20 Go disque, IP statique `<IP_LXC_MYTCG>`, Debian 13
  - API en écoute sur `127.0.0.1:8000` (unit `mytcg-api`, hardening systemd), Nginx sert la SPA et les images en direct
  - Données applicatives hors du checkout : `/var/lib/mytcg` (base SQLite + 2,5 Go d'images de cartes)
- **`mytcg.elmzn.be`** exposé publiquement via NPM (CNAME OVH vers le DDNS, Let's Encrypt, Force SSL, HTTP/2)
  - Nginx du LXC restreint aux seules requêtes du reverse proxy (`allow` NPM + loopback, `deny all`) → un accès direct par IP depuis le LAN renvoie **403**
- **Déploiement automatique pull-based** (timer systemd, toutes les 5 minutes) : détecte un nouveau commit sur `main`, **n'agit que si la CI est verte**, puis backup → pull → dépendances → build front → tests → redémarrage de l'API
- **Backup nocturne** de la base : `sqlite3 .backup` + gzip, rétention 30 jours (timer systemd)
- Inscriptions fermées par défaut (**mode `invite`** — code d'invitation obligatoire, exception pour le premier compte)

#### Notes
- ⚠️ **`NoNewPrivileges=yes` et `sudo` sont incompatibles dans une unit systemd.** L'unit de déploiement portait ce flag alors que son script se termine par `sudo systemctl restart` : le déploiement réussissait **entièrement** (pull, build, tests) puis échouait sur le seul redémarrage — le nouveau code sur le disque, l'ancien processus toujours en service, et **aucun symptôme visible côté site**. Le piège ne se reproduit pas en lançant le script à la main (le flag n'est posé que par systemd). Corrigé par un drop-in `NoNewPrivileges=no`, le reste du durcissement conservé et la règle sudoers limitée à cette seule commande.
- L'endpoint `/health` publie le **commit servi** : moyen le plus rapide de vérifier quelle version tourne réellement, sans ouvrir de session SSH.
- Nginx : après installation d'un nouveau site, `systemctl reload` a laissé servir la page par défaut alors que `nginx -T` montrait bien la bonne configuration. **`restart` requis** — réflexe à garder quand la conf chargée et le comportement observé divergent.
- Un dossier de déploiement préparé sous Windows arrive en **CRLF** : les scripts meurent sur `env: 'bash\r': No such file or directory`. Nettoyer avec `tr -d '\015'` (un `sed "s/\r$//"` passé à travers plusieurs couches de shell distant perd son `\r` en route et ne corrige rien).
- Chaque nouveau sous-domaine doit être ajouté au fichier `hosts` du poste de travail, **vers le reverse proxy** — le hairpin NAT de la box ne permet pas de repasser par l'IP publique depuis le LAN.
- ⚠️ **Le code vit dans `/srv/mytcg`, pas `/opt/<app>` comme les autres services** (`watchlist`, `n8n`). Écart volontaire non corrigé : le dossier de déploiement fourni pour ce projet était écrit pour une autre infra et fixait déjà ses chemins sur `/srv`, repris tel quel. Sans conséquence pratique (les 4 units systemd, la conf Nginx et l'utilisateur système `mytcg` sont cohérents entre eux), mais à garder en tête si un service est un jour reprovisionné à partir de ce dossier de déploiement.

---

## [3.4.0] - 2026-08-05

### LLM local (Ollama) pour les workflows n8n

#### Added
- **Ollama** ajouté à la stack Docker du LXC 106 (image `ollama/ollama:latest`), modèle **`qwen2.5:7b`** en inférence CPU
  - **Aucun port publié** : le service n'est joignable que par n8n via le réseau interne Compose (`http://ollama:11434`) — évite d'exposer une API d'inférence non authentifiée sur le LAN
  - Volume nommé `ollama_models` pour la persistance des modèles
  - Objectif : génération de contenu sans dépendance à une API tierce (pas de transfert de données hors infrastructure, coût marginal nul)

#### Changed
- **LXC 106** redimensionné : RAM `2 Go → 8 Go`, cœurs `2 → 4`, disque `16 Go → 32 Go` (opérations à chaud, sans interruption de service)

#### Notes
- Performances mesurées (Intel N95, CPU seul) : ~17 s de chargement à froid, **~101 s pour 400 tokens** (4,4 tokens/s), pic RAM ~5 Go
- Timeout HTTP à prévoir côté n8n : **300 s** (le modèle est déchargé après 5 min d'inactivité, chaque exécution repart donc à froid)
- L'image Ollama pèse **6,3 Go** (bibliothèques GPU incluses même en usage CPU) — à prendre en compte dans le dimensionnement disque

---

## [3.3.0] - 2026-08-05

### Exposition publique de n8n + endpoint media statique

#### Added
- **n8n** exposé publiquement sur 2 sous-domaines dédiés (reverse proxy NPM + Let's Encrypt) :
  - `n8n.elmzn.be` — éditeur + API REST, accès restreint LAN/VPN (Access List NPM)
  - `hooks.elmzn.be` — webhooks uniquement (`/webhook/*`, `/webhook-test/*`), public, pour intégrations externes
- **Endpoint media statique** `media.elmzn.be` — service nginx dédié (LXC 106, port 8081), lecture seule, sans listing de répertoire
  - Purge automatique horaire des fichiers de plus de 48h (cron)
  - Écriture par n8n via volume partagé sur le même LXC
- `N8N_DEFAULT_BINARY_DATA_MODE=filesystem` (au lieu du mode mémoire par défaut) pour le traitement de fichiers volumineux

#### Changed
- n8n : `N8N_PROTOCOL=https`, `WEBHOOK_URL` et `N8N_EDITOR_BASE_URL` sur des domaines dédiés, `N8N_PROXY_HOPS=1`

---

## [3.2.0] - 2026-08-05

### Déploiement n8n — automatisation self-hosted

#### Added
- **n8n** déployé sur `pve-extranet` (Beelink) : LXC 106 dédié, Docker (image `n8nio/n8n:latest`), port 5678
  - LXC non-privilégié, `nesting=1,keyctl=1`, 2 Go RAM / 2 cœurs / 16 Go disque, IP statique `<IP_LXC_N8N>`
  - Volume Docker nommé pour la persistance des workflows/credentials (`/home/node/.n8n`)
  - Licence Community Edition activée
- Accès **LAN uniquement** pour l'instant (pas d'exposition VPN ni sous-domaine public)

---

## [3.1.1] - 2026-07-30

### Mise à jour Immich — migration VectorChord

#### Changed
- **Immich** mis à jour `v2.3.1` → `v3.1.0` sur vm-intranet (`<IP_VM_INTRANET>`)
- **PostgreSQL** (service `database`, vm-intranet) : image `tensorchord/pgvecto-rs:pg14-v0.2.0` → `ghcr.io/immich-app/postgres:14-vectorchord0.4.3-pgvectors0.2.0`
- Reindexation automatique des index `clip_index` et `face_index` (recherche par similarité, reconnaissance faciale) déclenchée au redémarrage du service

#### Fixed
- Extension vectorielle Postgres dépréciée (`pgvecto.rs`) supprimée avant qu'Immich v3 n'en abandonne le support

---

## [3.1.0] - 2026-04-28

### Déploiement web Next.js — portfolio.elmzn.be

#### Added
- **`portfolio.elmzn.be`** déployé en production sur lxc-web
  - Stack : Next.js SSR, mode `output: 'standalone'`
  - Process manager : PM2 (`portfolio` — port 3001)
  - Chemin : `/var/www/school_portfolio/mm-elmazani-portfolio/`
- **Node.js 20 LTS** installé sur lxc-web (`<IP_LXC_WEB>`)
- **PM2** installé globalement sur lxc-web
- Proxy host NPM `portfolio.elmzn.be` → `<IP_LXC_WEB>:80` + SSL Let's Encrypt
- Virtual host Nginx `portfolio.elmzn.be` → reverse proxy `localhost:3001`
- `docs/web-server-doc-v2.docx` — documentation web server mise à jour (section 5 Next.js complète : RAM, rsync, env vars, standalone, PM2)

#### Changed
- RAM lxc-web augmentée : 512 MB → **1536 MB** (nécessaire pour le build Next.js)

---

## [3.0.0] - 2026-04-22

### Ajout Machine #3 ZimaOS NAS + LXC Vaultwarden

#### Added
- **Machine #3 ZimaOS** déployée sur LAN (`<LAN>`/24)
  - Stockage : nvme 238.5 GB (OS + /DATA 226 GB) + HDD 465.8 GB (btrfs, /DATA/.media)
  - Services actifs : NFS, Samba, ZeroTier, rclone, qBittorrent
  - Services installés (config en cours) : Home Assistant, Pi-hole, Poste.io
- **LXC 100 `vaultwarden`** créé sur pve-extranet — configuration en cours
- Architecture diagramme mis à jour : 3 machines

#### Changed
- README version 3.0 — 3 machines EXTRANET/INTRANET/NAS
- Section "Stockage ZFS Machine #1" retirée (Beelink S12 = local-lvm uniquement, pas de ZFS)

---

## [Unreleased] - 2026-03-20

### Audit Infrastructure Complet

Vérification de l'état réel de toutes les machines vs documentation.

### Corrections

#### IPs & Réseaux
- M1 Proxmox host confirmé : `<IP_PVE_EXTRANET>` (hostname `pve`, PVE 8.4.14)
- M2 Proxmox host confirmé : `<IP_SRV2>` (hostname `srv2`, PVE 9.1.1)
- VM-INTRANET IP réelle : `<IP_VM_INTRANET>` (doc indiquait `<IP_INTRANET_OBSOLETE>`)
- LXC Minecraft changement d'IP : `<IP_MC_OBSOLETE>` → `<IP_LXC_MINECRAFT>` (cohérence INTRANET 20x)

#### Services non documentés découverts
- **LXC lxc-web (102)** sur M1 à `<IP_LXC_WEB>` (non documenté)
- **LXC minecraft-cobblemon (200)** sur M2 : 3 profils via `mc-switch`
  - `cobbleverse` (Fabric, actif — heap 10 GB)
  - `cobblemon-academy` (Fabric)
  - `demon-slayer` (Forge)
- **ZFS M1** : 2 pools — `tank-hdd` (464 GB) + `tank-ssd` (14.5 GB)

#### Alertes ⚠️
- OpenVPN : **inactif** sur vm-extranet
- ddclient : **inactif** sur vm-extranet
- UFW : **absent** sur vm-extranet et vm-intranet
- Nextcloud : **non déployé** (mentionné dans doc comme prévu)

---

## [2.0.0] - 2025-11-28

### 🎯 **MAJOR RELEASE: Architecture 2 Machines**

Complete infrastructure redesign with physical separation EXTRANET/INTRANET.

### Added

#### Architecture
- **Machine #1 (EXTRANET):** Dell OptiPlex 7040 as DMZ node
  - Nginx Proxy Manager (reverse proxy + Let's Encrypt)
  - OpenVPN Access Server (remote access)
  - ddclient (dynamic DNS for elmzn.be)
  - Fail2ban (bruteforce protection)
  - Uptime Kuma (uptime monitoring)
  
- **Machine #2 (INTRANET):** Custom PC as storage + compute node
  - Immich (4TB photo storage)
  - Nextcloud (file sharing + sync)
  - PostgreSQL 16 (database)
  - Redis 7 (cache)
  - Prometheus + Grafana (monitoring)
  - VM-DEV-LINUX (Ubuntu/Debian lab)
  - VM-DEV-WINDOWS (Windows 10/11 lab)

#### Documentation
- `docs/ADR/011-architecture-2-machines.md` - Architecture decision record
- `docs/ADR/012-separation-extranet-intranet.md` - Security separation rationale
- `README.md` - Complete rewrite for dual-machine setup
- `docs/SETUP-MACHINE1.md` - Machine #1 installation guide
- `docs/SETUP-MACHINE2.md` - Machine #2 installation guide
- `docs/MIGRATION-GUIDE.md` - Migration from 1 to 2 machines

#### Configuration
- `configs/machine1-extranet/docker-compose.yml` - EXTRANET services stack
- `configs/machine2-intranet/docker-compose.yml` - INTRANET services stack
- `.env.example` - Environment variables template

#### Scripts
- `scripts/backup-m2-to-m1.sh` - Automated Restic backup (M2 → M1)
- `scripts/setup-machine1.sh` - Machine #1 automated setup
- `scripts/setup-machine2.sh` - Machine #2 automated setup

#### Security
- Defense in Depth: 6-layer security model
  1. ISP router firewall
  2. Proxmox datacenter firewall
  3. UFW on Machine #1 (public ports only)
  4. UFW on Machine #2 (LAN + M1 only)
  5. Fail2ban (auto-ban bruteforce)
  6. Application-level authentication

### Changed

#### Breaking Changes
- **IP Addressing:**
  - Machine #1 (EXTRANET): `<IP_VM_EXTRANET>` (was `<IP_PVE_EXTRANET>`)
  - Machine #2 (INTRANET): `<IP_INTRANET_OBSOLETE>` (new)
  - Proxmox host no longer exposed on `<IP_PVE_EXTRANET>`

- **Service Architecture:**
  - Services now split across 2 physical machines
  - Machine #2 NEVER exposed directly to Internet
  - All external access via reverse proxy (M1) or VPN

- **Storage:**
  - Media/photos now on Machine #2 (4TB HDD ZFS)
  - Backups now M2 → M1 (was local only)

#### Performance
- CPU allocation optimized:
  - Machine #1: i5-6500 (4T) dedicated reverse proxy
  - Machine #2: i7-6700 (8T) for apps + VMs
- RAM allocation:
  - Machine #1: 6 GB for EXTRANET VM
  - Machine #2: 16 GB (6 GB INTRANET + 8 GB VMs lab)

### Removed

- Single-machine architecture (deprecated)
- Traefik reverse proxy (replaced by Nginx Proxy Manager)
- Jellyfin streaming (postponed to future release)
- Local media on Machine #1 (migrated to Machine #2)

### Fixed

- Security: Eliminated direct Internet exposure of application services
- Performance: Reduced CPU contention (separated workloads)
- Scalability: Infrastructure ready for future expansion

### Security

- **CVE Mitigations:**
  - No services directly exposed to Internet (except reverse proxy)
  - Fail2ban active on all public ports
  - VPN required for admin access (Proxmox, Grafana)
  
- **Hardening:**
  - UFW restrictive rules on both machines
  - SSH key-only authentication (passwords disabled)
  - Automated security updates enabled
  - Regular backup testing (quarterly)

---

## [1.2.0] - 2025-11-03

### Added
- Grafana monitoring dashboards
- Prometheus metrics collection
- Node exporter on both VMs
- Restic backups with retention policy

### Fixed
- Immich connectivity issues (UFW blocking PostgreSQL)
- Prometheus storage permissions
- Grafana admin password configuration

### Changed
- Upgraded to Proxmox VE 8.4
- Migrated VMs to Debian 13 (Trixie)

---

## [1.1.0] - 2025-10-15

### Added
- OpenVPN Access Server for remote access
- Dynamic DNS with ddclient (OVH)
- SSL certificates via Let's Encrypt
- Nginx Proxy Manager dashboards

### Changed
- Reverse proxy: Traefik → Nginx Proxy Manager
- Simplified certificate management

---

## [1.0.0] - 2025-10-01

### Added

#### Infrastructure
- Proxmox VE 8.2 on Dell OptiPlex 7040
- ZFS storage (tank-ssd 15GB + tank-hdd 450GB)
- VM-EXTRANET (Debian 13): Nginx NPM, OpenVPN
- VM-INTRANET (Debian 13): Jellyfin, Immich, PostgreSQL

#### Services
- Jellyfin media server (QuickSync transcoding)
- Immich photo management
- PostgreSQL 16 database
- Redis cache

#### Documentation
- Initial README
- Architecture decision records (ADR 001-010)
- Setup guides
- Operations cheatsheet

#### Configuration
- Docker Compose stacks
- UFW firewall rules
- ZFS snapshots automation

---

## [Unreleased] - Future Roadmap

### Planned for v2.1.0
- [ ] Cloudflare Tunnel integration (alternative to OpenVPN)
- [ ] Automated testing pipeline (smoke tests)
- [ ] Enhanced monitoring (Loki + Tempo)
- [ ] Backup offsite (Backblaze B2)

### Planned for v2.2.0
- [ ] Jellyfin streaming re-enabled (GPU transcoding GTX 980)
- [ ] Vaultwarden password manager
- [ ] Homepage dashboard (unified UI)
- [ ] Mobile app notifications (ntfy.sh)

### Planned for v3.0.0 (Long-term)
- [ ] 3-node Proxmox cluster (HA)
- [ ] Kubernetes (k3s) migration
- [ ] CI/CD pipeline (GitLab Runner)
- [ ] Object storage (MinIO)

---

## Version Naming Convention

- **Major (X.0.0):** Breaking changes, architecture redesign
- **Minor (x.X.0):** New features, service additions
- **Patch (x.x.X):** Bug fixes, minor improvements

---

## Links

- [GitHub Repository](https://github.com/TON_USER/media-server-home)
- [Documentation](docs/)
- [ADRs](docs/ADR/)
- [Issues](https://github.com/TON_USER/media-server-home/issues)

---

**Legend:**
- 🎯 Major feature
- ⚡ Performance improvement
- 🐛 Bug fix
- 🔒 Security enhancement
- 📝 Documentation
- ⚠️ Deprecation warning
- 💥 Breaking change
