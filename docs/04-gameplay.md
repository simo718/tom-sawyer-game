# Gameplay : la scène « chemin du fleuve »

> Modèle : l'image de gameplay imaginée pour le jeu, rangée dans
> `references/concept/gameplay-imagine.jpg`. Capture du jeu à comparer : `docs/captures/gameplay-v4.png`.

## Ce qui est dans le jeu (01/12/2026)
| Élément de l'image | Dans le jeu |
|---|---|
| Portrait de Tom dans un cadre de bois, barre verte, barre bleue, « Niveau 6 » | Oui. Portrait découpé dans l'image. Vert = vie ; bleu = **endurance** (se vide quand Tom court, Maj) |
| « QUÊTES ACTIVES » en haut à droite | Oui. « Repeindre la clôture » **marche vraiment** : 10 morceaux de palissade grise, touche E devant → le blanc descend sur les piquets, compteur (x/10). Après trois morceaux, Ben Rogers arrive : bien répondre pour qu'il paie et peigne à ta place, puis aller voir Tante Polly |
| Carte « St. Petersburg » sur parchemin | Oui. Parchemin découpé dans l'image ; la carte dedans est la **vraie carte du jeu** (fleuve, chemins, maisons, arbres), centrée sur Tom, flèche orange |
| « ✕ Parler » au-dessus de Huck | Oui. On parle à la personne **que Tom regarde** (E ou ✕). Huck, le voisin, la promeneuse, les fillettes ont leurs répliques |
| Lance-pierre (R2) et canne à pêche | Oui. Clic droit / R2 : le lance-pierre tire un caillou ; la canne se lance au bord du fleuve : attendre que le bouchon plonge, puis E pour ferrer (cinq poissons et une vieille botte). Prises et trésors dans le « Carnet de Tom » (menu Échap). 1 / 2 ou croix de la manette pour choisir |
| Tom (chapeau de paille, bretelles en X), Huck, le chien blanc | Oui. Huck et le chien **suivent Tom** |
| Maison, potager, palissade blanche, chemin de terre | Oui. Potager (tomates, choux, haricots) entre la maison et le chemin |
| Fleuve, bateau à vapeur qui fume, villageois, grands arbres | Oui. Le vapeur descend le fleuve en boucle, roue qui tourne |

Les boutons s'affichent selon ce qu'on utilise : **✕ / R2** avec une manette, **E / Clic D** au clavier.

## Commandes
- Z Q S D : marcher — Maj : courir — Espace : sauter — souris : caméra (clic dans la fenêtre d'abord)
- E : parler / peindre — Clic droit : utiliser l'outil — 1 / 2 : changer d'outil
- Manette : ✕ parler, ○ sauter, L1 courir, R2 outil, croix gauche/droite outils

## Différences avec l'image (honnêtement)
- **Les personnages** : Tom est refait par IA (Hunyuan3D + Mixamo, voir `05-personnages-3d.md`) avec de vraies animations ;
  Huck, le chien et les villageois restent en formes simples. Le pinceau et le lance-pierre ne sont pas encore dans sa main.
- **La maison de Polly** suit l'image de gameplay (tranché le 01/12/2026 : plain-pied, planches gris-beige, véranda blanche).
- Les icônes sur la carte de l'image (magasins, etc.) ne sont pas encore là : les lieux n'existent pas encore.
- « Niveau 6 » et la vie sont affichés mais pas encore reliés à des règles (expérience, dégâts).

## Performances (sans synchronisation verticale)
PC Windows (Intel HD P530), 1080p : ~50 images/s à l'arrêt comme en marchant, avec le nouveau Tom.
Ancien Mac : ~48 à l'arrêt, ~41 en marchant. Objectif : jamais sous 30.
Deux optimisations nécessaires :
- **Interface en couches** (`scripts/hud.gd`) : chaque partie n'est redessinée que si elle change. Tout redessiner à chaque image coûtait ~17 images/s.
- **Personnages regroupés** (`Fusion.fusionner_personnage`) : toutes les couleurs d'un personnage dans un seul objet, la couleur étant écrite sur les sommets.

## Jeux de référence (recherche du 01/12/2026)
On ne copie aucun de ces jeux (ni personnages, ni décors, ni musique) : on y prend des **idées de structure**.

### Modèle principal : Shin-chan, l'été chez le professeur (Millennium Kitchen, 2021, 2022 en Europe)
*Shin-chan: Me and the Professor on Summer Vacation – The Endless Seven-Day Journey*, héritier de
**Boku no Natsuyasumi** (2000, même créateur : Kaz Ayabe). Suite proche : *Shiro and the Coal Town* (2024).
- **Pourquoi** : adaptation d'un dessin animé japonais, été d'enfance dans un village, insectes, pêche,
  potager, commissions pour les villageois, carnet de collection. C'est le jeu le plus proche de ce qu'on veut.
- **À reprendre** :
  - le rythme d'une **journée** : on part le matin, on explore, on rentre le soir, on écrit dans son **journal** ;
  - un **village petit mais dense** (chaque coin a quelque chose) plutôt qu'un monde immense et vide ;
  - des **collections** qui donnent envie d'explorer (poissons du Mississippi, insectes, trésors de Tom et Huck) ;
  - des **villageois avec leur routine**, qu'on aide par petites commissions ;
  - pour nous : pêcher, repeindre la palissade, l'école, l'île Jackson, la grotte… d'après les épisodes.
- **À éviter** (reproches des critiques) : histoire trop dirigée, dialogues qui se répètent,
  commissions « va chercher » lassantes. Sa caméra est fixe ; la nôtre reste libre.

### En appoint
| Jeu | Ce qu'on en prend |
|---|---|
| **Tchia** (Awaceb, 2023, 12 personnes) | Preuve qu'un monde ouvert 3D en style dessin animé est faisable par une petite équipe ; activités facultatives, lance-pierre |
| **Ni no Kuni** (Level-5 + studio Ghibli) | Le rendu : personnages 3D qui ressemblent à un dessin animé japonais, proche de l'image cible |
| **Snufkin : Melody of Moominvalley** (2024) | Adapter une œuvre aimée : fidélité au dessin saluée ; trop court et trop simple reproché |
| **Lil Gator Game** (2022, 1 à 3 personnes) | Un enfant qui joue à l'aventurier ; quêtes dans l'ordre qu'on veut |

### Jeux Tom Sawyer existants
*The Adventures of Tom Sawyer* (SETA, 1989, Famicom/NES) et *Square's Tom Sawyer* (Square, 1989, Famicom) :
de vieux jeux d'action, sans rapport avec un monde ouvert. Aucun jeu ne fait déjà ce qu'on veut faire.

## Fichiers
`scripts/jeu.gd` (chef d'orchestre : personnages, interactions, quêtes) · `scripts/hud.gd` (interface) ·
`scripts/modele_personnage.gd` (fabricant de personnages + animation) · `scripts/pnj.gd` · `scripts/chien.gd` ·
`scripts/bateau_vapeur.gd` · `scripts/caillou.gd` · `shaders/eau.gdshader` · `outils/decouper_hud.gd` (découpe les images de l'interface dans l'image de gameplay).
