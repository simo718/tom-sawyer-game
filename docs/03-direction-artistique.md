# Direction artistique : faire « comme la série »

> Objectif : qu'une capture du jeu ressemble à une image de *Tom Sawyer* (1980).
> Références : `references/personnages/tom-sawyer/` et `references/lieux/` (captures de l'épisode 1).

## Ce qu'on observe dans la série
| | Personnages (cellulos) | Décors (fonds peints, Taizaburō Abe) |
|---|---|---|
| Couleur | **Aplats** : une couleur par zone, presque pas d'ombre | **Gouache** : la couleur varie, coups de pinceau visibles |
| Trait | **Brun très foncé**, fin et régulier | **De la couleur de l'objet**, en plus sombre, discret |
| Ombre | Rare, en aplat légèrement plus foncé | **Bleu-lavande** sur les faces à l'ombre (jamais gris) |
| Détails | Joues roses, gros yeux ovales, cheveux en boucles | Planches à clin dessinées, volets à lattes, troncs violacés |
| Lointain | — | Se fond dans un **bleu pâle** (collines, arbres) |
| Ciel | — | Dégradé bleu, **nuages en longues traînées** horizontales |

## Comment le jeu le reproduit
| Fichier | Rôle |
|---|---|
| `game/shaders/personnage.gdshader` | Aplat + ombre très discrète |
| `game/shaders/contour.gdshader` | Le trait autour des objets (« coque inversée ») |
| `game/shaders/decor.gdshader` | Peinture : pinceau, touches nettes, motifs de planches, ombre lavande, lointain bleuté, bosses du feuillage |
| `game/shaders/ciel.gdshader` | Ciel d'été bleu franc à gros nuages ronds (comme l'image de gameplay) |
| `game/shaders/feuillage.gdshader` | **Végétation dessinée** : feuillage en « paquets » de feuilles (bord dentelé, trait foncé, dessous dans l'ombre), touffes d'herbe haute, fleurs. Ce sont des cartes plates tournées vers la caméra, posées par `_feuillage_en_paquets()` et `_touffes_herbe()` dans `cour_polly.gd`. Le feuillage laisse passer des taches de soleil sur le chemin (`ombre_carte.gdshader`) |
| `game/shaders/ombre_ronde.gdshader` | Tache d'ombre plate sous les pieds de Tom |
| `game/scripts/ombres_peintes.gd` + `shaders/ombre_carte.gdshader` + `shaders/ombre_portee.gdshaderinc` | **Ombres portées peintes** : maisons, véranda, palissades et arbres projettent des ombres lavande à bord net, sur le sol, les murs et Tom. Calculées une seule fois au chargement |
| `game/shaders/pellicule.gdshader` | Filtre « film 1980 » : couleurs adoucies, noirs délavés, grain, vignette, **lissage des traits** (touche **F4**) |
| `game/scripts/materiaux.gd` | Fabrique les matériaux avec ces réglages |
| `game/scripts/fusion.gd` | Optimisation : regroupe les objets de même matériau (656 → ~130 objets à dessiner) |

## Palette relevée (épisode 1)
- **Tom** : peau `#FAC9A1`, cheveux châtain-roux `#78361F`, chemise beige `#DEB575`, pantalon bleu `#263DA3`, joues `#F08075`.
- **Maison de Polly (d'après l'image de gameplay, depuis le 01/12/2026)** : planches gris-beige `#C2BDAB`, volets vert olive `#737852`, boiseries blanc cassé `#F2F0E0`, toit brun `#80614F`, cheminée brique `#A85742`. (Dans l'animé : planches jaune pâle `#F5E399`, volets rouges `#BD4029`.)
- **Nature** : herbe `#70A64F`, feuillage `#59914D` (reflets `#BDD670`), troncs violacés `#705961`, chemin de terre rosé `#AB8F80`.

## Modèles sculptés avec Blender (depuis le 01/12/2026)
**Design des personnages :** `references/concept/charadesign-imagine.jpg` (Tom, Huck et le chien tels qu'on les veut dans le jeu).

| Personnage | Script | Modèle |
|---|---|---|
| Tom | `game/outils/blender/tom.py` | `game/modeles/tom.glb` |
| Huck | `game/outils/blender/huck.py` | `game/modeles/huck.glb` |
| Le chien | `game/outils/blender/chien.py` | `game/modeles/chien.glb` |

Les outils communs sont dans `game/outils/blender/commun.py` : chaque zone de couleur est **fondue** en une surface, **lissée**, **allégée** ; les détails du visage (yeux avec iris et reflets, sourcils, joues, bouche, taches de rousseur, boutons) sont des **autocollants** posés exactement sur la peau.

Refaire un modèle après une modification de son script :
`/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P game/outils/blender/tom.py -- game/modeles/tom.glb`

**Articulations (depuis la passe « personnages ») :** Tom et Huck ont des coudes (`avant_bras_g/d`) et des genoux
(`mollet_g/d`). Le jeu les rattache au bras et à la cuisse, puis l'animation (`ModelePersonnage.animer`) plie les
coudes au repos et en marchant, et plie le genou de la jambe qui revient vers l'avant.
**Ombrage :** `personnage.gdshader` arrondit les normales vers un cylindre (réglage `arrondi`) : la limite d'ombre
est une courbe nette au lieu de plaques irrégulières. L'ombre des arbres et des maisons est lue sur l'axe de chaque
pièce, pour ne pas salir les visages de taches.

Le jeu charge ces modèles s'ils existent (sinon il revient aux formes simples). Captures : `docs/captures/charadesign-v1-*.png`.
Les villageois sont encore en formes simples.

## Limites actuelles (formes provisoires)
- Les maisons sont des **boîtes** : on les remplacera par des modèles plus détaillés.
- **Performances** (objectif : jamais moins de 30 images/s) — mesurées le 01/12/2026 sans synchronisation verticale : **65 à 82 images/s** selon la vue (66 dans la pire, la vue de haut sur tout le village). Le jeu étant limité à 60 par l'écran, il reste de la marge pour la suite. Seul un petit à-coup au lancement.
- Essayé et écarté : l'anticrénelage **MSAA 2x** (trop cher : 66 → 40 images/s), remplacé par le lissage FXAA du filtre pellicule (presque gratuit).

## Captures de suivi
`docs/captures/cour-polly-v1.png` → `v5.png` (évolution du style ; v5 = ombres portées + lissage), `tom-v3-face.png` (Tom aux proportions de la série), `cour-polly-v5-haut.png` (vue d'ensemble), `cour-polly-v4-marche.png` (test de marche). Mesures détaillées : `docs/captures/bench/`.
