# 🧩 NAS ZimaOS (Machine #3) — Mise en place pas à pas

> **Ce que tu obtiens :** un NAS domestique sous **ZimaOS** (fork CasaOS) : partages **SMB/NFS** + applications conteneurisées (qBittorrent, Pi-hole…) installées depuis l'app store.

| | |
|---|---|
| 🎯 Résultat | Un NAS avec partages réseau + apps, géré via l'interface web ZimaOS |
| ⏱️ Durée | ⚠️ À VÉRIFIER |
| 📊 Niveau | Débutant / Intermédiaire |
| 🧩 Pré-requis | Une machine dédiée (NVMe pour l'OS + 1 disque data) · une image ZimaOS |
| 🔗 Décisions liées | [ADR-007 — Stratégie de stockage](../ADR/007-strategie-stockage.md) · [ADR-014 — Architecture 2 machines](../ADR/014-architecture-2-machines.md) |

## 🗺️ Ce qu'on construit

ZimaOS est une **appliance** (basée CasaOS) : la plupart des actions passent par son **interface web** et son **app store**, pas par la ligne de commande.

```
Machine #3 — ZimaOS
├─ OS    : nvme0n1 238.5 GB → /DATA (nvme0n1p8, 226.3 GB, ext4)
├─ Média : disque 465.8 GB (btrfs) → /DATA/.media/HDD-500GB
├─ Sauvegardes : disque 4 To (btrfs) → /media/4To-HDD (export NFS dédié, voir étapes 5 et 6)
├─ Partages : Samba (SMB) + NFS + ZeroTier
└─ Apps (Docker) : qBittorrent, Home Assistant, Pi-hole, Poste.io
```

## 🚶 Étapes

### Étape 1 — Installer ZimaOS
*Pourquoi :* l'OS appliance qui fournit l'interface web, l'app store et la gestion stockage.

- Flasher l'image **ZimaOS** sur le NVMe de la machine, puis booter dessus. ⚠️ À VÉRIFIER : version exacte de l'image ZimaOS.
- Récupérer l'IP de la machine et ouvrir l'interface web. ⚠️ À VÉRIFIER : IP LAN du NAS.

✅ **Vérifie que :** l'interface web ZimaOS répond et que tu peux te connecter.

### Étape 2 — Préparer le stockage
*Pourquoi :* séparer l'OS (NVMe) du stockage média (HDD).

- Le disque média `sda` (465.8 GB, **btrfs**) est monté sous `/DATA/.media/HDD-500GB`.
- Vérifier/initialiser ce volume via la section **Stockage** de ZimaOS. ⚠️ À VÉRIFIER : étapes GUI exactes selon ta version.

✅ **Vérifie que :** le volume média apparaît monté dans ZimaOS.

### Étape 3 — Installer les applications (app store)
*Pourquoi :* déployer les services conteneurisés sans écrire de `docker-compose` à la main.

Depuis l'**app store** ZimaOS, installer (versions réelles en place) :

| Application | Image | Rôle |
|-------------|-------|------|
| qBittorrent | `ghcr.io/hotio/qbittorrent:release-5.0.4` | Téléchargements |
| Home Assistant | `homeassistant/home-assistant:2025.11` | Domotique 🔄 |
| Pi-hole | `pihole/pihole:2025.11.1` | DNS ad-blocker 🔄 |
| Poste.io | `analogic/poste.io:2.5.11` | Serveur mail `elmzn.be` 🔄 |

> 🔄 = installé, **configuration en cours** (voir « Et après »).

✅ **Vérifie que :** les conteneurs apparaissent `Running` dans ZimaOS.

### Étape 4 — Partages réseau (SMB / NFS / ZeroTier)
*Pourquoi :* exposer le stockage aux autres machines et l'accès distant.

Services système actifs sur ZimaOS :

| Service | Rôle |
|---------|------|
| `smb` / `nmb` / `winbind` | Samba — partage Windows/Mac |
| `nfs-mountd` / `nfs-idmapd` | NFS |
| `zerotier-one` | VPN mesh (accès distant) |
| `rclone` | Sync/backup cloud |

> ℹ️ **Nuance NFS :** les volumes NFS du homelab sont exportés depuis **srv2** (ZFS), pas depuis ZimaOS. ZimaOS expose surtout du **Samba**.

✅ **Vérifie que :** `\\<IP-ZimaOS>` est accessible depuis un PC Windows/Mac (⚠️ À VÉRIFIER : IP).

### Étape 5 — Ajouter un disque de sauvegarde (4 To)
*Pourquoi :* une vraie sauvegarde doit vivre sur **un autre disque, dans une autre machine** que les données. Le dépôt Restic d'Immich était sur le même pool ZFS que les photos : il ne protégeait pas d'une panne de ce disque.

**5.1 — Alimenter et brancher le disque**

Le boîtier d'origine n'avait qu'un câble d'alimentation SATA (une seule tête) et un câble de données pour un disque. Sur la carte mère : 3 ports SATA de données, dont un libre, et un port d'alimentation `SATA_PWR`.

- Alimentation : **répartiteur d'alimentation SATA 1 vers 2**, branché au **bout du câble d'alimentation existant**, côté disques. Le connecteur de la carte mère n'est pas touché.
- Données : un câble SATA III vers le port libre.
- Consommation en plus : de l'ordre de 5 à 8 W en fonctionnement, un pic d'environ 15 à 25 W quelques secondes au démarrage. Très en dessous de ce que fournit l'alimentation d'un OptiPlex.

> ⚠️ **Ne remplace pas le câble de la carte mère par un câble « mini 6 broches » générique.** Le port `SATA_PWR` est un connecteur propriétaire Dell dont le brochage varie d'un modèle à l'autre. Plusieurs fiches de câbles du commerce excluent explicitement l'OptiPlex 7040 (elles visent des Inspiron, des Vostro ou d'autres boîtiers), et les câbles prévus pour le 7040 en tour utilisent un connecteur à 8 broches. Un répartiteur en bout de câble évite le sujet.

✅ **Vérifie que :** la machine démarre et que `lsblk` (en SSH) montre le nouveau disque.

```bash
lsblk -o NAME,SIZE,MODEL
```

🔎 Résultat attendu : une ligne `3.6T` avec le modèle du disque. ⚠️ Les noms (`sda`, `sdb`) peuvent changer après l'ajout d'un disque : se fier au modèle et à la taille, jamais au nom seul.

**5.2 — Contrôler la santé du disque**

```bash
sudo smartctl -H -A /dev/sdX     # remplacer sdX par le disque de 3.6T
```

🔎 Résultat attendu : `PASSED`, `Reallocated_Sector_Ct`, `Current_Pending_Sector` et `UDMA_CRC_Error_Count` à 0, `Power_On_Hours` proche de 0 pour un disque neuf.

> ℹ️ Sur un disque Seagate, `Raw_Read_Error_Rate` et `Hardware_ECC_Recovered` affichent une très grande valeur brute : c'est normal, ce n'est pas un compteur d'erreurs.

**5.3 — Activer le disque dans ZimaOS**

Interface web → **Paramètres → Stockage** → bannière **« Configurez vos nouveaux disques »** → **Activer** (pas « Combiner » : RAID/JBOD n'apporte rien avec un seul disque).

- Dans la liste, **vérifier le modèle et la capacité avec l'icône de détails avant de cliquer** : l'action s'appelle **« Activer (Formater tout) »** et efface le disque choisi.
- Nom du disque (ne peut plus être modifié ensuite) : `4To-HDD` ; système de fichiers proposé : **Btrfs**.

✅ **Vérifie que :** `4To-HDD` apparaît dans l'application **Files**, vide, avec environ 4 To disponibles. Écrire puis supprimer un petit fichier pour tester.

### Étape 6 — Sauvegarde d'Immich vers le NAS (Restic sur NFS)
*Pourquoi :* une 2ᵉ copie, indépendante de celle qui vit sur le pool ZFS. On garde l'ancien dépôt tel quel et on en crée un second.

**6.1 — Exporter un dossier du disque, à une seule machine**

Sur ZimaOS (SSH, `sudo`) : `<IP_VM_INTRANET>` = la VM qui exécute la sauvegarde.

```bash
sudo mkdir -p /media/4To-HDD/backups/immich
sudo chmod 700 /media/4To-HDD/backups
echo "/media/4To-HDD/backups <IP_VM_INTRANET>(rw,sync,no_subtree_check,no_root_squash)" | sudo tee -a /etc/exports
sudo exportfs -ra
sudo exportfs -v
```

`no_root_squash` est nécessaire parce que Restic tourne en root ; l'export n'est ouvert qu'à cette adresse.

✅ **Vérifie que :** depuis une autre machine, `showmount -e <IP_ZIMAOS>` liste `/media/4To-HDD/backups`, et que l'export **survit à un redémarrage de ZimaOS** (c'est le cas ici, à contrôler sur ta version).

**6.2 — Monter le partage sur la VM de sauvegarde**

Dans `/etc/fstab` de la VM (monté à la demande par le script, jamais au démarrage) :

```
<IP_ZIMAOS>:/media/4To-HDD/backups /mnt/zima-backups nfs4 noauto,nofail,_netdev,hard,timeo=600,retrans=2 0 0
```

```bash
mkdir -p /mnt/zima-backups && systemctl daemon-reload
mount /mnt/zima-backups && touch /mnt/zima-backups/immich/.test && rm /mnt/zima-backups/immich/.test && echo OK
```

**6.3 — Mot de passe du dépôt**

Générer un mot de passe long dans le gestionnaire de mots de passe, **puis** le déposer à la main dans un fichier lisible par root seul (il ne doit apparaître ni dans un script, ni dans un dépôt, ni dans un message) :

```bash
read -rs -p "Mot de passe Restic: " P; echo
umask 077; printf '%s' "$P" > /root/.restic-zima-pass; unset P
ls -l /root/.restic-zima-pass          # -rw-------
```

> ⚠️ **Sans ce mot de passe, la sauvegarde est inutilisable.** Le garder dans le gestionnaire de mots de passe.

**6.4 — Le script**

[`scripts/backup-immich-zima.sh`](../../scripts/backup-immich-zima.sh) sauvegarde, dans le dépôt Restic du NAS : le dump PostgreSQL d'Immich, la configuration (`/srv/intranet`) et les photos. Rétention : 7 jours, 4 semaines, 3 mois. Il :

- **sort sans erreur** si le NAS ou les photos sont injoignables (les machines sont parfois éteintes) ;
- monte le partage lui-même et le démonte à la fin ;
- limite l'envoi vers le NAS à ~20 Mo/s (`--limit-upload`, variable `LIMIT_KIB`) pour ne pas saturer la machine NAS ;
- retire les verrous périmés (`restic unlock`) et refuse de se lancer deux fois en même temps (`flock`).

```bash
install -m 700 scripts/backup-immich-zima.sh /root/scripts/
# renseigner NAS_IP (en tête du script ou en variable d'environnement), puis un 1er lancement détaché :
systemd-run --unit=backup-immich-zima-first --setenv=HOME=/root /root/scripts/backup-immich-zima.sh
tail -f /var/log/backup-immich-zima.log
```

⏱️ La première sauvegarde de ~670 Go a pris **environ 9 heures** sur ce matériel (dont un arrêt, voir Dépannage). Les suivantes ne copient que les changements.

**6.5 — Vérifier, vraiment**

```bash
export RESTIC_REPOSITORY=/mnt/zima-backups/immich/restic-immich RESTIC_PASSWORD_FILE=/root/.restic-zima-pass
mount /mnt/zima-backups
restic snapshots --compact
restic check
restic dump latest immich-postgres.sql --tag database | head -n 3
F=$(restic ls latest --tag photos | grep -i '\.jpg$' | sed -n 5p)
restic restore latest --tag photos --target /tmp/restore-test --include "$F"
cmp "/tmp/restore-test$F" "$F" && echo IDENTIQUE
rm -rf /tmp/restore-test; umount /mnt/zima-backups
```

✅ **Vérifie que :** `restic check` répond `no errors were found`, que le dump SQL commence par `-- PostgreSQL database dump`, et que la photo restaurée est identique à l'originale. Une sauvegarde jamais restaurée n'est pas une sauvegarde.

**6.6 — Lancement automatique, une fois par mois**

Le NAS et la machine des photos ne sont pas allumés en permanence, et les médias ne changent pas tous les jours. Plutôt qu'une heure fixe, la sauvegarde **démarre toute seule dès que tout est allumé et qu'elle est due** :

- [`scripts/backup-immich-zima-auto.sh`](../../scripts/backup-immich-zima-auto.sh) ne fait rien tant que la dernière sauvegarde **réussie** (date écrite par le script dans `/var/lib/backup-immich-zima.last-ok`) a moins de 28 jours.
- Il est lancé par `cron` toutes les 30 minutes sur la VM : sans effet la plupart du temps, il démarre la sauvegarde dans la demi-heure qui suit l'allumage des deux machines. Si l'une manque, le script de sauvegarde sort sans erreur et recommence au tour suivant.

```bash
install -m 700 scripts/backup-immich-zima-auto.sh /root/scripts/
echo 2026-12-10 > /var/lib/backup-immich-zima.last-ok     # date de la dernière sauvegarde réussie
( crontab -l; echo '*/30 * * * * HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /root/scripts/backup-immich-zima-auto.sh' ) | crontab -
```

Il reste à **penser à allumer les machines** : un rappel sur le PC (tâche planifiée, fenêtre « allume le serveur et le NAS » quand la dernière sauvegarde a plus de 30 jours, relancée tous les 3 jours, puis « sauvegarde faite, tu peux éteindre ») évite d'oublier. Il lit la date de dernière sauvegarde sur la VM quand elle est joignable.

## 🧰 Exploitation / accès

```bash
# SSH (admin)
ssh admin@<IP-ZimaOS>           # ⚠️ À VÉRIFIER : IP

# Partage Samba depuis Windows/Mac
\\<IP-ZimaOS>
```

## ✅ Test final

Depuis un PC du LAN : monter le partage Samba `\\<IP-ZimaOS>` et y écrire un fichier test → il doit apparaître sur le volume média ZimaOS.

## 🆘 Dépannage

| Symptôme | Cause probable | Fix |
|----------|----------------|-----|
| Partage Samba injoignable | Service `smb` arrêté / IP erronée | Vérifier l'IP, l'état du service dans ZimaOS |
| App `Running` mais inaccessible | Port non publié / config incomplète | Vérifier le mapping de ports dans l'app store |
| Pendant la 1ʳᵉ grosse copie : interface ZimaOS, ping puis NFS ne répondent plus, `nfs: server ... not responding` côté client | La machine NAS se fige sous la charge d'écriture continue (cause exacte non identifiée : le journal du noyau précédent ne montre rien) | Redémarrage au bouton. Relancer avec `--limit-upload` (~20 Mo/s) : la 2ᵉ passe est allée au bout sans nouveau blocage |
| `restic check` : `pack ... does not exist` après un arrêt brutal du NAS | Un paquet écrit au moment du plantage manque, alors que l'index le référence | `restic repair index` (ne supprime aucune donnée), puis `restic check` ; relancer la sauvegarde : seul ce qui manque est réécrit |
| Un `df`/`du` sur le partage ou un `qm guest exec` reste bloqué | Montage NFS `hard` d'un NAS occupé ou arrêté | Éviter `df`/`du` sur le partage pendant une sauvegarde ; donner un `--timeout` à `qm guest exec` (30 s par défaut) |

## ➡️ Et après (config en cours)

- [ ] Configurer **Pi-hole** (DNS + DHCP LAN)
- [ ] Configurer **Home Assistant** (domotique)
- [ ] Configurer **Poste.io** (serveur mail `elmzn.be`)
- [x] Disque de sauvegarde 4 To + export NFS dédié + 1ʳᵉ sauvegarde Immich vérifiée (étapes 5 et 6)
- [x] Sauvegarde Immich vers le NAS lancée automatiquement une fois par mois (étape 6.6) + rappel sur le PC
- [x] Copie des sauvegardes du coffre de mots de passe sur ce disque (dossier d'export séparé, réservé à `srv2`)
- [ ] Sauvegarder aussi les invités Proxmox du Beelink sur ce disque
- [ ] Configurer **rclone** vers le cloud (Backblaze B2 ?)
- Accès distant déjà possible via le [VPN WireGuard](vpn-wireguard-subnet-router.md).
