# Quelle machine pour un serveur Minecraft moddé à la maison ?

Recherche documentaire du 26/12/2026. But : savoir quelles machines les gens utilisent pour héberger un serveur moddé chez eux, et la fluidité obtenue, pour situer notre i7-6700 avant un éventuel achat.

## En bref

- **La vitesse d'un cœur compte plus que le nombre de cœurs** : la boucle de jeu tourne sur un seul. Un serveur EPYC à 12 cœurs tombe à 10 TPS là où sa faiblesse est justement le mono-cœur (voir le tableau).
- **La RAM dépend du modpack**, pas du processeur. En donner plus ne corrige pas un processeur trop lent ; un tas trop petit sature et provoque de longs gels.
- **Un seul mod ou montage en jeu peut ruiner la fluidité**, même sur une grosse machine récente. C'est la cause la plus fréquente dans les cas réels.
- **La génération de chunks (exploration) est le pire moment** : c'est là que le processeur se voit le plus.
- **Aucune comparaison contrôlée de processeurs sur un même modpack n'a été trouvée.** Les retours sont des témoignages, pas des essais rigoureux, et les relevés chiffrés (MSPT) sont rares.

## Lire la fluidité

Le serveur vise 20 ticks par seconde (TPS), soit **50 ms par tick**. Sous 50 ms il suit ; au-delà il ralentit. Regarder le temps par tick (MSPT) et ses pics : le TPS peut afficher 20 alors que certains ticks dépassent 50 ms. Les baisses d'images par seconde à l'écran sont un autre problème, qui vient en général du PC du joueur.

## Mesures réelles trouvées

Classé du plus modeste au plus puissant. Ce n'est **pas** un comparatif : modpacks et conditions diffèrent à chaque ligne.

| Machine | RAM / tas | Joueurs | Modpack + version | TPS / MSPT | Mesure (fiabilité) |
|---|---|---|---|---|---|
| Intel i5-4460, DDR3, HDD + swap | 16 Go | n/d | Forge 1.20.1, 180+ mods | pas de chiffre ; **RAM saturée → « injouable »**, gels d'environ 100 s | observation ([fil](https://www.answeroverflow.com/m/1384472848516780083)) — faible |
| **Intel i7-6700** (OptiPlex), 2 HDD RAID 1 | 24 Go / 10 Go | n/d | non précisé, distance de rendu 40 | **16–18 TPS** pendant un gros chargement de chunks | TPS de l'admin ([fil](https://www.answeroverflow.com/m/1271586544922398720)) — moyenne, **même processeur que nous** |
| **Notre serveur** : i7-6700, LXC 4 cœurs | 8 Go / 6 Go | **0** | Fushia, Forge 1.20.1 | 5–6 ms, 20 TPS | panneau — ne dit rien de la charge réelle |
| Intel N100 (mini PC) | 8 Go | 3–4 | GT New Horizons | **20 TPS** tenus | témoignage ([fil](https://www.answeroverflow.com/m/1271586544922398720)) — moyenne ; ⚠️ GTNH est très optimisé, d'autres signalent un N100 à la peine sur un pack de 100+ mods moins optimisé |
| AMD Ryzen 5 3600 | 16 Go | 3–5 | ATM9 | stable 24 h/24 ; ralentit à l'exploration rapide | retour ([fil](https://github.com/AllTheMods/ATM-9/issues/660)) — moyenne |
| Xeon E5-2697 v3 (2014) **vs** CPU ARM Ampere | — | — (prégénération) | **même pack ~130 mods**, Forge 1.20.1 | **~17 chunks/s vs 2 chunks/s** | Chunky ([fil](https://www.answeroverflow.com/m/1366074250490019901)) — seule comparaison « même pack, 2 CPU » trouvée |
| **Intel i7-10700K**, 8c/16t | 32 Go / 16 Go | 2–5 | Forge 1.20.1, **~310 mods** | **médian 107 ms, 95e 128 ms, max 665 ms ; 7–9 TPS** | spark health ([fil](https://www.answeroverflow.com/m/1429172741222961253)) — bonne ; en difficulté dès 2 joueurs, mais CPU peu chargé (config à revoir) |
| **Intel i7-12700K**, DDR5, NVMe | 6→8 Go de tas | 3 | custom ~100 mods, Forge 1.20.1 | **20 → 5 TPS** en 1 h, puis **20 TPS stables** après retrait du mod fautif | spark ([fil](https://www.answeroverflow.com/m/1429172741222961253)) — bonne, cause isolée (fuite mémoire Valkyrien Skies) |
| Intel i9-12900HK (bridé 8 threads) | 12 Go | 8–10 puis 17 | **Fabric** 1.20.1 | **MSPT 70–80** à 8–10 ; « presque aucun souci » jusqu'à 17 après mods d'optimisation | ([fil](https://www.answeroverflow.com/m/1364703104989265941)) — moyenne |
| AMD Ryzen 9 5950X (4 vCPU) | 16 Go | 7–9 | Forge 1.20.1, **290 mods** | **20 TPS / 20,5 ms** sans le mod fautif → **8,5 TPS / 106 ms** avec Dynamic Lights | spark ([ticket](https://github.com/Tschipcraft/dynamiclights/issues/112)) — bonne, cause isolée |
| AMD EPYC 7H12, **12 vCPU** | 32 Go | n/d | Forge 1.20.1, 180 mods | **~10 TPS** à l'exploration, malgré ModernFix/FerriteCore/C2ME/Radium | retour — la cause pointée est le **mono-cœur faible** de cet EPYC |
| Serveur GregTech (Forge 47.4.13, Create) | — | 0 | pack GT | **57 ms/tick → 9,5 ms** en retirant 2 blocs mal réglés | spark ([ticket](https://github.com/TerraFirmaGreg-Team/Modpack-Modern/issues/5400)) — montage en jeu |
| Serveur avec Create (Forge 1.18.2) | — | — | — | TPS/MSPT effondrés par des centaines de milliers d'objets ; rétablis en supprimant la zone | ([ticket](https://github.com/Creators-of-Create/Create/issues/5734)) — construction du joueur |
| Intel i7-6700 (VM 4 vCPU) | 12 Go | 40 robots | Paper **sans mods** | 23 ms en moyenne (pics 81 ms) ; 10 robots = 5,3 ms | essai ([article](https://computingforgeeks.com/best-hardware-minecraft-server/)) — sans mods, non comparable à un pack |

## Le mod avant le matériel

Dans presque tous les cas réels, la chute de fluidité venait **d'un mod ou d'un montage en jeu**, pas de la machine :

- un i7-12700K (processeur ~1,8× plus rapide que le nôtre en mono-cœur) tombé à 5 TPS avec 3 joueurs à cause d'**une seule fuite mémoire** ;
- Dynamic Lights multipliant le temps par tick par 5 sur un Ryzen 9 5950X ;
- deux blocs mal réglés faisant passer un serveur de 9,5 à 57 ms ;
- un serveur à ~10 TPS revenu à un TPS parfait après avoir retiré le mod **Origins++** ;
- des entités (mobs, lune rouge) ou une ferme automatique saturant le tick.

À chaque fois, l'outil **`spark`** a trouvé le coupable. **Conclusion : mesurer et chercher le coupable avant d'acheter.**

## Situer notre i7-6700 (puissance brute, pas une mesure Minecraft)

Scores mono-cœur PassMark (cpubenchmark.net, décembre 2026). C'est un **calcul** à partir des scores, pas un relevé en jeu : il suppose que le travail ne dépend que du processeur, ce qui est faux pour la RAM et le disque.

| Processeur | Mono-cœur | Gain vs i7-6700 | Un tick de 45 ms deviendrait… |
|---|---|---|---|
| **i7-6700** (le nôtre, 2015) | 2 274 | — | 45 ms |
| Ryzen 5 5600 | 3 254 | +43 % | ~31 ms |
| Intel i5-12400 | 3 466 | +52 % | ~30 ms |

L'i5-14400 envisagé est d'une génération plus récente encore, donc au-dessus de ces deux-là. Un **N100/N305 n'est pas une amélioration** : aucun retour moddé réel favorable, seulement du marketing.

## Ce que ça veut dire pour notre serveur

- L'i7-6700 est ancien mais **rien ne prouve qu'il nous limite** : nos seuls chiffres sont à 0 joueur. Un autre i7-6700 tenait un serveur moddé, avec des baisses à l'exploration.
- **La RAM est probablement la limite la plus proche, avant le processeur** : 6 Go de tas pour 200+ mods et jusqu'à 20 joueurs est peu (le cas 310 mods et le cas 350 mods avaient la RAM pleine). Piste à essayer d'abord : passer le conteneur à 12 Go et le tas à 8 Go, en gardant 2 Go de marge et **zéro swap**.
- **Mesurer avant d'acheter**, avec des joueurs et un combat de boss (bouton « Mesurer » du panneau, ou `spark`) :
  - sous 40 ms : le serveur suit, ne rien changer ;
  - 40 à 50 ms : peu de marge ;
  - au-dessus de 50 ms : chercher d'abord le mod/les entités avec `spark`, puis seulement changer de processeur.
- Pré-générer la carte (mod `Chunky`, personne en ligne) réduit la charge à l'exploration.

## Mesurer avec spark

Installer `spark` côté serveur, puis lors d'une vraie soirée :

```
/spark tps
/spark health
/spark profiler start --timeout 300
/spark profiler start --only-ticks-over 60 --timeout 600
/spark gc
```

Repère : 50 ms par tick est le budget pour tenir 20 TPS. Garder les rapports pour comparer avant/après un changement de processeur ou de RAM.

## Limites de cette recherche

- **Reddit (r/admincraft, r/feedthebeast, r/allthemods) n'a pas pu être lu directement** par les outils de recherche. Les retours ci-dessus viennent surtout du Discord Admincraft archivé (answeroverflow) et de tickets GitHub.
- Les rapports `spark` liés (qui contiennent le processeur exact et le MSPT détaillé) n'ont pas été ouverts : certaines lignes « n/d » pourraient être complétées en les ouvrant.
- Plusieurs réponses n'ont été vues qu'en extrait (le i7-6700 à 16–18 TPS, le N100, les distances de vue) ; dates Discord estimées.
- Aucune mesure fiable pour les mini PC à petit processeur sur un pack Forge lourd.
- Les scores PassMark ne sont pas des mesures Minecraft. Les seuils 40/50 ms sont des repères d'usage, pas une norme.
- Sources écartées : blogs d'hébergeurs et comparatifs d'achat (chiffres sans méthode, à visée commerciale).
