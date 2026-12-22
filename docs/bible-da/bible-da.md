# Bible de direction artistique : style « hybride » (P1, 18/12/2026)

> Décision n°1 de l'auteur : **hybride** = dessin des personnages, couleurs et ambiance de l'anime (Nippon Animation, 1980),
> avec la lisibilité et la lumière de l'image cible (`references/concept/gameplay-imagine.jpg`).
> Statut : **proposition chiffrée à valider**. Rien d'ici n'est encore dans le jeu principal.
> Planche : `comparaison-temoin-v5.png` (anime | image cible | scène témoin). Palette : `palette.png` / `palette.json`.

## 0. Ce qui a été fait, ce qui reste (honnêteté)
| Livrable du plan | État |
|---|---|
| Palette mesurée | **Fait** : 29 couleurs (clair + ombre), voir §1. 17 mesurées sur captures, le reste choisi et marqué comme tel. |
| Proportions | **Fait à l'œil sur grille (±0,3 tête)**, pas par détourage : §2. |
| Trait et ombrage réglés sur une scène témoin | **Fait** : `game/scenes/temoin_da.tscn`, §3 et §4. Mannequins très simples : le test porte sur la lumière et le trait, pas sur le dessin des personnages. |
| Planche de visages dessinés (6 émotions) | **Pas fait** : c'est le cœur de P2 (essai Tom). |
| Tableau « 6 vues ↔ référence » | **Partiel** : §6 donne les 6 vues, les appariements fins se feront en P4. |
| `critique-visuelle` à l'aveugle | **Pas appelé** : le témoin n'est pas un rendu « visé » (mannequins). À faire dès P2. |
| Validation par l'auteur | **En attente.** |

## 1. Palette (`palette.png`, `palette.json`)
- Chaque famille a un **clair** et une **ombre** : l'ombre est une couleur à part, jamais « clair × gris ». Elle est lavande/violacée sur le bâtiment et le sol, brun-pourpre sur la peau et les tissus.
- **Mesuré** = médiane de pixels sur une capture propre de l'épisode 1 (`travail/bible/mesurer2.py` → `mesures.json`).
- **Choisi** = compromis entre l'anime et l'image cible, noté « cho » dans `palette.json` avec la valeur mesurée qui l'inspire.
- **Piège relevé** : les `photo-tv-*` (photos de la télé) ont une dominante rose/violette ; **aucune couleur n'y est mesurée**. Les captures `ep01-*` sont propres. De plus la scène d'école de l'ép. 1 est sombre : ses valeurs servent d'**ombre**, pas de clair (d'où `pantalon Tom` `#17275A` en ombre et `#2F48A8` en clair).
- Constat : l'anime 1980 est **plus sombre et plus violet** que l'image cible. Le sol et l'herbe de l'anime sont moins saturés (`#49704F` à l'ombre). La couverture DVD (`dvd-vol1-*`, aquarelle) donne les clairs les plus fiables (herbe `#B4D18E`, sable `#E2D491`, mur `#D2CEE4`) mais elle est plus pâle que l'image cible : on a gardé la teinte et poussé la saturation vers l'image.
- Fichiers de références à nettoyer : `dvd-vol1-maison-polly.jpg` et `dvd-vol1-palissade-gauche.jpg` sont en réalité la **même couverture DVD** (ni la maison seule, ni la palissade).

## 2. Proportions (mesurées sur grille, ±0,3 tête)
| Personnage / source | Hauteur en têtes | Remarque |
|---|---|---|
| Tom, anime (`ep01-1899`) | **≈ 4,2** | tête ronde et grosse, yeux très grands |
| Huck, anime (`ep01-1900`) | **≈ 4,2** (4,0 avec le chapeau) | |
| Tom, image cible (`charadesign-imagine`) | **≈ 5,1** (avec chapeau) | |
| Tante Polly, anime (`ep01-1886`) | **≈ 5,8 à 6** (pieds cachés par la jupe) | |
| **Proposition hybride** | **Tom, Huck : 5 têtes** · **Polly : 6 têtes** · adultes de la rue : 6,5-7 | on garde la grosse tête ronde et les grands yeux de l'anime, mais assez de jambes pour courir et sauter à l'écran |
- Tom fait aujourd'hui **1,77 m** dans le jeu (`tom.gd`) : c'est la taille d'un adulte. La proposition le ramène à **~1,40 m** (enfant de 11-12 ans). Cela change le cadrage de la caméra (3,95 m) : à traiter en P4, pas avant.
- Le témoin prend `--tetes=N` pour comparer 4,2 / 5 / 5,5.

## 3. Ombrage (`game/shaders/temoin_da.gdshader`)
- **Deux tons nets** (clair / ombre) avec de **vraies lumières** Forward+ : `light()` mélange les deux couleurs de la palette selon `N·L × ATTENUATION`. Réglages : `seuil` 0,08 (où commence l'ombre), `douceur` 0,015 (transition quasi nette). L'ombre portée d'un objet sur un autre vient de la vraie carte d'ombres, avec le **même** ton lavande.
- Soleil : haut (~51°), à droite et légèrement **devant** (0,55 ; 0,78 ; 0,30) : les visages sont éclairés, les ombres tombent vers la gauche et l'arrière. La vue `contre` donne le contre-jour de l'image cible. Aucune lumière ambiante (noire) : tout vient de la palette.
- Motifs dessinés sans texture : planches (`lignes_y`, `lignes_x`) et petites variations de gouache (`taches`).
- Filtre d'ombre « dur » (`SHADOW_QUALITY_HARD`) : l'ombre à bord franc de l'anime ; le filtre doux donne un bord crénelé sur la maison.
- **Piège trouvé** : un trait en « coque gonflée » posé en `next_pass` **écrit dans la carte d'ombres** (son `POSITION` est en espace caméra) et met tout le décor à l'ombre. Il faut donc un trait à l'écran, jamais une coque en `next_pass` avec de vraies ombres.

## 4. Trait
- **Calculé à l'écran** (`game/shaders/trait_ecran.gdshader`, déjà dans le jeu) : saut de profondeur = silhouette, cassure de pente = angle. **Même épaisseur partout (≈ 1 px à 1080p)**, jamais réglé par objet.
- Couleur : brun très foncé **`#2A1A18`** (jamais noir pur) ; trait intérieur `#4A302A`, plus clair.
- Limite connue : il lit la profondeur, donc il ne dessine ni les traits **intérieurs** d'un visage (yeux, bouche) ni les plis d'un vêtement : ceux-là seront **dessinés dans la texture du visage** (P2). Il est discret sur le témoin (1 px) : à épaissir à 1,5-2 px avant de décider.
- Les personnages à squelette n'ont pas de trait en coque (Godot ignore le gonflement avec un squelette, `CLAUDE.md`) : c'est la raison du choix « à l'écran ».

## 5. Visages (cahier des charges pour P2, rien de fabriqué ici)
Visage = **texture dessinée** sur un masque de tête : yeux ovales avec reflet, sourcils, joues roses (`#EE7D72`), bouche ; **6 expressions minimum** par personnage principal (neutre, sourire, rire, surpris, boudeur, rusé). Cheveux, chapeau et vêtements = pièces séparées, en aplats de la palette.

## 6. Les 6 vues de référence de la tranche « cour de Polly »
| # | Vue du jeu | Référence anime | Référence image cible |
|---|---|---|---|
| 1 | Départ (maison à gauche, chemin, fleuve) | `lieux/maison-tante-polly/ep01-1884-allee-vers-maison`, couverture DVD | `gameplay-imagine.jpg` (cadrage complet) |
| 2 | Palissade de face | `lieux/palissade/photo-tv-tom-peint-la-palissade-ben` (forme seulement, couleurs faussées) | `gameplay-imagine.jpg` (palissade blanche à gauche) |
| 3 | Véranda | `lieux/maison-tante-polly/photo-tv-veranda-polly-tom-part-a-l-ecole` (forme seulement) | `gameplay-decor-seul.jpg` |
| 4 | Chemin | `ep01-1884` (sol, herbe de bord) | `gameplay-imagine.jpg` (chemin de terre) |
| 5 | Fleuve et bateau | `lieux/fleuve-mississippi`, `lieux/bateau-a-vapeur` | `gameplay-imagine.jpg` (fond) |
| 6 | Gros plan Tom + Huck | `personnages/tom-sawyer/ep01-1899`, `huckleberry-finn/ep01-1900` | `charadesign-imagine.jpg` |

## 7. Scène témoin : comment la lancer
`game/scenes/temoin_da.tscn` (palette lue dans `game/data/palette_da.json`, copie de `palette.json`).
```
godot --path game res://scenes/temoin_da.tscn --resolution 1600x900 -- --vue=depart --capture=sortie.png
```
Options : `--vue=depart|face|haut|contre`, `--tetes=5`, `--seuil=0.08`, `--sans-trait`, `--sans-ombre`, `--trait=0.85` (force). Captures : `temoin-{depart,face,haut,contre}-v5.png`.
Si on change `palette.json` : relancer `python travail/bible/palette.py` puis recopier le fichier dans `game/data/`.

## 8. Défauts visibles du témoin (à ne pas prendre pour le style final)
- Mannequins cylindriques : pas de vrai visage, pas de mains, pas de plis ; Polly regarde de travers.
- Le sol et la maison sont des boîtes, sans gouache ni relief ; arbre en boules.
- Ombre de la maison encore un peu tramée au bord supérieur (pas de filtre sous « dur » dans le moteur actuel).
- Vitesse non mesurée (scène minuscule).
