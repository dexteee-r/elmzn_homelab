# Journal de bord — Disque de sauvegarde 4 To dans le NAS ZimaOS — 9 et 10 décembre 2026

## Objectif

Donner au homelab une **vraie sauvegarde** des photos Immich : sur un autre disque, dans une
autre machine. Jusqu'ici, le dépôt Restic d'Immich vivait sur le même pool ZFS que les photos
(voir « Limite connue » du README). On ajoute un disque de 4 To dans le NAS ZimaOS (un Dell
OptiPlex 7040) et on y envoie une 2ᵉ copie, sans toucher à l'ancienne.

Le pas-à-pas reproductible est dans [`docs/tutos/nas-zimaos.md`](../tutos/nas-zimaos.md)
(étapes 5 et 6) ; ce journal raconte ce qui s'est réellement passé.

---

## 1. Brancher le disque — le piège de l'alimentation

- Constat à l'ouverture du boîtier : 3 ports SATA de données sur la carte mère (un libre), un
  port d'alimentation `SATA_PWR`, et **un seul câble d'alimentation à une tête**.
- Première idée : un câble « mini 6 broches vers plusieurs SATA » trouvé dans le commerce.
  Lecture des fiches : aucune ne cite l'OptiPlex 7040. L'une l'**exclut explicitement**,
  d'autres visent des Inspiron, des Vostro ou d'autres boîtiers ; les câbles annoncés pour le
  7040 en tour ont un connecteur **8 broches**, pas 6. Le port est propriétaire Dell et son
  brochage varie : un mauvais câble peut abîmer la carte mère.
- **Décision :** un simple **répartiteur d'alimentation SATA 1 vers 2** au bout du câble
  existant. Le connecteur de la carte mère n'est pas concerné, donc aucun risque de brochage.
- La puissance n'est pas un sujet : un disque de plus consomme 5 à 8 W en marche, avec un pic
  de 15 à 25 W au démarrage.

## 2. Activer le disque

- Le disque est reconnu : bannière « Configurez vos nouveaux disques » dans ZimaOS.
- Choix **Activer** (un seul disque) plutôt que **Combiner** (RAID/JBOD).
- Avant de formater : modèle, capacité, état et température vérifiés avec l'icône de
  détails, parce que le bouton s'appelle « Activer (Formater tout) ».
- Résultat : volume `4To-HDD`, **Btrfs**, monté sous `/media/4To-HDD`. Test d'écriture OK.
- SMART : `PASSED`, 0 secteur réalloué, 0 secteur en attente, 0 erreur de câble.

## 3. Export NFS et dépôt Restic

- ZimaOS fait tourner un serveur NFS mais n'exportait rien (`/etc/exports` vide).
- Export de `/media/4To-HDD/backups` à **une seule machine** (la VM qui lance la
  sauvegarde). L'export a survécu au redémarrage de ZimaOS (à re-vérifier si la version change).
- Dépôt Restic neuf, mot de passe généré dans le gestionnaire de mots de passe puis déposé
  à la main par l'utilisateur sur la VM (jamais écrit dans un script, un dépôt ou un
  message).
- Script : [`scripts/backup-immich-zima.sh`](../../scripts/backup-immich-zima.sh).

## 4. La première sauvegarde ne s'est pas passée comme prévu

| Heure | Événement |
|-------|-----------|
| 9/12, 21:54 | Lancement. Base de données et configuration sauvegardées tout de suite ; puis ~670 Go de photos. |
| 10/12, ~00:51 | ~40 % lus. Restic a pourtant arrêté de progresser (+1 Ko en une heure). |
| 10/12, ~01:57 | `nfs: server ... not responding` en boucle côté client ; **ZimaOS ne répond plus** au ping, au web ni au NFS. |
| Après | Redémarrage de ZimaOS **au bouton** (interface et SSH inaccessibles). |

Après le redémarrage :

- **Disque sain** (SMART identique) et **export NFS toujours présent**.
- **Cause du blocage : non identifiée.** Le journal du noyau du démarrage précédent s'arrête
  au formatage du disque, sans erreur. Hypothèse (non prouvée) : surcharge d'entrées/sorties
  d'un petit PC (i5-6500, disque 5400 tr/min) soumis à une écriture continue de plusieurs
  centaines de Go.
- `restic check` : **1 paquet manquant** (référencé par l'index, absent du disque, perdu dans
  le plantage). `restic repair index` l'a retiré de l'index, sans supprimer aucune donnée ;
  `restic check` ensuite : 0 erreur.
- **93 Go** de photos déjà écrits étaient conservés : Restic les réutilise sans les réécrire
  (il relit tout, mais n'écrit que ce qui manque).

**Relance** avec `--limit-upload` (~20 Mo/s) et nettoyage des verrous périmés : la passe est
allée au bout **sans nouveau blocage**, en ~8 h 45. Si le NAS se figeait de nouveau, il
faudrait envisager une piste matérielle (mémoire, alimentation, câble).

## 5. Vérification finale (10/12)

| Contrôle | Résultat |
|----------|----------|
| Snapshots | base de données, configuration, photos (670,3 Go, 52 853 fichiers) |
| `restic check` | aucune erreur |
| Dump PostgreSQL | lisible (`-- PostgreSQL database dump`) |
| Restauration d'une photo | identique à l'originale (`cmp`) |

---

## Pièges rencontrés (à réutiliser)

- Un câble d'alimentation propriétaire Dell ne se choisit pas sur un titre d'annonce : lire
  les modèles **exclus**, ou contourner (répartiteur en bout de câble).
- Les noms de disques (`sda`, `sdb`) changent quand on ajoute un disque : se fier au modèle et
  à la taille. Vérifier **avant** de cliquer sur une action qui formate.
- Une grosse copie initiale vers un petit NAS : **limiter le débit** dès le départ.
- Après un arrêt brutal du NAS : `restic check`, puis `restic repair index` si un paquet manque.
- Pendant une sauvegarde, éviter `df`/`du` sur le partage NFS (montage `hard`) : la commande
  reste bloquée. Pour `qm guest exec`, passer un `--timeout` (30 s par défaut).
- Estimer l'avancement de Restic : lire `rchar` dans `/proc/<pid>/io` (octets lus) et le
  comparer à la taille de la source. Les 1ʳᵉˢ minutes d'une reprise vont très vite (données
  déjà stockées), l'estimation se stabilise ensuite.

## Reste à faire

- ✅ Planification (fait le soir du 10/12) : le NAS et la machine des photos sont éteints la
  nuit, et les médias n'arrivent qu'environ une fois par mois. Plutôt qu'une heure fixe, un
  `cron` toutes les 30 minutes lance la sauvegarde seulement si la dernière réussie a plus de
  28 jours ; elle démarre donc dans la demi-heure qui suit l'allumage des deux machines. Un
  rappel sur le PC invite à les allumer (voir l'étape 6.6 du tuto).
- Sauvegarder aussi les invités Proxmox du Beelink et le coffre de mots de passe sur ce disque.
- Le disque de 500 Go n'a pas été touché.
