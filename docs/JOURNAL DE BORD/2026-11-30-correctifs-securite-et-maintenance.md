# Journal de bord — Correctifs de sécurité et maintenance — du 20 au 30 novembre 2026

## Objectif

Appliquer les correctifs de sécurité publiés en novembre sur les services exposés et sur
les deux hôtes Proxmox, puis faire un peu de maintenance (sauvegardes, supervision,
portail).

Même règle partout : **simuler avant d'appliquer**, garder un moyen de revenir en
arrière, vérifier le service après, et ne supprimer les copies de repli qu'une fois le
service validé à l'usage.

---

## 20 novembre — failles applicatives

| Service | Version avant → après | Raison |
|---------|-----------------------|--------|
| Checkmk (LXC 108) | 2.5.0p12 → **2.5.0p20** | CVE-2026-121374 (critique, 9.4), agent spécial Kubernetes. Tous les sites sont concernés, même sans Kubernetes. |
| Nginx Proxy Manager (`vm-extranet`) | 2.14.0 → **2.17.1** | CVE-2026-40519 (exécution de code, compte authentifié), CVE-2026-50892 (clé TLS), « nginx2root » |
| wg-easy (LXC 103) | 15.4.0 → **15.5.0** | Mise à jour appliquée dans la même passe |
| Ancien portfolio (`lxc-web`) | Next.js 16.2.4 → **16.4.6** (sharp 0.35.5) | Correctifs de sécurité. Build fait dans une copie, puis bascule. |

### nginx « nginx2root » (avis F5 du 18/11, 5 CVE, corrigé en 1.30.7 / 1.31.9)

| Où | Version corrigée |
|----|------------------|
| Nginx Proxy Manager | image 2.17.1 (d'après ses notes de version) |
| `lxc-web` (Ubuntu 24.04) | `1.24.0-2ubuntu7.21` |
| `mytcg` (Debian 13) | `1.26.3-3+deb13u11` |
| `watchlist`, conteneur web | image `nginx:1.30-alpine` (1.30.7), `nginx -t` fait avant déploiement |

Les distributions rétroportent les correctifs : `nginx -v` ne prouve rien, il faut lire
le changelog du paquet.

---

## 27 novembre — `srv2` et ses invités

| Cible | Résultat |
|-------|----------|
| Nginx Proxy Manager (`vm-intranet`) | 2.15.1 → **2.17.1** ; renouvellement du certificat wildcard (DNS-01 OVH) validé avec `certbot renew --dry-run` |
| VM `vm-intranet` | 41 paquets mis à jour + 1 nouveau, noyau 6.12.118, Docker 29.10.1 |
| LXC `nomad` | 13 paquets, dont le correctif de sécurité nginx |
| LXC `filestore` | 7 paquets |
| Hôte `srv2` | 78 mis à jour + 10 nouveaux : **PVE 9.3.1**, `qemu-server` 9.2.24, noyau **7.0.14-30**, redémarré |

Aucune suppression de paquet. Après redémarrage : aucun service en échec, ZFS sain,
montages NFS en place, Immich 3.2.4 répond, adresses intranet identiques à l'avant.
Le conteneur Minecraft, éteint, n'a pas été mis à jour ce jour-là.

L'avis Proxmox PSA-2026-00088-1 (`qemu-server` ≥ 9.2.15, `libpve-storage-perl` ≥ 9.1.15,
`libpve-guest-common-perl` ≥ 6.0.7) est couvert sur les deux hôtes.

### Sauvegardes du Beelink

Le job hebdomadaire (`keep-last=2`) supprimait aussi l'historique du coffre de mots de
passe. Il **exclut désormais** le LXC Vaultwarden (sauvegardé par son job quotidien,
7 jours + 4 semaines) et le LXC n8n (éteint, archive trop grosse pour le disque local).
Si n8n est rallumé, le remettre dans le job après avoir vérifié la place.

---

## 30 novembre — Beelink et portail

- Hôte `pve-extranet` : 75 paquets mis à jour + 10 nouveaux, 0 suppression. **PVE 9.2.26
  → 9.3.1**, `qemu-server` 9.2.24, `pve-qemu-kvm` 11.1.3-4, `libpve-storage-perl` 9.1.26.
  Sauvegarde du 29/11 vérifiée avant de commencer. Invités et sites identiques avant et
  après. Cache APT vidé (1,5 Go).
- **Redémarrage** : noyau **7.0.14-31** actif, SSH revenu en 71 s, aucun service en
  échec, tous les invités à démarrage automatique revenus. Les VM de labo, éteintes
  proprement avant, ne redémarrent pas seules.
- **Place sur le disque système** : l'avant-dernière sauvegarde de n8n supprimée (après
  contrôle de la plus récente avec `zstd -t`) et les 3 noyaux 6.17 retirés (les 7.0.14-20
  et -28 restent en repli). `/` passe de **91 % à 76 %**.
- **Convertisseur vidéo/audio** : le port de l'application est désormais réservé au
  reverse proxy et à Checkmk (nftables dans le LXC), vérifié aussi après redémarrage.
- Portail `home.elmzn.be` : ajout d'un favicon ; Vaultwarden passe de « en
  configuration » à un lien avec pastille d'état en direct.
- Checkmk : deux vérifications pour le convertisseur vidéo/audio, une sur le nom public
  (réponse `401` attendue : le mot de passe est bien demandé) et une directe sur
  `/api/health` de l'application.

---

## Procédure reproductible

```bash
# Hôte Proxmox : simuler, puis appliquer dans une unité détachée
apt-get update
apt-get -s dist-upgrade | grep -E '^(Remv|[0-9]+ upgraded)'   # 0 suppression attendue
systemd-run --unit=maj --wait --collect --setenv=DEBIAN_FRONTEND=noninteractive \
  /bin/sh -c 'apt-get -y -o Dpkg::Options::=--force-confdef \
  -o Dpkg::Options::=--force-confold dist-upgrade > /root/maj.log 2>&1'

# Contrôles
apt-get check ; systemctl is-system-running ; systemctl --failed
uname -r ; ls /boot | grep vmlinuz        # nouveau noyau en attente ?

# Checkmk Community : le site doit être arrêté avant la mise à jour
omd stop <site>
omd -V <version>.community update --pre-flight abort --skeleton abort \
  --confirm-version --confirm-edition <site>
omd start <site>
```

---

## Pièges rencontrés

- **`omd update`** refuse de tourner si le site est démarré, et l'option `-f` est
  incompatible avec `--confirm-version` / `--confirm-edition`.
- **`docker compose pull` sans nom de service** mettrait aussi à jour les images en
  `:release` (Immich). Pour NPM seul : `docker compose pull npm` puis
  `docker compose up -d npm`.
- **Snapshot impossible sur un LXC avec montage bind** (`snapshot feature is not
  available`) : utiliser `vzdump <id> --mode snapshot` (les montages bind sont exclus).
- **Certificat DNS-01** : avant de changer de version de NPM, lire les notes sur les
  greffons DNS de Certbot, puis tester avec `--dry-run`.
- **Application derrière un reverse proxy** : le mot de passe posé sur le proxy ne
  protège pas le port de l'application sur le réseau local. Le restreindre sur la
  machine elle-même, en laissant `lo` ouvert pour le contrôle de santé local :

```nft
# /etc/nftables.conf, dans la chaine input (valider avec : nft -c -f /etc/nftables.conf)
iifname "lo" accept
tcp dport 8000 ip saddr { <IP_VM_EXTRANET>, <IP_LXC_MONITORING> } accept
tcp dport 8000 drop
```

---

## Reste à faire

- Copie des sauvegardes du coffre de mots de passe hors du Beelink.
