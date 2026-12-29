# AUDIT DE FIDÉLITÉ, PREMIER PASSAGE : manoir Douglas, cabane de Huck, île Jackson

**Notes : manoir 6/10, cabane 5/10, île 4/10. Aucun des trois lieux n'est « fini ».**

**À lire d'abord**
- « ep14 à 10:08 » veut dire : la case marquée 00:10:08 dans `references/episodes/planches/ep14-….jpg`.
- **Deux planches semblent interverties : ep10 et ep13.**
  - `planches/ep10-le-tresor.jpg` montre le radeau de nuit avec Ben, le vapeur et le feu de camp. C'est le résumé de l'ép. 13. Sa case 17:44 est la même scène que `ile-jackson/vignette-ep13.jpg`.
  - `planches/ep13-je-veux-etre-pirate.jpg` montre Muff Potter et Joe l'Indien. C'est le résumé de l'ép. 10.
  - Donc les cases « ep13 1,1 » et « ep13 3,1 » de `travail/audit/ile.jpg` ne prouvent rien sur l'île. Il faut les remplacer par ep10 à 13:56, 16:28 et 17:44.
- J'ai ouvert le code pour une seule raison : savoir si un élément est absent ou juste hors de la photo.
- `travail/lieux/cote-douglas.jpg` et `cote-ile-pres.jpg` contiennent une image générée (moitié haute). Je ne m'en sers pas comme preuve.

---

# 1. MANOIR DE LA VEUVE DOUGLAS

**FIDÉLITÉ : 6/10.** On reconnaît le toit et la brique. La grille, le jardin et la fontaine, là où se passe la scène, sont faux.

**CARTE D'IDENTITÉ (animé)** : fichiers dans `references/lieux/maison-veuve-douglas/`
1. Grande grille noire en **S enroulés sur toute la hauteur**, sommet en arc couvert de volutes : `maison-douglas-grille-facade.png`, `maison-douglas-toit-mansarde.png`
2. Brique rouge, haut soubassement de pierre claire, corniches à gros blocs : les deux mêmes
3. Toit mansardé vert sombre, lucarne à pignon pointu, balustrade en **treillis serré** avec pointes : `maison-douglas-toit-mansarde.png`
4. Jardin de **haies taillées au carré** et de **grosses boules** : `maison-douglas-jardin-nuit-tom.png`, `maison-douglas-huck-descend-facade.png`
5. Sol en **grandes dalles irrégulières** : les deux mêmes
6. Façade découpée : plusieurs avancées, chacune avec sa porte vitrée en arc entre deux colonnes : `maison-douglas-jardin-nuit-tom.png`
7. **Tour arrondie** avec un balcon courbe, par où Huck s'échappe : `maison-douglas-facade-nuit-tom.png`, `maison-douglas-balcon-huck.png`
8. Grand escalier autour d'une **fontaine murale en niche**, deux vases de terre cuite sur hauts socles, bassin devant : `maison-douglas-perron-nuit-tom-huck.png`

**TABLEAU**

| élément | animé (preuve) | jeu (image) | verdict | gravité |
|---|---|---|---|---|
| Brique rouge, corniches claires, soubassement | grille-facade, toit-mansarde | lieu-douglas-jardin | CONFORME (nuance exacte à prouver de jour) | basse |
| Toit mansardé vert, lucarnes à pignon | toit-mansarde | lieu-douglas | CONFORME pour la forme ; vert plus clair que l'animé, mais celui-ci est vu au couchant | basse |
| Balustrade du toit | treillis serré | grandes croix espacées | FAUX | moyenne |
| Grille et portail | S enroulés, sommet en arc, aucune pointe visible | barreaux à pointes de lance, petits anneaux alignés | FAUX | **haute** |
| Piliers de brique et lanternes | sur aucune image | lieu-douglas, lieu-est-manoir | SANS PREUVE ; neutre | basse |
| Haies | murs verts bien droits, à hauteur de taille | buissons bas et ébouriffés | FAUX | **haute** |
| Grosses boules taillées | 5 visibles dans huck-descend, 2 dans jardin-nuit | aucune | MANQUANT | **haute** |
| Fleurs semées partout | rouges, seulement dans les vases | massifs roses, rouges et blancs | INVENTÉ ; trahit le jardin sévère | moyenne |
| Sol | dalles irrégulières | petits pavés rectangulaires en rangs | FAUX | moyenne |
| Porte côté grille | vitrée, arc en pointe, losanges en haut | pleine, noire, demi-lune | FAUX | moyenne |
| Entrée côté grille | porte presque au niveau du sol | environ 7 marches | FAUX : c'est l'escalier de l'autre façade | moyenne |
| Façade à la fontaine | grand escalier, niche, bassin | rien ; à la place, une fontaine ronde à étages sur la pelouse | MANQUANT, et fontaine INVENTÉE | **haute** |
| Vases de fleurs rouges | grands, en terre cuite, à anses, sur hauts socles | petits, gris, socle bas | FAUX en partie | basse |
| Tour arrondie, balcon courbe | facade-nuit, balcon-huck | balcon droit au centre ; pas de tour visible | MANQUANT (arrière et côtés jamais photographiés) | **haute** |
| Volets verts | absents de tous les plans | sur presque toutes les fenêtres | INVENTÉ ; trahit | moyenne |
| Lierre | absent des plans | à gauche de la façade | INVENTÉ ; trahit un peu, la maison est impeccable | basse |
| Mousse pendante aux arbres | absente des plans du manoir | très visible | SANS PREUVE | basse |

**IDÉE DU JEU**
Dans l'animé, ce manoir est une cage dorée : tout est droit, taillé, froid, et Huck s'en évade par le balcon. Le jeu montre un jardin de campagne fleuri et accueillant, donc l'idée s'inverse. La veuve en robe bleue et le majordome n'apparaissent sur aucune photo. Il y a une scène à jouer toute prête : se cacher derrière les haies, retrouver Huck au balcon, parler près de la fontaine.

**CORRECTIONS**
1. **Refaire la grille et le portail.** Barres verticales, et entre elles un ruban en S portant un anneau à chaque boucle, sur toute la hauteur. Supprimer les pointes. Portail au sommet en arc, le plus haut au centre, bordé de volutes (grille-facade, toit-mansarde).
2. **Refaire le jardin.** Haies à faces et dessus plats, d'environ 1 m (elles arrivent à la taille de Tom), de part et d'autre de l'allée, avec des angles nets et une courbe. Au moins 5 boules de 1 à 1,5 m. Retirer les fleurs au sol (jardin-nuit, huck-descend).
3. **Créer la façade à la fontaine** sur un autre côté : grand escalier à rampes de pierre, fontaine murale en niche au milieu, deux vases de terre cuite sur socles, bassin. Retirer la fontaine ronde (perron-nuit).
4. **Ajouter la tour arrondie** de haut en bas, avec le balcon courbe et sa grande fenêtre (facade-nuit, balcon-huck).
5. **Enlever les volets et le lierre.**
6. **Entrée côté grille** : une ou deux marches, porte vitrée à petits carreaux, arc en pointe à losanges, entre deux colonnes.
7. **Allée en dalles irrégulières** gris rosé, de 40 à 100 cm.
8. **Balustrade du toit** : remplir chaque panneau d'un treillis fin et serré.

**À GARDER**
Brique rouge, corniche à blocs, soubassement clair, toit mansardé vert, lucarnes pointues, avancée centrale plus haute, colonnes, pointes de la balustrade, terre battue devant la grille, fleurs rouges des vases.

**PREUVES QUI MANQUENT**
- Ép. 49 : un plan de **plein jour** de l'extérieur. Tous nos plans sont au couchant ou de nuit, donc aucune couleur n'est vraiment prouvée.
- Ép. 49 : la grille vue en entier et de loin (piliers, lanternes, hauteur), et une vue d'ensemble pour savoir de quel côté sont la tour et la fontaine.
- Une image qui montre où se trouve le manoir par rapport à l'école : cette position ne vient que des dialogues.
- Côté jeu : photos des côtés et de l'arrière.

**DOCUMENTS À CORRIGER**
- `01-bible-serie.md` §9 : ajouter la fontaine murale, le bassin, la tour arrondie, le balcon courbe, le treillis du toit et les volutes de la grille. Préciser que l'entrée côté grille et le grand escalier sont **deux façades différentes**.
- `01-bible-serie.md` §9 : la veuve a les « cheveux gris ». Sur `ep49-maison-douglas-veuve-huck-bureau.png`, ils sont plutôt **brun-gris** ; à vérifier, car la scène est à la bougie.
- `01-bible-serie.md` §2 : la maison Douglas est encore notée « à cartographier », alors que le §9 la décrit.
- `09-plan-monde.md` : il ne manque pas que la grille ; ajouter jardin, fontaine et tour.

**POUR LE REGISTRE**
manoir Douglas | 6/10 | grille à volutes ; haies carrées et boules ; façade à la fontaine ; tour et balcon courbe ; volets et lierre à retirer ; porte vitrée de plain-pied ; dalles ; treillis du toit

---

# 2. CABANE DE HUCK

**FIDÉLITÉ : 5/10.** C'est une jolie cabane dans un arbre, mais pas encore celle de Huck.

**CARTE D'IDENTITÉ (animé)**
1. Plate-forme posée **dans la fourche**, entre plusieurs grosses branches qui s'ouvrent comme une main : ep06 à 08:53, 17:46, 19:02 ; `cabane-de-huck/vignette-ep06.jpg`
2. **Le tronc traverse la pièce** : ep13 à 12:39, ep29 à 02:32 et 03:48, ep24 à 16:28
3. Toit raide à pans inclinés, couvert de **planches horizontales** : `vignette-ep29.jpg`, ep06 à 19:02
4. Large ouverture et **grande porte de planches à deux traverses**, qui s'ouvre vers l'extérieur : `vignette-ep29.jpg`
5. Hautes **fenêtres à petits carreaux** : ep13 à 12:39, ep29 à 02:32, `vignette-ep29.jpg`
6. Plate-forme de planches sur rondins, **sans garde-corps** : `vignette-ep29.jpg`, ep06 à 19:02
7. **Noyée dans le feuillage**, au cœur des bois : ep06 à 08:53 et 17:46, ep05 à 18:57
8. Dedans : plancher nu, paille, couverture grise : ep13 à 12:39, ep29 à 03:48

**TABLEAU**

| élément | animé (preuve) | jeu (image) | verdict | gravité |
|---|---|---|---|---|
| Position dans l'arbre | au milieu de la fourche | accrochée sur le côté d'un énorme tronc, soutenue par une jambe de bois | FAUX | **haute** |
| Forme de l'arbre | fourche basse, 4 à 6 branches maîtresses claires | un gros fût unique | FAUX | **haute** |
| Tronc dans la pièce | 4 cases, 3 épisodes | tronc à l'extérieur | FAUX | **haute** |
| Feuillage autour | feuilles derrière et sur les côtés | cabane découpée sur le ciel et l'eau | FAUX | **haute** |
| Fleuve à proximité | ep05 à 10:06 (eau entre deux troncs) ; `livre-anime-cabane.jpg` en appui | rive juste derrière | CONFORME | à garder |
| Hangar du quai à côté | aucun bâtiment dans les plans des bois | lieu-bois : grand hangar au premier plan | FAUX ; casse la cachette | **haute** |
| Toit | planches horizontales, pans inclinés | petit toit à deux pentes en bardeaux | FAUX | moyenne |
| Taille | trois enfants y tiendraient ; ouverture d'environ 2 m | paraît étroite, presque une guérite | FAUX | moyenne |
| Porte | grande, à deux traverses, souvent ouverte | petite et fermée | FAUX en partie | moyenne |
| Fenêtre à carreaux | haute et large | présente, petite, contre le tronc | CONFORME pour l'idée, trop petite | basse |
| Garde-corps | absent | tout autour | INVENTÉ ; trahit un peu le bricolage | moyenne |
| Linge et lanterne | absents | sur la façade | INVENTÉ ; neutre, donne de la vie | basse |
| Échelle | sur aucune image | grande échelle contre le tronc | SANS PREUVE ; utile au jeu | basse |
| Corde pendante | cordes du chantier, ep05 à 18:57 | lieu-cabane | CONFORME pour l'idée | basse |
| Tonneaux de Huck | `photo-tv-huck-dans-son-tonneau-foret.jpg` | hors champ : ils existent dans la clairière | NON JUGÉ, photo à demander | moyenne |
| Forêt | troncs hauts, serrés, gris-brun à ombre violette, sous-bois fourni (`bois-collines/ep01-1903`, `ep01-1904`) | troncs chocolat très évasés, espacés, ciel partout | FAUX en partie | moyenne |
| Troncs tombés et herbe haute | ep01-1903 | lieu-bois | CONFORME, mais troncs trop lisses et sciés net | basse |
| Champignons | aucun dans ces plans | lieu-cabane | INVENTÉ ; neutre | basse |

**IDÉE DU JEU**
Cette cabane est une cachette, bricolée par des enfants avec les planches d'une maison abandonnée. Ici, on la voit de loin, seule contre le ciel, au bord d'une plage et à côté du hangar du quai : le secret n'existe plus. Elle doit devenir le quartier général du joueur, mais je n'ai trouvé ni photo de l'intérieur ni moyen d'y monter. Monter, s'asseoir près du tronc et regarder passer un vapeur par la fenêtre : voilà la scène à offrir.

**CORRECTIONS**
1. **Refaire l'arbre** : tronc court, fourche vers 2,5 à 3 m, 4 à 6 grosses branches ouvertes. Poser la plate-forme au centre et supprimer la jambe de bois (ep06 à 08:53 et 17:46).
2. **Faire passer une grosse branche ou le tronc dans la pièce**, du plancher au toit (ep13 à 12:39, ep29 à 02:32).
3. **Cacher la cabane** : feuillage derrière, dessus et sur deux côtés, avec 6 à 10 arbres autour. Depuis le sentier, on ne doit plus voir de ciel derrière. Garder une seule trouée vers le fleuve.
4. **Isoler les bois du quai** : le hangar ne doit plus se voir depuis la clairière ni le sentier. Le masquer par un rideau d'arbres serrés, ou éloigner la cabane.
5. **Agrandir la pièce** : environ 3 m sur 3 m, ouverture de 1,9 m, porte à deux traverses ouverte vers l'extérieur (`vignette-ep29.jpg`).
6. **Refaire le toit** : pans raides en planches horizontales, sans bardeaux (`vignette-ep29.jpg`).
7. **Retirer le garde-corps** ; laisser dépasser les rondins sous un plancher irrégulier (`vignette-ep06.jpg`).
8. **Faire un intérieur accessible** : plancher, paille, couverture grise, deux fenêtres à carreaux.

**À GARDER**
La proximité du fleuve, le bois brut brun, la fenêtre à carreaux, la corde, les troncs tombés, le sentier de terre, l'échelle (utile, faute de preuve contraire).

**Attention, piège de couleur** : les taches jaunes de `vignette-ep29.jpg` ne sont très probablement **pas de la peinture écaillée**. Elles continuent sur les branches et le bord de la plate-forme : c'est du **soleil à travers les feuilles**. Un commentaire de `game/scripts/quartier_bois.gd` les décrit comme des « écailles de peinture jaune ». À retirer du modèle, et à rendre par la lumière.

**PREUVES QUI MANQUENT**
- Ép. 6, après 19:02 : la cabane **terminée**, vue en entier, et la façon d'y monter (échelle, marches, corde).
- Ép. 5 vers 10:06 : confirmer que l'arbre choisi domine bien le fleuve.
- Ép. 17 et 46 : la cabane abîmée, puis abandonnée.
- Une vraie capture de jour du tonneau : la nôtre est une photo de télé, bonne pour la forme seulement.
- Côté jeu : photo de la clairière aux tonneaux et photo depuis la plate-forme.

**DOCUMENTS À CORRIGER**
- `09-plan-monde.md` : « marches clouées au tronc » vient des dialogues ; écrire « aucune image ne le montre ». L'état « refaites » est trop optimiste.
- `01-bible-serie.md` §2 : ajouter « dans la fourche, le tronc traverse la pièce, au-dessus du fleuve ».
- Étiquettes des planches ep10 et ep13 : voir en tête du rapport. L'intérieur vu à 12:39 reste une preuve valable, quel que soit le numéro.

**POUR LE REGISTRE**
cabane de Huck | 5/10 | la poser dans la fourche ; tronc dans la pièce ; la cacher dans le feuillage ; masquer le hangar ; toit de planches ; pièce trop petite ; garde-corps à retirer ; intérieur absent ; tonneaux à photographier

---

# 3. ÎLE JACKSON

**FIDÉLITÉ : 4/10.** C'est une plage de jeu de pirates, pas l'île sauvage des épisodes 13 à 16.

**CARTE D'IDENTITÉ (animé)**
1. De loin, une **masse d'arbres compacte et sombre**, feuillage presque jusqu'à l'eau : ep15 à 10:09 (couchant) et 07:36 (jour)
2. Rive basse : l'**herbe descend jusqu'à une étroite bande de terre brune** : ep14 à 01:16, ep15 à 07:36
3. Un **point haut** herbeux avec un arbre fourchu isolé, d'où l'on voit le village sur l'autre rive : ep14 à 10:08
4. Camp **sur l'herbe, entre les troncs**, avec une toile grise tendue et du linge qui sèche sur une branche : ep14 à 05:04
5. Marmite pendue à une **barre posée sur deux branches fourchues** : `ile-jackson/vignette-ep13.jpg`, ep14 à 01:16, ep10 à 17:44
6. **Grotte de gros blocs arrondis**, assez haute pour que Ben y tienne debout, feu devant : `vignette-ep14.jpg`, ep14 à 16:29
7. **Cordes à la Tarzan** dans les grands arbres : `vignette-ep15.jpg`, ep15 à 05:04
8. **Troncs géants tombés dans l'eau**, racines à l'air, où l'on se bat au bâton : ep15 à 02:32

**TABLEAU**

| élément | animé (preuve) | jeu (image) | verdict | gravité |
|---|---|---|---|---|
| Île boisée au milieu du fleuve, rives basses en face | ep15 à 10:09 | lieu-ile | CONFORME | à garder |
| Silhouette | bloc fermé et sombre | lieu-ile : arbres pâles, troncs et trouées visibles | FAUX | **haute** |
| Rive | herbe puis fine bande brune | large plage de sable blond | FAUX | **haute** |
| Relief | un sommet avec vue | presque plate | MANQUANT | **haute** |
| Place du camp | sous-bois herbeux | aligné sur la plage, face au fleuve | FAUX | **haute** |
| Support de la marmite | deux fourches et une barre | trépied | FAUX | moyenne |
| Abri | toile grise accrochée entre les troncs | tente crème sur poteaux | FAUX en partie | moyenne |
| Linge qui sèche, gamelles, bois mort | ep14 à 05:04 et 16:29 | rien de visible | MANQUANT | basse |
| Grotte | haute, blocs ronds, dans les arbres | petit tas anguleux, trou plus bas que la tente, sur la plage | FAUX | **haute** |
| Balançoire | cordes nues, très haut | siège de bois sous une branche | FAUX | moyenne |
| Drapeau à tête de mort | sur aucune image | très visible au centre | INVENTÉ ; aide à comprendre, mais trahit le ton | moyenne |
| Saules pleureurs | aucun ; grands feuillus et sous-bois | deux, à gauche | INVENTÉ ; trahit | moyenne |
| Troncs géants dans l'eau | ep15 à 02:32 | petits bois flottés sur le sable | MANQUANT | moyenne |
| Roseaux et herbes d'eau | ep14 à 12:40 | touffes et massettes | CONFORME, à épaissir | basse |
| Radeau | ep10 à 13:56 : les garçons debout, de nuit, avec des perches | petit, plat, tiré au sec | CONFORME pour l'idée ; forme SANS PREUVE | basse |
| Distance au village | large bras de fleuve, maisons minuscules (ep14 à 10:08) | paraît à une centaine de mètres, tente visible du quai | FAUX | moyenne |
| Accès | trois épisodes s'y passent | impossible d'y aller | MANQUANT | **haute** |

Remarque : Tom et Huck sont debout sur l'eau dans `lieu-ile-pres.png`. Je suppose que c'est le placement de la photo, je ne le compte pas.

**IDÉE DU JEU**
L'île représente la liberté : on se perd dans les arbres, on se baigne, on grimpe tout en haut et on voit le village en face, avec le mal du pays. Dans le jeu, tout est rangé en ligne sur la plage, comme une vitrine à regarder depuis le quai, et il n'y a rien à découvrir. Le drapeau et la plage blonde racontent une île au trésor ; l'animé raconte trois enfants dans un bois humide du Mississippi. C'est aussi tout l'acte II : tant qu'on ne peut pas y aller, il manque.

**CORRECTIONS**
1. **Fermer la silhouette** : une masse de feuillage continue, buissons jusqu'à 1 ou 2 m de l'eau, moins délavée au loin. Du quai, on ne doit voir ni troncs, ni tente, ni camp (ep15 à 07:36 et 10:09).
2. **Remplacer la plage** par de l'herbe qui descend à une bande de terre brune de 1 à 2 m. Garder au plus une petite crique nue pour le radeau.
3. **Ajouter un sommet** de 8 à 12 m, herbeux, avec un arbre fourchu isolé et une vue dégagée sur le village (ep14 à 10:08).
4. **Rentrer le camp dans une clairière** : toile grise entre deux troncs, linge sur une branche, gamelles, bois mort (ep14 à 05:04).
5. **Refaire la grotte** : ouverture de 2 m au moins, gros blocs lisses et arrondis de 1 à 2 m, sous les arbres, foyer devant (`vignette-ep14.jpg`, ep14 à 16:29).
6. **Remplacer le trépied** par deux branches fourchues et une barre, d'environ 60 à 80 cm (`vignette-ep13.jpg`).
7. **Remplacer la balançoire** par deux ou trois cordes pendues haut ; coucher deux ou trois troncs géants à racines dans l'eau ; remplacer les saules par de grands feuillus ; retirer le drapeau tant qu'aucune image ne le montre.
8. **Éloigner l'île et la rendre accessible** en radeau : au moins deux à trois fois plus d'eau qu'aujourd'hui, et une île plus grande.

**À GARDER**
L'île boisée au milieu du fleuve, les collines basses en face, le principe du feu avec marmite noire, de la toile, de la grotte et du radeau, les roseaux, la rive calme.

**PREUVES QUI MANQUENT**
- Ép. 14 : la grotte de **jour**. `vignette-ep14.jpg` est colorée par l'orage : bonne pour la forme, jamais pour les couleurs.
- Ép. 13 et 14 : l'arrivée du radeau, sa forme de près et l'endroit où on l'attache.
- Ép. 14 : une vraie plage de jour. Le guide en parle, mais nos images ne montrent qu'un sol nu en pente, de nuit (ep15 à 12:41), peut-être sur la rive de l'Illinois.
- Ép. 13 à 16 : un éventuel drapeau pirate.
- Une vue de l'île entière sous un autre angle, pour sa longueur.

**DOCUMENTS À CORRIGER**
- `09-plan-monde.md` : « petite caverne » est faux, Ben y tient debout. « Allongée » est douteux : ep15 à 10:09 montre un dôme compact, mais un seul angle ne suffit pas. « 800 m du village » est écrit, et le jeu en est très loin. Ajouter le sommet.
- `02-guide-episodes.md`, ép. 14 : « plage » est à marquer « non prouvé par nos images ».
- `01-bible-serie.md` §2 : « le repaire des pirates » est trop court ; y mettre la carte d'identité ci-dessus.
- Planches ep10 et ep13 : étiquettes à vérifier, et `travail/audit/ile.jpg` à refaire.

**POUR LE REGISTRE**
île Jackson | 4/10 | silhouette à fermer ; plage blonde à remplacer ; sommet absent ; camp à mettre en sous-bois ; grotte trop petite ; trépied, balançoire, saules et drapeau à revoir ; trop proche ; inaccessible

---

# ORDRE CONSEILLÉ
1. **Cabane** : elle est sur le chemin de la quête de Huck, donc tout le monde la voit.
2. **Île**, d'abord la silhouette et la rive, visibles depuis le quai ; le sommet, le camp et l'accès ensuite.
3. **Manoir**, d'abord la grille et les haies ; la tour et la fontaine quand on jouera l'épisode 49.

**Cause commune aux trois lieux** : plusieurs éléments inventés (lierre, élargissement de terre devant la grille, champignons, saules, drapeau, balançoire à siège) se trouvent dans des parties du code qui citent les images générées de `references/concept/lieux/`. Je conseille de retirer ces renvois du code pour que l'erreur ne revienne pas.
