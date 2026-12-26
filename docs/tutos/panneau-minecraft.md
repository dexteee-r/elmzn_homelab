# 🧩 Panneau web Minecraft et copie des mondes sur le NAS

> **Ce que tu obtiens :** une page web pour piloter le serveur Minecraft (démarrer, sauvegarder, mettre à jour, gérer les joueurs, mesurer le lag, recevoir des alertes) et des sauvegardes copiées sur une deuxième machine.

| | |
|---|---|
| 🎯 Résultat | `mc.intranet.elmzn.be` (réseau local ou VPN, avec mot de passe) |
| 📊 Niveau | Avancé |
| 🧩 Pré-requis | [Serveur Minecraft](serveur-minecraft.md), reverse proxy interne, [NAS ZimaOS](nas-zimaos.md) |

> ⚠️ Le code du panneau n'est **pas** dans ce dépôt. Cette page décrit son architecture et son exploitation.

## 🗺️ Ce qui est construit

```
navigateur (LAN / VPN)
   └─ reverse proxy interne (HTTPS, certificat *.intranet.elmzn.be)
        └─ LXC panneau-minecraft (203) : page web FastAPI, port 8787
             └─ SSH avec une clé bridée → hôte srv2
                  └─ liste fermée de commandes → LXC Minecraft (200)

srv2  /data-pool/minecraft-backups ──(toutes les 30 min)──► NAS ZimaOS, disque 4 To
```

| Conteneur | Ressources | Démarrage auto |
|---|---|---|
| `panneau-minecraft` (203) | 1 cœur, 512 Mo, 4 Go, Debian 12, non privilégié | oui |
| `minecraft-cobblemon` (200) | 4 cœurs, 8 Go, sans swap, 50 Go, non privilégié | non (à la demande) |

## 🔒 Sécurité

- La page n'accepte que les requêtes venant du reverse proxy, demande un mot de passe (stocké haché) et limite les essais.
- La clé SSH du conteneur ne peut lancer **qu'un seul programme** sur l'hôte (`command=` et `restrict` dans `authorized_keys`), qui n'accepte qu'une liste fermée d'opérations et des noms validés.
- Le mot de passe, le jeton GitHub et le webhook Discord sont saisis par l'administrateur et restent dans un fichier lisible par root seul.
- La console du serveur est un tube local (`/run/minecraft.stdin`, root seul) : **pas de RCON, aucun port réseau en plus**.

## 🎛️ Ce que fait le panneau

| Fonction | Détail |
|---|---|
| État | conteneur, serveur, joueurs, mémoire Java, disque, version du mod |
| Actions | démarrer, redémarrer, arrêter, changer de modpack, éteindre le conteneur (confirmation si des joueurs sont en ligne) |
| Mise à jour du mod | téléchargement depuis le dépôt privé du modpack, vérification de l'empreinte, sauvegarde puis installation |
| Sauvegardes | manuelle, automatique, restauration |
| Joueurs | liste blanche, droits admin, expulsion, message en jeu |
| Lag | temps par tick (`forge tps`), relevé toutes les 5 min quand des joueurs sont connectés |
| Alertes Discord | nouvelle version, plantage, arrêt, copie NAS datant de plus de 3 jours |

## 💾 Sauvegardes

1. **Sur srv2** : une tâche horaire archive le monde du modpack actif s'il a changé et que personne ne joue, au plus une fois par jour. 7 sauvegardes automatiques gardées par modpack.
2. **Sur le NAS** : toutes les 30 min, les archives sont copiées dans `fichiers/minecraft-sauvegardes` (14 gardées par modpack), à débit limité. La copie n'a lieu que si le NAS est allumé **et** son service NFS démarré (démarrage manuel, choix assumé).

```bash
systemctl list-timers 'minecraft*'          # sur srv2
journalctl -u minecraft-backup
journalctl -u minecraft-copie-nas
cat /data-pool/minecraft-backups/.derniere-copie-nas
```

⚠️ **Pas encore vérifié :** une restauration à partir de la copie du NAS.

## 🧰 Exploitation

```bash
pct exec 203 -- journalctl -u panneau                        # journal de la page
ssh -t root@<IP_SRV2> pct exec 203 -- bash /opt/panneau/configurer.sh          # mot de passe et jeton
ssh -t root@<IP_SRV2> pct exec 203 -- bash /opt/panneau/configurer-alertes.sh  # webhook Discord
```

Dans le reverse proxy, ajouter `proxy_read_timeout 1800s;` et `proxy_send_timeout 1800s;` : une mise à jour ou une restauration dure plusieurs minutes.

La box ne résout pas les noms `*.intranet` : sur le PC, ajouter `<IP_VM_INTRANET> mc.intranet.elmzn.be` au fichier `hosts`.

## 🆘 Dépannage

| Symptôme | Cause probable | Fix |
|---|---|---|
| 502 à l'ouverture | service pas encore configuré ou arrêté | lancer `configurer.sh`, lire le journal |
| « console pas encore activée » | tube de console absent | lancer `activer-console.sh` sur srv2, personne en ligne (redémarre le serveur) |
| Copie NAS « jamais » ou ancienne | NAS éteint ou NFS arrêté | allumer le NAS, `systemctl start nfs-server` dessus |
| Accents remplacés par `?` en jeu | Java sans réglage de langue | `Environment=LANG=C.UTF-8` dans le service |
