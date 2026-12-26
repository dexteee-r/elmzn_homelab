# Quelle machine pour un serveur Minecraft moddé à la maison ?

Recherche documentaire du 26/12/2026. But : savoir quelles machines les gens utilisent et avec quelle fluidité.

## En bref

- **La vitesse d'un cœur compte plus que le nombre de cœurs** : la boucle de jeu tourne sur un seul. Toutes les sources concordent.
- **La RAM dépend du modpack**, pas du processeur. En donner plus ne corrige pas un processeur trop lent.
- **Un seul mod peut ruiner la fluidité**, même sur une grosse machine (voir plus bas).
- **Les relevés chiffrés de machines de joueurs sont rares.** Je n'ai trouvé aucune base comparant des processeurs en temps par tick sur un même modpack.

## Lire la fluidité

Le serveur vise 20 ticks par seconde (TPS), soit **50 ms par tick**. Sous 50 ms il suit ; au-delà il ralentit. Regarder le temps par tick (MSPT) et ses pics : le TPS peut afficher 20 alors que certains ticks dépassent 50 ms. Les baisses d'images par seconde à l'écran sont un autre problème, qui vient en général du PC du joueur.

## Mesures réelles trouvées

| Machine | Situation | Résultat | Limite |
|---|---|---|---|
| AMD Ryzen 9 5950X (4 vCPU), 16 Go, Forge 1.20.1, 290 mods ([ticket GitHub](https://github.com/Tschipcraft/dynamiclights/issues/112)) | 7 joueurs, sans le mod fautif | 20,0 TPS, 20,5 ms médian | un seul rapport d'utilisateur |
| La même machine | 9 joueurs, avec le mod Dynamic Lights | 8,5 TPS, 106 ms médian | la cause est le mod, pas le matériel |
| Intel i7-6700 (VM 4 vCPU), 12 Go, Paper **sans mods** ([essai](https://computingforgeeks.com/best-hardware-minecraft-server/)) | 10 / 20 / 40 robots | 5,3 / 10,4 / 23,0 ms en moyenne ; pires ticks 14,5 / 53,7 / 81,5 ms | robots et non joueurs, serveur sans mods |
| Serveur modpack GT (Forge 47.4.13, Create + GregTech) ([ticket GitHub](https://github.com/TerraFirmaGreg-Team/Modpack-Modern/issues/5400)) | 0 joueur, une machine à packer mal réglée | 57 ms/tick (17 TPS) ; **9,5 ms après avoir retiré 2 blocs** | la cause est un montage en jeu, trouvé avec `spark` |
| Serveur avec le mod Create (Forge 1.18.2) ([ticket GitHub](https://github.com/Creators-of-Create/Create/issues/5734)) | ferme automatique | TPS/MSPT effondrés par des centaines de milliers d'objets ; rétablis en supprimant la zone | construction du joueur, pas le matériel |
| **Notre serveur** : Intel i7-6700, LXC 4 cœurs, tas Java 6 Go, Forge 1.20.1 | **0 joueur** | 5 à 6 ms, 20 TPS | ne dit rien de la charge réelle |

Autre cas rapporté (vu seulement en résumé de recherche, page non lue) : un i7-12700K tombait à 5-10 TPS avec 3 joueurs et environ 100 mods, à cause d'une fuite mémoire d'un mod ([fil Admincraft](https://www.answeroverflow.com/m/1429172741222961253)).

## Recommandations publiées (non mesurées)

Les lignes du wiki GT New Horizons et du guide ATM10 viennent de résumés de recherche, les pages n'ont pas été lues en entier.

| Source | Ce qu'elle dit | Fiabilité |
|---|---|---|
| [Wiki GT New Horizons](https://wiki.gtnewhorizons.com/wiki/Server_Setup) (un des packs les plus lourds) | minimum : **1 cœur à 2,5 GHz** (jusqu'à 2 cœurs à 3,5 GHz) ; 6 Go + 0,5 Go par joueur au début, +1 Go en fin de partie ; SSD préféré | wiki de la communauté du pack |
| [Nemez](https://nemez.net/posts/20240414-minecraft-cpu-performance-testing/page-8/) (génération de chunks, sans mods, 2024) | Ryzen 5 3600 au minimum pour un serveur privé fluide ; l'auteur fait tourner les siens sur un Xeon E3-1275 v6 ; un i5-4460 est « tout juste utilisable » | essais réels, mais le conseil est un avis |
| [Guide ATM10](https://spot.gg/en/minecraft/guides/all-the-mods-10-modpack-guide) | environ 10 à 16 Go de RAM selon le nombre de joueurs | guide de site de jeu |
| Blogs d'hébergeurs et comparatifs d'achat | Ryzen 5 9600X, mini PC récents, 16 à 32 Go pour les gros packs | commerciaux, souvent contradictoires |

## Le mod avant le matériel

Dans presque tous les cas réels trouvés, la chute de fluidité venait **d'un mod ou d'un montage en jeu**, pas de la machine : un seul mod (Dynamic Lights) multipliant le temps par tick par 5, deux blocs mal réglés le faisant passer de 9,5 à 57 ms, une ferme Create accumulant des centaines de milliers d'objets. À chaque fois, l'outil `spark` a permis de trouver le coupable. **Conclusion : mesurer et chercher le coupable avant d'acheter.**

## Ce que ça veut dire pour notre serveur

- L'i7-6700 est ancien mais **rien ne prouve pour l'instant qu'il limite** : aucune mesure avec des joueurs.
- Avant d'acheter, mesurer le temps par tick avec environ six joueurs et un combat de boss (bouton « Mesurer » du panneau, ou le mod `spark`).
  - Sous 40 ms : le serveur suit, ne rien changer.
  - Entre 40 et 50 ms : peu de marge.
  - Au-dessus de 50 ms : chercher d'abord le mod ou les entités en cause avec `spark`, puis seulement changer de processeur.
- Pré-générer la carte (mod `Chunky`) réduit la charge à l'exploration.

## Limites de cette recherche

- Reddit (r/admincraft, r/feedthebeast) n'était pas accessible : c'est là que se trouvent sans doute le plus de retours.
- Plusieurs forums ont refusé la lecture automatique.
- Aucune mesure fiable trouvée pour les mini PC à petit processeur (N100, N305) avec un modpack Forge.
- Les 40 et 50 ms ci-dessus sont des repères d'usage, pas une norme.
