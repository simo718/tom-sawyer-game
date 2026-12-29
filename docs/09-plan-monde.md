# Plan du monde (24/12/2026)

**Décision de l'auteur :** l'image de gameplay (`references/concept/gameplay-imagine.jpg`) devient le style de TOUT le jeu. (Depuis le 28/12/2026 : seulement pour la lumière et le trait ; hors de la vue de départ, formes, couleurs et densité viennent de l'animé.)
On refait d'abord le monde et les maisons, ensuite les autres PNJ. Tom, Huck, « Marie » et Tante Polly sont validés.
Ceci remplace le gel des nouveaux lieux de `08-plan-refonte.md`.

**Règle du 28/12/2026 :** l'animé est le juge. Chaque lieu passe devant l'agent `auditeur-anime` avant et après le travail (`docs/10-audit-anime.md`).
Les images Gemini de `references/concept/lieux/` ne sont pas des références.

**Méthode :** forme des bâtiments = captures de l'animé (`references/lieux/`) ; lumière et trait = image de gameplay ;
couleurs (toits, murs, sols) et densité = animé, depuis le 28/12/2026.
Positions = dialogues des 49 épisodes (carnet NotebookLM de l'auteur ; il ne lit que les dialogues, pas les images).
Un lieu n'est fini qu'avec ses abords : clôture, jardin, chemin, arbres qui encadrent, fond boisé.

| Ordre | Lieu | Position (dialogues) | Références | État |
|---|---|---|---|---|
| 1 | Maison de Becky (Thatcher) | à côté de Mme Watson ; jardin devant ; l'église se voit pas loin | `maison-thatcher/` | **reconstruite le 28/12/2026 d'après l'animé** (bleu-vert, arches) ; l'ancienne, ocre, était sans doute une voisine (`maison_thatcher.glb`, plus posée) |
| 2 | Rue principale : banque, saloon, commerces, tribunal, docteur Mitchell, hôtel, grande place | centre ; docteur à gauche en sortant du shérif | `rue-principale/`, `saloon/`, `boulangerie-lawrence/`, `boucherie-harper/`, `bureau-sherif/` | banque et cabinet du docteur ajoutés ; tribunal, hôtel séparé et grande place à faire |
| 3 | Maisons des amis (Joe, Ben, Amy), Mme Watson, rues de côté | non précisé (au-dessus ou près des commerces) | `ep01-1876`, `ep01-1878`, vues aériennes | six maisons créées (deux modèles, six palettes) ; noms des familles choisis par Claude, positions inventées |
| 4 | École | à pied du bourg ; un pont sur le chemin de Dobbins | `ecole/` | couleurs de l'animé (28/12) ; **pont couvert** et ruisseau à faire, colline à dégager |
| 5 | Église et cimetière | visible des rues ; cimetière sur le chemin de la maison hantée | `eglise/`, `cimetiere/` | église presque juste ; cimetière à agrandir et à vider, bois derrière |
| 6 | Forêt et cabane de Huck | bord du village, dans la fourche d'un arbre, le tronc traverse la pièce ; marches clouées au tronc (prouvées, ép. 29 19:50) | `bois-collines/`, `cabane-de-huck/` | refaite le 28/12/2026 (audit 7,5/10) : dans la fourche, on y grimpe, pièce habitable ; restent la clairière et le foyer |
| 7 | Quai et Mississippi | l'Illinois en face | `debarcadere/`, `fleuve-mississippi/` | refait, puis repris le 24/12 (talus de pierre, terre-plein, passerelle) |
| 8 | Île Jackson | allongée, boisée, au milieu du fleuve, 800 m du village, grotte où Ben tient debout, sommet avec vue | `ile-jackson/` | à refaire (audit 4/10), pas accessible |
| 9 | Manoir de la veuve Douglas | quartier aisé, près de l'école | `maison-veuve-douglas/` | grille à volutes, haies taillées, façade à la fontaine et tour à faire |
| 10 | Nature : grand pré ouvert et ferme rouge, colline fleurie au grand arbre, mare et ruisseau | autour du village | `bois-collines/`, `fleuve-mississippi/` | à faire |
| plus tard | Colline de Cardiff, grotte des Soupirs (au pied d'une colline derrière la forêt), maison hantée (après le cimetière) | | | place gardée |

Règles : les lieux existants restent où ils sont (quêtes, carte, essais) ; vitesse mesurée en 1600×900 ; aucune génération payante.


## Reprise d'après l'animé (29/12/2026, demande de l'auteur : « la map fidèle à l'animé »)

Les lieux peuvent désormais être déplacés si l'animé les montre ailleurs. Restent fixes : la vue de départ, la maison et la cour de
Polly, les personnages aimés. Images d'appui Gemini faites à partir de captures de l'animé seulement : `references/gemini-anime/` (jamais publiées).

| Ordre | Lieu | État |
|---|---|---|
| 1 | Port : entrepôts rouges, estacade, vapeur à quai, cour de terre, foule | fait (auditeur 7/10 avant les dernières corrections) |
| 2 | Place du puits, épicerie au coin, saloon | fait (auditeur 6,5, saloon corrigé ensuite) |
| 3 | Église et grand cimetière | fait (auditeur 7,5) |
| 4 | École, ruisseau et pont couvert rouge | fait (auditeur 6,5 et 6, école corrigée ensuite) |
| 5 | Maisons (pignon en L, palissades, cours de terre) | fait (auditeur 6) |
| 6 | Nature : colline fleurie, grand pré à la ferme rouge, mare, bois plus dense (`quartier_nature.gd`) | fait (auditeur 6) |
| 7 | Île Jackson, accès en radeau (`radeau.gd`) | fait (auditeur 6 avant les dernières corrections) |

Restent d'après l'auditeur : pelouse à remplacer par de la terre près de la grange, façade de l'épicerie, gens au puits, véranda
haute du saloon, chemin clôturé de l'église, enfants à l'école, ruisseau encaissé et pont plus long, maisons plus variées,
collines et maisons blanches derrière le port ; sur l'île, source en cascade, plage claire et crête rocheuse.

## Choses à faire sur la carte (29/12/2026, `game/scripts/aventures.gd`)

| Aventure | Où commencer | Source |
|---|---|---|
| Trésor des pirates (4 indices) | Muff Potter, devant le saloon | ép. 10-11 |
| Pirates de l'île Jackson | Joe Harper, devant la boucherie | ép. 13-16 |
| Course jusqu'au pont couvert | John Rogers, dans la rue | ép. 35 |
| 12 trouvailles cachées | partout, île comprise | |

Idées pas encore faites : cimetière de nuit et Joe l'Indien (demande un cycle de nuit), maison hantée, grotte McDougal, Alfred Temple.
