# Tom Sawyer — le jeu vidéo (notes pour Claude)

Fan-game personnel, non commercial, publié en open source le 07/12/2026 : https://github.com/simo718/tom-sawyer-game
(code MIT, contenus CC BY-NC-SA 4.0). Les captures de l'animé ne sont jamais publiées (voir `.gitignore`).
L'auteur est **débutant** (pas de programmation), travaille seul, parle **français** : Claude est
le chef de projet, explique simplement chaque étape et écrit le code.

## Ce que l'auteur veut
- Monde ouvert à Saint-Petersburg (Mississippi), d'après la série **Tom Sawyer (Nippon Animation, 1980)** :
  histoire, lieux, personnages. Le roman de Mark Twain seulement pour combler les trous.
- **Images cibles (prioritaires) :**
  - `references/concept/gameplay-imagine.jpg` : interface et scène de gameplay voulues ;
  - `references/concept/charadesign-imagine.jpg` : design de Tom, Huck et du chien.
    Ce design **prime sur l'animé** pour ces personnages.
- **L'animé est LA référence des lieux et des personnages** (rappelé par l'auteur le 28/12/2026) : formes, couleurs, objets, disposition.
  Exceptions déjà tranchées : la vue de départ, l'interface, Tom, Huck, le chien et la maison de Polly suivent l'image de gameplay.
- **SOURCE PRINCIPALE : les 49 épisodes en VF, sur la clé USB de l'auteur** (« Simo USB », `Tom Sawyer VF/`, donnée le 28/12/2026 : « hyper important, ce sera ta source principale »).
  Avant tout lieu, personnage, objet, animation ou quête : `docs/11-index-episodes.md` (qui dit où regarder), puis les images `references/episodes/plans/` (une par plan, sur le PC, jamais publiées).
  Outil : `python game/outils/episodes.py image <épisode> MM:SS [lieu] [nom]` (pleine qualité, clé branchée) ; `plans` et `planches` refont l'extraction. La clé est seulement lue, jamais modifiée.
  Les exceptions déjà tranchées (vue de départ, interface, Tom, Huck, chien, Polly et sa maison, Marie) restent valables.
- **Agent permanent `auditeur-anime`** (`.claude/agents/auditeur-anime.md`, demandé par l'auteur le 28/12/2026) : l'appeler AVANT de faire un lieu ou un
  personnage, puis APRÈS, et avant chaque publication. Registre : `docs/10-audit-anime.md`, à mettre à jour après chaque passage. Aucun lieu n'est fini sans lui.
  Planche de preuves : `python game/outils/planche_audit.py <lieu>`. Si le type d'agent n'est pas reconnu, donner sa fiche à lire à un agent `Explore`.
- **Une image Gemini n'est JAMAIS une référence** : repeinte à partir d'une capture du jeu, elle garde les erreurs du jeu. Elle ne sert qu'à compléter un angle que
  l'animé ne montre pas, et on lui donne alors les captures de l'animé, pas celles du jeu.
- **Tranché le 01/12/2026 :** la maison de Polly suit l'image de gameplay (plain-pied, planches gris-beige,
  véranda blanche côté chemin, volets vert olive), pas celle de l'animé. L'auteur veut avant tout le rendu de l'image.
- **La beauté avant la vitesse (tranché le 29/12/2026) :** « je veux la perfection visuelle », sans regarder si ce PC suit.
  L'ancienne règle « jamais sous 30 images/s » est abandonnée (les mesures plus bas sont de l'histoire).

## Organisation
- `game/` : projet **Godot 4.7.2** (GDScript, version sans .NET). Scène principale `scenes/jeu.tscn`.
- `game/scripts/` :
  - `jeu.gd` : chef d'orchestre (personnages, interactions, quêtes, commandes, options de test) ;
  - `hud.gd` : interface en couches, redessinées seulement quand elles changent ;
  - `cour_polly.gd` : le monde construit par le code ;
  - `tom.gd`, `pnj.gd`, `chien.gd` : les personnages ;
  - `modele_personnage.gd` : charge les modèles Blender (`.glb`), ou repli en formes simples.
- `game/outils/blender/` : scripts Blender qui sculptent les personnages.
  - `commun.py` + `tom.py`, `huck.py`, `chien.py` → `game/modeles/*.glb`.
  - Commande : `Blender -b --factory-startup -P game/outils/blender/tom.py -- game/modeles/tom.glb`
  - Les couleurs sont sur les sommets. Le nom du matériau donne l'épaisseur du trait (`trait`, `trait_fin`, `sans_trait`).
  - Les parties sont des « empties » posés aux pivots d'animation.
  - Dans Godot, les couleurs glTF demandent `linear_to_srgb()`.
- Personnages refaits par IA (Hunyuan3D + Mixamo) depuis le 01/12/2026 : voir `docs/05-personnages-3d.md`,
  scripts `game/outils/blender/preparer_ia.py` puis `assembler_mixamo.py` → `game/modeles/tom_ia.glb`
  (squelette + animations nommées en français, « attendre » aux bras refaits, « peindre » fait maison).
  Fichiers bruts dans `game/modeles/ia/` (ignorés par Godot). Tom l'utilise s'il existe (`tom.gd`, `jouer_action()`),
  sinon il retombe sur `tom.glb` ou les formes simples.
  Huck aussi depuis le 01/12/2026 : `game/modeles/huck_ia.glb` (squelette Mixamo 41 os + animations de Tom réutilisées),
  chargé par `pnj.gd` via la clé `ia` de sa tenue (`jeu.gd`).
  Le chien aussi : `game/modeles/chien_ia.glb`, squelette et animations faits par script (`animer_chien.py`),
  chargé par `chien.gd`. Les anciens `tom.glb`, `huck.glb`, `chien.glb` et les formes simples servent de repli.
- Piège capture : la fenêtre du jeu prend le focus ; si on tape au clavier pendant ce temps, Tom bouge sur la capture.
- **Skill `creer-personnage`** (`.claude/skills/creer-personnage/`) : la marche à suivre complète pour créer un
  personnage ou un animal (Gemini → Hunyuan3D → Mixamo ou script → Godot), avec les scripts de découpe des fiches.
- Marche/course de Tom et Huck : bras refaits dans `assembler_mixamo.py` (Mixamo les gardait écartés, « robot »), 02/12/2026.
- Maison de Polly refaite d'après l'image (02/12/2026, `docs/captures/maison-polly-v2-comparaison.png`) : murs beige kaki,
  toit brun clair qui couvre aussi la véranda, volets ocre, vitres bleu-gris, bordures beiges (pas blanches).
- **Kaggle (GPU gratuit, 03/12/2026)** : compte de l'auteur, CLI `~\.kaggle-cli\Scripts\kaggle.exe` (jeton d'API personnel, jamais dans le dépôt).
  Vues des persos dans le dataset privé `<compte>/tom-sawyer-persos`. `game/outils/kaggle_hunyuan.py` = Hunyuan3D-2 multi-vues
  (forme + texture) sur 2×T4, ~20 min ; pièges : épingler transformers 4.49 / diffusers 0.32.2 / huggingface_hub<0.30.
  Essai Tom (`game/modeles/ia/tom-kaggle.glb`, `docs/captures/tom-kaggle-v1-vues.png`) : propre mais visage plus pauvre et
  ruban du chapeau noir → le Tom du site Hunyuan (V3) reste meilleur. Kaggle sert aux personnages secondaires et aux essais.
- **Tante Polly** (07/12/2026) : `game/modeles/polly_ia.glb`, PNJ au pied de la véranda. Script Mixamo
  `game/outils/mixamo/mixamo.js` (animations par l'API, sans clics), `assembler_mixamo.py --garder-bras --jupe`
  pour une robe longue. Détails : `docs/05-personnages-3d.md`.
- **Peinture projetée limitée au lointain** (07/12/2026) : `proj_debut` (34 m) / `proj_fondu` (10 m), uniformes
  globaux dans `project.godot`. Avant, elle bavait sur tout le décor proche dès que Tom marchait
  (`docs/captures/bilan-0712-*.png`) ; le décor proche doit maintenant être beau en vraie 3D.
- Plan décidé le 07/12/2026 : personnages secondaires par IA, puis vrais modèles (maison, palissade, arbres),
  puis Forward+ avec vraies lumières.
- **Palissade en biais + potager bas** (07/12/2026, `docs/captures/palissade-v2-depart.png`) : après le portillon,
  la palissade est va de x=12,5 à `X_COIN_PALISSADE` (9,6) en venant vers la caméra (`x_palissade(z)` dans
  `cour_polly.gd`), piquets 1,2 m plus larges ; plants du potager plus bas : la maison et Polly se voient.
- **Ombres portées en forme du corps** (07/12/2026, `docs/captures/ombres-v2-depart.png`) : `shaders/ombre_projetee.gdshader`,
  passe de plus (`next_pass`) du matériau des modèles IA, aplatie au sol le long du soleil, pochoir (stencil) contre
  la double ombre ; `placer_ombre()` donne la hauteur du sol et cache la tache ronde. Piège : une COPIE du maillage
  animé coûtait ~4 ms par personnage (59 → 30 i/s) ; en `next_pass` c'est gratuit.
- **Voisin et promeneuse** (07/12/2026) : concepts Hunyuan (« 概念设计 », texte → image, sans envoi de fichier) →
  « 高模生成 » → `game/modeles/ia/{voisin,promeneuse}-hunyuan.glb` (+ `-concept.png` dans `references/concept/personnages/`).
  **Mixamo les refuse** (« Unknown error while generating motion ») avec décimation, voxels (`alleger_voxel.py`) ou
  quads réguliers (`--quad`), squelette 41 ou 25 os, repères refaits ; Polly, renvoyée en test, passe. Cause inconnue.
  Le corps de `PUT /api/v1/characters/<id>/rig` est connu (voir `docs/05-personnages-3d.md`).
  **Contourné le jour même** : `game/outils/blender/rig_auto.py` pose le squelette 41 os de Polly sur le corps
  (repères en cm, poids automatiques, repos replié comme Polly) → `assembler_mixamo.py` accepte le `.blend`.
  `voisin_ia.glb` et `promeneuse_ia.glb` sont dans le jeu (`docs/captures/habitants-v5-depart.png`).
- **Arbres modelés dans Blender** (07/12/2026, `docs/captures/arbres-v2-comparaison.png`) : `game/outils/blender/arbre.py`
  fabrique 4 troncs soudés (modificateur « peau » + lissage + noeuds) : tronc en S, fourche, grosses branches qui
  s'écartent ; repères vides `lobe_N` au bout des branches → `game/modeles/arbres/arbre_{0..3}.glb`.
  `_arbre()` (`cour_polly.gd`) les charge (matériau `m.tronc`, échelle t) et pose les paquets de feuilles sur les
  repères ; repli `_arbre_simple()` (anciens cylindres) si les fichiers manquent. ~48 i/s en 1600×900.
  Commande : `blender -b --factory-startup -P game/outils/blender/arbre.py -- game/modeles/arbres 4 [planche.png]`
  puis `godot --headless --path . --import`.
- **Vraies lumières, rendu Forward+** (07/12/2026, `docs/captures/lumieres-v5-comparaison.png` : image / compatibilité pâle / Forward+) :
  un `DirectionalLight3D` « Soleil » (`_environnement()` de `cour_polly.gd`) calcule les ombres portées en direct.
  Le style peint est gardé : decor, feuillage et personnage calculent DEUX couleurs (au soleil / dans l'ombre)
  et `light()` choisit selon `ATTENUATION` (`shaders/ombre_reelle.gdshaderinc`, ALBEDO = 1, ambiante noire).
  `ModelePersonnage.ombres_reelles()` : vrai hors compatibilité ; alors pas de carte peinte ni d'ombres maison
  des personnages. Pièges : les cartes de feuilles tournées vers la caméra mettaient TOUT à l'ombre → elles ne
  projettent rien, l'ombre des feuillages vient de boules invisibles (`_ombre_feuillage`, `DENSITE_OMBRE_FEUILLAGE`
  = taches de soleil) ; sol, lointain, eau, herbe et cailloux ne projettent rien (`_SANS_OMBRE`).
  Ombre orthogonale sur 45 m, carte 2048, filtre « très bas ». ~35 i/s en 1600×900 (43 sans ombres, `--sans-ombre`).
  `--ombres-peintes` ou `--rendering-method gl_compatibility` : ancien système, mais l'image y est pâle (à corriger).
- **Vitesse en Forward+ (07/12/2026)** : ~30,5 ms de carte graphique en 1080p (≈ 32 i/s avec ombres, contre 29 avant).
  Le filtre pellicule, devenu neutre avec la peinture projetée, est remplacé par le lissage FXAA de Godot
  (`_activer_projection`, -2,5 ms) ; `decor.gdshader` ne calcule plus deux fois bruit, brume et peinture.
  Mesuré : moteur « Mobile » plus lent (35 ms), échelle 3D + FSR sans gain (FSR coûte trop sur la HD P530).
  Coûts restants : décor ~8 ms (dont troncs ~3), ombres ~4, personnages ~2,5, feuillage ~1,5, base ~3,5.
  `_capturer` affiche maintenant le temps carte graphique / processeur. Mesures bruitées (fond d'écran animé,
  navigateur) : comparer en alternant plusieurs lancements.
  Options de mesure : `--cacher-shader=decor,feuillage`, `--cacher-mat=tronc` (noms `m.xxx` de cour_polly.gd),
  `--cacher-arbres`, `--compter` (triangles par groupe), `--fond-uni`, `--filtre-ombre=N`, `--carte-ombre=N`, `--echelle-3d=x`.
- **Style « anime » des personnages (07/12/2026, inspiré des jeux d'animation Bandai Namco ; l'image cible reste prioritaire)**,
  `docs/captures/style-anime-v1-comparaison.png` (image / avant / après) :
  - **Piège : le trait des personnages IA n'avait jamais marché** : avec un squelette, Godot ignore le gonflement
    du maillage (`VERTEX += NORMAL * e` sans effet). Le contour a donc un mode « trait à l'écran » (`trait_ecran`, pixels
    en 1080p, `contour.gdshader`) qui écrit POSITION ; il donne aussi des traits intérieurs (bras devant le corps).
    `recul_trait` (1,5 cm) évite de gribouiller yeux et mèches.
  - Ombrage net en deux tons (`STYLE_OMBRE`, `STYLE_SEUIL` dans `materiaux.gd`) avec une « lumière de personnage » venue
    d'en haut à droite de la caméra (`lumiere_personnage`), liseré de lumière (`force_liseret`) ; à l'ombre d'un arbre,
    le personnage s'assombrit plus doucement.
  - Restent : visages et textures IA un peu flous, ombre portée des personnages peu visible, rendu de secours pâle,
    maison Kaggle toujours « QUEUED ».
- **Style « anime » du décor (07/12/2026)**, `docs/captures/decor-anime-v1-comparaison.png` (image / sans / avec) :
  - Trait d'encre calculé à l'écran (`shaders/trait_ecran.gdshader`, rectangle collé à la caméra, `_ajouter_trait_ecran()`
    dans `jeu.gd`) : saut de profondeur = silhouette (piquets, troncs, cailloux), cassure de pente = angle. Profondeur
    seule (relire les orientations coûtait ~6 ms), s'efface de 18 à 32 m (la peinture projetée a ses traits).
    Les personnages s'écrivent dans le pochoir (valeur 2, `personnage.gdshader`) et le trait les évite (sinon visages sales).
    Coût ~2,7 ms en 1080p (≈ 30 i/s) : la copie de la profondeur par Godot, pas le nombre de lectures.
    `--sans-trait-ecran` le coupe. Forward+ seulement.
  - Maison : murs gris-olive (0.63, 0.62, 0.49) et volets olive-brun (0.57, 0.54, 0.30), couleurs mesurées sur l'image.
  - Restent : composition à droite (gros tronc et buissons trop présents par rapport à l'image), potager devant la maison,
    halo lumineux (« glow ») non essayé faute de marge de vitesse.
- Maison sur Kaggle (`<compte>/hunyuan-maison`) : restée « QUEUED » des heures le 07/12 (file d'attente GPU).
- **Sons** (09/12/2026) : le jeu était muet. `game/outils/fabriquer_sons.py` (Python seul, sans numpy, graines fixes)
  fabrique `game/sons/*.wav` : fleuve, vent, machine du bateau (boucles fondues bout à bout), 4 oiseaux, pas sur terre et
  sur herbe (×3), saut, atterrissage, pinceau, lance-pierre, impact, plouf, bip de voix, sifflet du bateau. Rien de téléchargé.
  `scripts/sons.gd` (`Sons`, groupe « sons ») : bus « Ambiance » et « Effets » créés par le code ; fleuve = source 3D qui suit
  Tom le long de la rive ; machine et sifflet voyagent avec le noeud `Bateau` ; oiseaux = 3 sources 3D placées au hasard ;
  pas = distance parcourue (0,85 m marche, 1,7 m course), sol « terre » sur le chemin et la plage, sinon « herbe ».
  Appels : `jouer("nom", position?, volume)`, `parler(texte)`. Branchés dans `jeu.gd` (`_son`, `_parler`) et `caillou.gd`.
  Pièges : un .wav importé ne boucle pas seul → boucle réglée dans `_charger()` ; l'import par défaut est en QOA, donc
  `loop_end` = `get_length() * mix_rate` (PAS `data.size() / 2`, ce qui bouclait sur 2 s au lieu de 12).
  Options : `--sans-son`, `--tester-son` (avec `--marcher`) : vérifie chargement, boucles, lecture, pas, crête sur Master.
  Aucun coût de vitesse mesuré (36,4 i/s avec et sans son, 1600×900). **Niveaux et qualité à juger à l'oreille** (non vérifiés).
  Pas de musique (une musique synthétisée sonnerait mal) : reste à faire (ticket 5).
- **Passe « composition à droite + potager »** (09/12/2026, `docs/captures/visuel-v0-depart.png` → `visuel-v2-depart.png`) :
  les deux gros troncs de droite reculés vers le bord (x 21,2 et 21,4, échelle 1,35 / 1,55) : ils étaient trop larges et
  trop à gauche par rapport à l'image ; buissons du premier plan et de la bordure de chemin réduits (échelle 0,5-0,95) :
  on revoit le bord du chemin et les enfants au fleuve ; plants du potager remontés (tuteurs 1,3 / 1,6 m) pour dépasser
  la palissade comme sur l'image, la maison et Polly restent visibles. Vitesse inchangée (36 i/s ; une mesure à 17-20 i/s
  était du bruit : navigateur ouvert). Passe « herbe et chemin » (`visuel-v4-depart.png`) : herbe du bord droit moins dense (430 touffes
  au lieu de 520), plus basse (0,27-0,56) et moins en pointes (`elancement` 0,55, trait plus doux) ; chemin : 16 fissures fines
  et presque droites (au lieu de 46 en zigzag), 150 cailloux (au lieu de 240). 38 i/s. Piège : à 330 touffes le bord
  devenait nu (trop clairsemé par rapport à l'image). Restent : visages de Tom/Huck, maison pas assez détaillée
  (cheminée en brique, véranda), fond de feuillage à gauche.
- **Monde ouvert, étape 1 : la rue principale** (15/12/2026, `docs/captures/monde-rue-v3.png`, départ inchangé `monde-depart-v1.png`) :
  `game/scripts/village.gd` (`Village`, appelé par `_construire()` de `cour_polly.gd`). `Village.LIEUX` = table des lieux (id, nom, x,
  côté N/S de la rue z=13, taille, étages, icône) lue par le monde ET par la mini-carte (`hud.gd`, `CARTE_MONDE` élargi à x -110..90).
  Devantures à étage d'après la série : épicerie St. Petersburg Grocery, boulangerie Lawrence, boucherie Harper, bureau du shérif (côté N),
  saloon & hôtel (balcon), magasin Rogers, maison jaune (côté S), grange rouge, puits sous tonnelle (-78,13), lanternes, barres d'attache.
  Trottoirs de planches sans collision (hauteur 0,14 m, Tom ne monte pas de marche), poteaux/corps avec collision. Enseignes = `Label3D`.
  Aucun coût de vitesse au départ (32 i/s, hors champ). Arbre (-25,10) retiré (il était dans la rue). `--carte=` plante (fond de carte pas prêt) : à corriger.
  Restent : église + cimetière (colline), école, bois + cabane de Huck, débarcadère, île Jackson, relief (le sol est plat), PNJ dans la rue,
  intérieurs, boucherie/shérif à détailler d'après `references/lieux/`.
- **Monde ouvert, étape 2 : colline de l'église et cimetière** (15/12/2026, `docs/captures/monde-eglise-v6.png`, `-v7-parvis.png`, `-v7-cimetiere.png`) :
  `game/scripts/quartier_eglise.gd` (`QuartierEglise`, appelé par `Village.construire`). **Premier relief du jeu** : `QuartierEglise.hauteur(x, z)` donne
  l'altitude du sol (colline ovale centrée (-96,-11), 4 m de haut, plateau au sommet) ; maillage généré + collision `trimesh` (nœud `Colline`) ;
  normales calculées à la main. Église en planches blanc-bleu à pignon et clocheton (-104,-5), cimetière (stèles, croix, barrière blanche à portillon),
  chemin de terre collé au relief, 9 arbres. Tom, Huck et le chien ont `floor_snap_length = 0.6` (descentes). Vérifié : Tom monte (31°) et descend.
  **Pièges** : (1) `--position` pose maintenant Tom à `hauteur()+0.1` (à 0 il tombait SOUS le terrain, qui est à face unique) ;
  (2) les dômes de `_lointain` (collines à 105-125 m) et ses bosquets engloutissaient la zone : ils sont écartés autour de la colline ;
  (3) `--cacher=` veut un chemin complet depuis `Jeu` : `--cacher=CourPolly/Colline` ; le nombre d'objets dessinés ne change pas si le lieu est hors champ.
  Tout nouveau lieu sur du relief doit prendre sa hauteur dans `hauteur()` (ou une fonction équivalente). L'ancienne église en boîtes de `_voisinage()` est supprimée.
- **Monde ouvert, étapes 3 à 6 : école, bois + cabane de Huck, débarcadère, île Jackson** (15/12/2026,
  `docs/captures/monde-ecole-v1.png`, `monde-bois-v1.png`, `monde-bois-v3-cabane.png`, `monde-quai-v1.png`, `monde-ponton-v1.png`, `monde-ile-v2.png`) :
  - `game/scripts/relief.gd` (`Relief`) : relief général. `COLLINES` (église, école), `hauteur(x,z)`, `terrain()`, `route()` (chemin de terre
    qui suit le sol), `proche()`. `QuartierEglise.hauteur()` y renvoie. Un nouveau lieu en relief = une entrée dans `COLLINES`.
  - `quartier_ecole.gd` : école en L à deux étages (planches vert-olive, pignon central, clocheton, cheminées) sur sa colline (-4,70),
    chemin de terre depuis la rue. `quartier_bois.gd` : 36 arbres + sous-bois à l'est (64,6), clairière de Huck (tonneaux, troncs
    tombés, foyer) et cabane dans l'arbre (plate-forme + échelle) au bord du fleuve (60,-19). `quartier_fleuve.gd` : quai de pierre,
    ponton de bois (x=40, rampe + garde-corps avec collision), balles de coton, entrepôt, barque, radeau, lanterne ; île Jackson
    (-58,-74) avec feu de camp (marmite sur trépied) : **sans collision, pas encore accessible** (il faudra le radeau).
  - Le mur invisible de la rive (`_fleuve()`) est coupé en deux pour laisser passer le ponton (`QuartierFleuve.ouverture_mur()`).
  - `Village.LIEUX` accepte `cote = "C"` (x, z = centre) et `sans_plan = true` ; la mini-carte les lit (icônes livre / arbre / ancre).
  - **Peinture projetée éteinte hors de la vue de départ** (`_maj_projection()` dans `jeu.gd`) : elle s'efface quand la caméra s'éloigne
    de 8 à 22 m du point de départ ou se tourne (sinon la maison de Polly bavait au-dessus du fleuve vu d'ailleurs). Départ inchangé.
  - Pièges : `var dx := ...` sur un champ de Dictionary = erreur de type (écrire `var dx: float = ...`) ; le jeu se bloque alors au lancement
    sans fenêtre : toujours lancer avec `timeout` et lire les `SCRIPT ERROR` du journal. Vitesse : ~30 i/s en 1600×900 vers les bois
    depuis le ponton (zone dense), 31-32 au départ.
  - Restent : monde plus grand (autre rive, grotte, maison hantée), accès à l'île par le radeau, PNJ et intérieurs, aucun commit fait.
- **Bâtiments de la rue modelés dans Blender** (15/12/2026, `docs/captures/monde-batiments-{a,b,c,d}.png`) : `game/outils/blender/devanture.py`
  fabrique un `.glb` par lieu dans `game/modeles/rue/` (épicerie, boulangerie, boucherie, shérif, saloon, Rogers, maison jaune) : bardage
  à clins en volumes (ouvertures creusées), fenêtres à carreaux + appui + linteau, volets à lames, porte à panneaux, poteaux à socle /
  chapiteau / contrefiches, auvent sur chevrons, balcon à balustres du saloon, corbeaux, cheminée de brique, trottoir planche par planche.
  Dimensions LUES dans `Village.LIEUX` (`village.gd`) : les collisions n'ont pas bougé. Un objet par matériau, nommé comme le matériau du jeu
  (`mur`, `volet`, `poteau`, `store`, `panneau`, `corniche`, `toit` = palette du bâtiment ; `vitre`, `boiserie`, `porte`, `brique`, `fondation`,
  `plancher`, `planches` = `c.m`). `Village._devanture_modele()` les charge ; repli sur `_devanture_boites()` (anciennes boîtes) si le `.glb` manque.
  Commande : `blender -b --factory-startup -P game/outils/blender/devanture.py -- game/modeles/rue [id ...] [--apercu=dossier]`
  puis `godot --headless --path . --import`. ~3 000 à 11 000 triangles par bâtiment ; 47-48 i/s en 1600×900 dans la rue.
  **Blender MCP pas connecté ce jour-là** (port 9876 muet) : tout fait en Blender sans fenêtre (`-b`). Restent : maison jaune / Rogers /
  boucherie à détailler d'après `references/lieux/`, textures peintes, intérieurs, grange et puits encore en boîtes.
- **Maison jaune, Rogers, boucherie, grange, puits modelés dans Blender** (15/12/2026, `docs/captures/monde-{maisonjaune,rogers,boucherie,grange,puits}-v2.png`,
  `-boucherie-v3.png`) : `devanture.py` fabrique aussi `maison_jaune.glb` (pignon sur la rue, porche à balustres, lucarne, cheminée), `grange.glb`
  (planches verticales, fronton central, fer à cheval bleu, porte coulissante à croix, annexe en appentis, barre d'attache) et `puits.glb`
  (margelle de briques, pergola à contrefiches en Y, treuil à manivelle, pavage de galets). Boucherie : vitrines 3×3 entre pilastres, jambons ;
  Rogers / épicerie : fenêtres à frontons (`orne`), panneaux peints sur les flancs. Dimensions de la grange = `Village.GRANGE` (lue par le script),
  porche de la maison jaune = `Village.POTEAUX_PORCHE`. `Village._poser_modele()` = chargeur commun ; replis `_grange_boites()` / boîtes si un `.glb` manque.
  Commande : `blender -b --factory-startup -P game/outils/blender/devanture.py -- game/modeles/rue [id ...] [--apercu=dossier]` (ids : ceux de `LIEUX`, `grange`, `puits`).
  Piège : un nom d'objet sans matériau correspondant (`joint`, `poteau`…) est ignoré avec un avertissement et la pièce disparaît : toujours lire les `WARNING` de Godot.
  Piège capture : en `--camera` de test, une caméra hors du sol montre une bande cyan ; lacet 0 regarde vers -z, 180 vers +z. 36-55 i/s en 1600×900.
  Restent : textures peintes, intérieurs, PNJ dans la rue, `critique-visuelle` pas encore appelé sur ces lieux.
- **Habitants de la rue principale** (15/12/2026, `docs/captures/habitants-rue-v2.png`, `-v3-sherif.png`, `habitants-depart-v1.png`) :
  `game/scripts/habitants_rue.gd` (`HabitantsRue.liste()`) : 11 personnages d'après la bible et `references/personnages/` - shérif Collins (gilet marine à étoile,
  moustache), adjoint Pat (ronde dans la rue), Joe Harper, boulanger, Amy Lawrence, épicier, John et Ben Rogers, Muff Potter (titube devant le saloon),
  un passant et une dame (modèles IA du voisin et de la promeneuse, réutilisés, ils marchent). Posés dans `_ajouter_personnages()` de `jeu.gd` ;
  `--sans-habitants` les retire. Les « tenues » acceptent maintenant `gilet` (+ `etoile`), `moustache`, `chapeau = "casquette"` et `largeur`
  (`modele_personnage.gd`). `Pnj.ronde` (points du monde, `vitesse_ronde`) : promenade en boucle avec pauses de 2-5 s, arrêt et face à Tom pendant un dialogue.
  Positions : devant le trottoir (z = 10,4 côté nord, 15,6 côté sud) pour ne pas entrer dans les poteaux d'auvent (z = 9,7 / 16,3).
  **Piège corrigé** : `Fusion.fusionner_personnage` écrivait les couleurs en sRGB dans COLOR, que le shader lit en linéaire : tous les personnages
  fabriqués par le code (fillettes, enfants, habitants) avaient les tons sombres délavés ; corrigé par `srgb_to_linear()`.
  Limites (avant leur refonte Blender, voir l'entrée suivante) : formes simples sans visage détaillé ni contour ;
  pour les refaire en Hunyuan + Mixamo, skill `creer-personnage` (shérif, Joe, Amy, Muff en priorité). Vitesse : la vue en enfilade de la rue
  tombe à 26-29 i/s sur la HD P530 (déjà 28,5 sans habitants ; ils coûtent ~2,5 ms), 32-40 ailleurs.
- **Les neuf habitants refaits dans Blender 5.2** (15/12/2026, `docs/captures/habitants-blender-{rue,gros-plans,planche-tetes}.png`) :
  `game/outils/blender/habitants.py` (méthode de `huck.py` + `commun.py`, un dictionnaire par personnage) fabrique `game/modeles/habitants/{collins,pat,
  boulanger,epicier,john_rogers,muff,joe,ben,amy}.glb` : yeux de dessin animé (`oeil`), sourcils/joues/rides/bouche collés, cheveux (court, couronne,
  boucles, carré + queue), moustaches, chapeaux (feutre de shérif, cabosse de Muff, casquettes), gilet (marine + étoile dorée, cordon noir), tablier d'une
  seule pièce, bretelles, col à volants d'Amy, plis dessinés ; ~12 000 faces chacun, mêmes pivots que Huck (corps, jambes, bras, tête, coudes, genoux), donc la marche
  de `ModelePersonnage.animer` marche telle quelle (Pat et Muff patrouillent). `HabitantsRue.liste()` : clé `glb` dans chaque tenue (les formes simples restent en repli si
  le fichier manque) ; `Pnj` applique `echelle` / `largeur` au modèle `.glb`. Commande : `blender -b --factory-startup -P game/outils/blender/habitants.py --
  game/modeles/habitants [id ...] [--apercu=dossier]` puis `godot --headless --path . --import`. Vérifié avec Blender 5.2 (un avertissement « gilet.001 not valid » pour Joe, sans effet visible).
  **Piège corrigé** : `Fusion.fusionner_glb` convertissait les couleurs glTF en sRGB (`linear_to_srgb`) alors que le shader lit COLOR en linéaire :
  tous les `.glb` sculptés étaient délavés (pantalon sombre → gris clair). Retiré. Pas de squelette ni d'animations « parler » comme Tom/Huck/Polly (corps rigide articulé).
  `critique-visuelle` 3 tours (15/12/2026) : 5 → 6/10 ; Muff, Collins, Amy, Ben reconnaissables ; corrigé d'après les références (Pat maigre visage long, John moustache
  noire visage large, Muff yeux tombants + foulard rouge, Ben tête nue joufflu, Collins chapeau noir et sourcils sévères, Joe boudeur, têtes agrandies par `tete_glb`).
  Paramètres de fiche : `visage_large`/`visage_long`/`double_menton`, `paupieres` (0-1), `sourcil_epais`, `humeur` (neutre, severe, boude, surpris, ouvert, travers, doux, sourire).
  Restent (critique) : tous partagent la même mimique/yeux, cou long et fin, épaules en boudins à coutures, tabliers en « boule », jaw grumeleuse de John/Ben, épicier peu distinct
  (essai de lunettes rondes abandonné : le fil fin sort granuleux du remaillage). 42-46 i/s dans la rue, 34 au départ (1600×900), `--tester-actions` sans erreur.
- **Pat refait avec Hyper3D (Rodin)** (16/12/2026, `docs/captures/pat-hyper3d-comparaison.png`) : `game/modeles/pat_ia.glb`, généré en ~2 min
  par le connecteur MCP `hyper3d` depuis les vues face / profil / dos (crédits Hyper3D). Puis `normaliser_hyper3d.py` → `alleger_voxel.py` →
  `preparer_ia.py --serre` → `rig_auto.py` sur `tom-squelette.fbx` (celui de Polly fait marcher accroupi) → `assembler_mixamo.py` avec `tom-anims`.
  Critique : fidélité 8/10, animation 4,5/10. Détails et défauts restants : `docs/05-personnages-3d.md`.
- **Modèles 3D : Pixal3D sur Google Colab** (16/12/2026, `docs/captures/pat-pixal3d-comparaison.png`) : l'auteur a demandé d'abandonner
  Hunyuan open source pour le meilleur modèle libre actuel. `python game/outils/colab_3d.py <nom> [...]` envoie `<nom>-face.png` sur une T4
  gratuite et range `game/modeles/ia/<nom>-pixal3d/<nom>.glb` (~17 min machine neuve, ~6 min ensuite ; `--hunyuan` = ancien modèle). Critique à
  l'aveugle : Pat Hyper3D (payant) 8, Pixal3D 6, Hunyuan 2.1 5 ; Ben Pixal3D 7, Hunyuan 5,5. Détails et pièges : `docs/05-personnages-3d.md`.
- **Retour à Hyper3D, John / boulanger / épicier dans la rue** (18/12/2026, `docs/captures/habitants-hyper3d-{sud,boulanger,epicier}.png`) :
  l'auteur a tranché « on reste sur Hyper3D » (payant, avec son accord à chaque génération) ; Pixal3D sur Colab reste en secours gratuit.
  Chaîne de Pat (3 vues face/profil/dos → `normaliser_hyper3d.py` → `alleger_voxel.py` → `preparer_ia.py --serre` → repères lus sur une vue
  de face avec grille en cm → `rig_auto.py` sur `tom-squelette.fbx` → `assembler_mixamo.py` avec `tom-anims`), plus deux ajouts :
  - `assembler_mixamo.py --tablier` : le pan du tablier (reconnu par sa couleur) est rattaché au bassin, et sous le coude seuls les sommets
    à l'extérieur des mains suivent les bras (rig_auto collait le tablier aux mains et aux jambes : il se déchirait).
    « attendre » et la marche sont propres ; **« parler » déchire encore** le boulanger et l'épicier → clé de tenue `sans_parler = true`
    (`pnj.gd` garde « attendre » en dialogue). Ces trois PNJ n'ont pas de ronde.
  - **DA cel shading** : la texture Hyper3D est ombrée de façon réaliste (rappel de l'auteur : « t'as oublié la DA en 3D cel shading ? »).
    `game/outils/aplats_texture.py entree.png sortie.png [12]` la remet en aplats (familles de couleurs, noirs gardés),
    puis `assembler_mixamo.py ... --texture=<nom>_couleur_aplats.png`. **Pat n'est pas encore passé aux aplats.**
  - Restes : taches noires de cuisson sur les côtés des tabliers (pas dues à `--serre`), « parler » des modèles à tablier.
  - Les `.glb` Hunyuan de Collins, Joe, Amy et Muff (générés le 16/12) ne sont **pas** sur ce PC (restés sur l'autre ordinateur du Chrome piloté).
- **mixamo-mcp** (18/12/2026, demandé par l'auteur) : https://github.com/drhema/mixamo-mcp installé dans `~/outils/mixamo-mcp` (venv), **adapté à Windows**
  (verrou `msvcrt` dans `worker.py`, chemins au lieu de `dir_fd` dans `mcp_client.py` ; 34 tests sur 35, le dernier ne peut pas créer de lien symbolique).
  Service : `~/outils/mixamo-mcp/lancer.cmd serve` (port 8765), serveur MCP `mixamo` déclaré dans `.mcp.json` (entrée `game/modeles/ia/mixamo-mcp/entree`,
  sortie `.../sortie`). **À faire par l'auteur** : `lancer.cmd login` (coller lui-même le jeton Mixamo) et charger l'extension `chrome/` dans Chrome
  (mode développeur) sur ce PC, connecté à Mixamo en anglais. Intérêt : vraies animations d'adulte (la marche de Tom ne va pas aux adultes).
- `game/outils/decouper_hud.gd` : découpe les images de l'interface dans l'image de gameplay.
- `game/textures/` : textures d'aquarelle **CC0** (Jonas Voland / Voxel Core Lab, licence jointe).
  Le shader décor n'en garde que les variations (`peinture`, `force_peinture`, `echelle_peinture`).
  Importées en VRAM compressée + mipmaps (régler le `.import` si on en ajoute). Pack complet : `references/textures-cc0/`.
- `docs/` : bible de la série, guide des épisodes, direction artistique, gameplay, captures de suivi.
- `references/` : captures de l'animé rangées par lieu et par personnage.
  `photo-tv-*` = photos de la télé ; les originaux HEIC sont dans `_photos-tele-originales/`.

- **Tom refait par Hyper3D, branché dans le jeu** (18/12/2026, `docs/captures/tom-p2-comparaison.png`, `tom-h3d-depart.png`, `tom-h3d-marche.png`) :
  essai « refonte P2 » : mon Tom fait par script (`tom_da.py`, palette par zones, visage dessiné `dessiner_visage.py`, shaders `personnage_da` / `visage_da`)
  a eu 5/10 puis 5,5/10 en critique à l'aveugle (5 de proportions et de modelage) ; il reste dans le dépôt (scène témoin `scenes/temoin_da.tscn`, bible `docs/bible-da/`).
  Hyper3D (1 génération payante, accord de l'auteur, 3 vues `references/concept/personnages/tom-{face,profil,dos}.png`) est bien plus fidèle :
  `game/modeles/tom_h3d.glb` (24 000 triangles), **branché dans `tom.gd`** (`MODELE_IA`, hauteur 1,16 m exportée, 1,77 m dans le jeu comme avant). Chaîne :
  `normaliser_hyper3d.py` → `alleger_voxel.py` → `preparer_ia.py --serre` → **`allonger_jambes.py`** (jambes +6 cm, nouveau) → `rig_auto.py` (repères
  `game/modeles/ia/tom-hyper3d/reperes-long.json`) → `assembler_mixamo.py --texture=tom_couleur_final.png`. Texture : aplats (20 familles) sauf **l'île du visage
  gardée telle que cuite** (les aplats effaçaient les yeux), bleu du pantalon renforcé. Piège : l'alpha de `tom_couleur.png` est partout à 255, le fond est noir ;
  les îles d'UV sont éclatées (ne pas chercher le visage par composantes connexes : passer par les UV des polygones du visage, `travail/tom_da/masque_visage.py`).
  Critique : 5,5/10 deux fois, mais elle se contredit (tête trop grosse puis trop petite) ; l'auteur a validé le branchement. 35 i/s en 1600×900, `--tester-actions` sans erreur.
  Restent : yeux petits à distance de jeu, ligne d'ombre dure sur le visage en trois-quarts, texture peinte plutôt qu'en aplats nets, ruban du chapeau seulement de profil,
  portrait du HUD (`hud.gd`) pas refait. Ancien Tom : `modeles/tom_ia.glb` (non supprimé).
- **Passe « végétation, quête, sauvegarde »** (22/12/2026, `docs/captures/passe-2212-comparaison.png` : avant / après / image) :
  - **Peinture projetée COUPÉE par défaut** (elle délavait ciel, bateau et arbres du fond) ; `--avec-peinture` la remet (`--sans-peinture` n'existe plus).
    Le filtre pellicule est coupé en Forward+ (FXAA de Godot + saturation 1,08 dans l'`Environment`).
  - **Feuillage en vraies feuilles** : `game/outils/dessiner_feuilles.py` (numpy + Pillow) dessine `textures/feuilles_forme.png` et `feuilles_encre.png`
    (4 paquets × 3 tailles de feuilles), lues par `feuillage.gdshader` (`rangee_feuilles` 0 arbres, 1 buissons, 2 plantes basses). Calculées dans le shader,
    les mêmes feuilles coûtaient +8 ms. Trait franc sur la silhouette seulement (sinon « choux-fleurs »). Coeurs des arbres réduits (0,62). Un buisson
    collé à la caméra devient transparent (pointillé).
  - **Écorce** : `motif = 3` de `decor.gdshader`. Trois gros troncs séparés à droite (70, 80, 97 % de l'écran), ciel et bateau dégagés.
  - **Trame sur Tom et chien rose = ombre du personnage sur lui-même** : `LIGHT_VERTEX` décalé de 60 cm vers le soleil dans `personnage.gdshader`
    (5 cm le long de la normale pour les décors). Ne pas accuser les textures : comparer d'abord avec `--sans-ombre`.
  - **Quête de Huck jouable** (`scripts/quete_huck.gd`) : parler → sentier → clairière → 3 boîtes au lance-pierre (aide à la visée 28°) → cabane. Étoile sur la carte.
    La cabane traversait l'entrepôt : `ARBRE_CABANE` déplacé en (73, -19), nouveau `SENTIER_CABANE`. Huck et le chien réapparaissent près de Tom s'ils sont coincés.
  - **Sauvegarde automatique** (`scripts/sauvegarde.gd`, `user://partie.json`) et **menu de pause** (`scripts/menu_pause.gd`, Échap / Start).
    Toute option de test IGNORE la sauvegarde ; `--partie=nom` utilise un fichier à part.
  - **Essais automatiques** : `game/outils/essais_jeu.gd`, `--essai=quete|menu|sauver|relire [--photos=dossier]` (`sauver` puis `relire` avec `--partie=essai`).
  - Police : Bahnschrift étroite (fournie avec Windows). Parchemin de la carte détouré.
  - Vitesse 1600×900 : départ 34 i/s, en marchant 35, rue 37, cabane 51.
  - `critique-visuelle` 5,5/10, puis trois corrections (pas renotées) : maison tournée (`MAISON_ROT` -4 au lieu de -25, le pignon se voit),
    aucun buisson au bout du chemin (le fleuve doit rester visible), piquets plus larges (0,19 m tous les 0,27 m). Départ 34,7 i/s, essais OK.
  - Restent : personnages raides à l'arrêt, visage de Huck, bretelles de Tom en Y (X sur l'image), ombres du chemin molles, herbe en touffes, fleuve mince.

- **Huck refait par Hyper3D** (22/12/2026, 1 génération payante, accord de l'auteur ; `docs/captures/huck-h3d-comparaison.png`) :
  `game/modeles/huck_h3d.glb` (24 000 triangles, `hauteur_ia` 1,16), branché dans `jeu.gd`. Même chaîne que Tom (jambes +6 cm, repères
  `game/modeles/ia/huck-hyper3d/reperes-long.json`, animations de Tom), avec deux scripts en plus :
  - `game/outils/blender/uv_tete.py` : zones « tête » et « chapeau » dans la texture ; elles gardent la cuisson (les aplats effacent yeux et ruban) ;
  - `game/outils/finir_texture_huck.py` : aplats sur les vêtements, teintes de la fiche, pupilles redessinées plus grandes, et **comblement des
    taches noires de cuisson** (chaque point presque noir prend la couleur voisine). À essayer sur les tabliers du boulanger et de l'épicier.
  - filet couleur peau entre rouge et ocre (défaut des aplats) transformé en trait d'encre ; yeux agrandis, bouche renforcée.
  `critique-visuelle` 7/10 avant ces dernières retouches (pas renoté). **Liseré de lumière** (`personnage.gdshader`, tous les personnages) : il éclaircit
  la couleur au lieu de la remplacer (il virait au gris sur chapeaux et cheveux).
  35 i/s au départ, essai de quête réussi. Ancien Huck : `modeles/huck_ia.glb` (non supprimé).
  Restent : pantalon un peu large, mains simples, petite tache claire au col.

- **Animations de Tom et Huck refaites, DA recalée sur l'image** (22/12/2026, l'auteur : « animations dégueulasses, la DA ne respecte pas l'image » ;
  `docs/captures/da-2212-comparaison.png`, `animations-2212.png`) :
  - `game/outils/blender/animer_enfant.py` : toutes leurs animations sont CALCULÉES (plus de captures Mixamo d'adultes) : attendre, marcher, courir, parler,
    sauter, atterrir, peindre, tirer, pêcher. Poses en angles simples, jambes en cinématique inverse, bassin réglé pour que la jambe d'appui soit tendue.
    Squelette : `rig_auto.py ... --naturel` (colonne droite, bras le long du corps) → `game/modeles/ia/<nom>-hyper3d/<nom>-naturel.blend`.
    Commande : `blender -b --factory-startup -P game/outils/blender/animer_enfant.py -- <nom>-naturel.blend game/modeles/<nom>_h3d.glb tom|huck --texture=<nom>_couleur_final.png` puis `--import`.
    Le script affiche les vitesses naturelles (1,149 et 2,807 m du modèle/s), recopiées dans `tom.gd` et `pnj.gd` (clé de tenue `enfant`). Marche 2,0 m/s, course 4,8.
  - Pièges : l'ancienne colonne zigzaguait de 44° et les bras étaient repliés à l'angle d'un autre squelette ; 2 % de bassin trop bas = genou plié de 20° ;
    ne JAMAIS juger une animation sur une image fixe : `--essai=film --fixed-fps 30` (planche) et `--essai=pieds --fixed-fps 60` (glissement, 7 % mesurés).
  - Caméra relevée (tangage -0,115, visée 1,6 m, distance 3,6 m) : l'horizon passe AU-DESSUS des têtes, comme sur l'image ; c'était l'écart le plus visible.
  - Couleurs mesurées sur l'image : troncs, verts, vitres, ombre du chemin plus sombres ; saturation 1,08 retirée ; ciel éclairci, nuages plus petits (60° au lieu de 90°).
    Sous-bois serré à droite, `_ombre_au_dessus_du_chemin()` (branches invisibles qui ombrent le bord droit), ombres en petites feuilles.
    Chemin élargi (3,9 m, centre x = 14,8), bateau plus loin (z rive - 74).
  - **Piège de vitesse** : `stencil_mode` dans `feuillage.gdshader` faisait passer l'image de 29 à 62 ms (plus de pré-passe de profondeur). Ne pas en remettre, même sur l'herbe.
  - Vitesse 1600×900 : départ 31,8 i/s (peu de marge), en marchant 32, rue 38, bois 45. Essais quête, sauver, relire réussis.
  - `critique-visuelle` 6/10, puis corrections (pas renotées) : véranda allongée, murs plus beiges, bateau à coque sombre et cheminées courtes, eau plus claire,
    buissons séparés. Restent : personnages au garde-à-vous au départ, brins d'herbe en « tapis », ombres des personnages noyées dans celles des arbres,
    ouverture dans la palissade, bretelles de Tom en Y.

- **Décor, second passage** (22/12/2026, `docs/captures/decor-2212-v2-comparaison.png` : image / jeu) :
  - Sol du chemin : bord fondu herbe/terre par taches et crevasses dessinées dans `decor.gdshader` (plus de baguettes). Herbe en bouquets, brins fins en éventail.
  - Entrée du jardin ouverte entre deux gros poteaux (`Z_OUVERTURE_FOND`, `Z_OUVERTURE_PRES`), palissade proche plus haute (1,35 m), potager allégé.
  - Ombres : les deux gros arbres du premier plan n'en projettent plus (`ARBRES_SANS_OMBRE`), sinon celles de Tom, Huck et du chien disparaissaient ;
    le bord droit est ombré par `_ombre_au_dessus_du_chemin()`. Piège : `cast_shadow` posé avant `Fusion.fusionner` est perdu (le régler dans `_sans_ombre_projetee`).
  - Tom : bretelles en X (`game/outils/bretelles_tom.py` → `tom_couleur_x.png`, à passer à `animer_enfant.py --texture=`). Pose de repos moins raide. À l'arrêt, le chien regarde la caméra.
  - Trait d'encre d'écran en `blend_mul` : il assombrit la couleur de l'objet au lieu de poser du brun.
  - **Vitesse : 31 → 37 i/s au départ** : plus de pochoir du tout sur l'herbe (4 ms), bruit lu dans `textures/bruit.png` (global `bruit_image`) au lieu d'être calculé (1 à 2 ms).
  - `critique-visuelle` 6,5/10 avant les dernières corrections (pas renotées). Restent : fleuve un peu mince, visage de Huck peu expressif, ombre de droite encore trouée, éclairage plat du pignon.

- **Habitants animés** (22/12/2026, `docs/captures/habitants-animes-2212.png`) :
  - Sept adultes (Pat, John, boulanger, épicier, Polly, voisin, promeneuse) : animations CALCULÉES (attendre 12 s, marcher, parler), plus aucune capture Mixamo.
    `rig_auto.py -- tom-squelette.fbx <nom>.fbx <nom>-reperes.json <nom>-naturel.blend --naturel` (dossier `game/modeles/ia/mixamo/`), puis
    `animer_enfant.py -- <nom>-naturel.blend game/modeles/<nom>_ia.glb <nom> --texture=<nom>_couleur[_aplats].png`, puis `--import`.
    `animer_enfant.py` exécute alors `animer_adulte.py` : un profil par personnage (`PROFILS` : cadence, pas, dos, mains sur les hanches ou le ventre, ourlet du tablier ou de la jupe).
    La vitesse affichée à la fin se recopie dans la clé `marche` de la tenue (`habitants_rue.gd`, `jeu.gd`). `sans_parler` ne sert plus à personne.
  - Pièges : l'IA avait SOUDÉ les mains aux tabliers. La main se reconnaît par le maillage ET la couleur de peau ; les faces main-tissu sont coupées,
    puis chaque trou est rebouché de son côté (un bouchon commun ou des copies de faces font des lambeaux). Taches noires de cuisson repeintes (`noir`), paumes aussi.
    Tablier et jupe suivent la cuisse la plus proche (fondu au milieu), jamais le mollet.
  - Collins, Muff, Joe, Ben, Amy (sans squelette) : `ModelePersonnage.animer_habitant()`, clé de tenue `allure` (fier, ivre, boude, timide, vif) ; gestes en dialogue.
    Les enfants du chemin (un seul bloc) se dandinent et sautillent.
  - Essai : `--essai=habitants --moitie=1|2 --fixed-fps 30 [--photos=dossier]` ; pied au sol mesuré à 0,04-0,07 m/s pour ~1 m/s de marche.
  - Restent : Collins, Muff, Joe, Ben et Amy gardent des corps simples (coudes et genoux seulement) ; pas de mouvement des lèvres ; John garde une tache noire sur le côté, vue de profil.
    Vitesse à remesurer : 19,5 i/s au départ et 22 dans la rue, mais Wallpaper Engine prenait 69 % de la carte graphique
    (modèles pas plus lourds qu'avant : même nombre de triangles et d'appels de dessin).

- **Maison de Polly modelée dans Blender, bateau et potager refaits** (22/12/2026, `docs/captures/maison-bateau-2212-comparaison.png` : image / avant / après) :
  - `devanture.py -- game/modeles/rue maison_polly` → `game/modeles/rue/maison_polly.glb` : pignon asymétrique (faîte décalé, toit cassé côté jardin), planches et
    bardeaux un par un, véranda sur toute la façade, fenêtre / porte / fenêtre, tonneau. Dimensions lues dans `cour_polly.gd` (`MAISON_*`, `VERANDA_*`), qui garde les collisions.
    Couleurs : `_palette_polly()` (chaque matériau a sa `teinte_ombre` : celle du shader est lavande et rendait socle et vitres violets). Repli : `_maison_polly_boites()`.
    Le trait des planches (`pas_motif` 0,25) doit rester égal au pas de `clins()`. Pas de trait d'encre sur les pièces fines (`fin`, `barreau`, `volet_fin`).
  - Potager : planche à tuteurs devant le pignon (`_potager_du_pignon`), rangs bas devant la véranda, pelouse derrière la palissade.
  - Bateau (`bateau_vapeur.gd`) : tourné de 180° (il va vers la gauche, fumée à droite), une grosse cheminée, tambour en demi-cercle, mâts. Horizon ouvert derrière lui.
  - Caméra : tangage -0,08 (horizon juste au-dessus du chapeau). Palissade proche arrêtée à z = 0,6, gros poteau au milieu. Reflets du fleuve serrés en nappe.
  - Tante Polly décalée : elle bouchait les marches de la véranda. Nouvel essai `--essai=maison` (monter, longer, redescendre).
  - 37,4 i/s au départ (37,6 avant). Essais maison, quete, sauver, relire réussis.
  - `critique-visuelle` : 6,5/10 deux fois (maison 8, bateau 7,5, horizon 7, palissade 6, potager 5, fleuve 5), puis voisin et buisson sortis de l'allée, langue de terre
    d'en face reculée (z = -148, le bateau la traversait) ; pas renoté. Restent : fleuve trop mince (avancer `Z_RIVE`), plantes basses au bout du chemin, porte peu visible, potager
    pas assez touffu, collines d'en face trop lisses, personnages debout au départ.

- **Fleuve élargi : l'anse au bout du chemin** (22/12/2026, `docs/captures/fleuve-2212-comparaison.png` : image / avant / après) :
  - Vu du départ, la bande d'eau passe d'environ 34 à 60 px de haut (62 sur l'image). Avancer `Z_RIVE` aurait noyé cabane, entrepôt et jardin : seule une anse de 14,5 m
    (x de 12,7 à 29) avance vers nous. `CourPolly.rive(x)` donne le bord de l'eau ; **la même formule est recopiée dans `eau.gdshader`** (`ANSE`). Mur invisible, sable, pêche, sons et carte la suivent.
  - Sentier de Huck : départ déplacé à z = -7,3. Plantes basses retirées au bout du chemin (`_au_sec()`), chemins de terre à bords irréguliers (`Relief.route`).
  - Piège : dans un groupe fusionné, un maillage `SurfaceTool` sans `index()` DISPARAÎT s'il partage son matériau avec un plan ou une boîte de Godot.
  - `--essai=rive` (nouveau), quete, maison, sauver, relire réussis. Ces essais marchent aussi avec `--headless` : sans fenêtre, sans gêner l'auteur s'il joue.
  - Vitesse au départ : 37 à 39 i/s (inchangée). Toujours regarder les programmes ouverts avant de croire une mesure. Pas de nouvelle critique.

- **Personnages secondaires du chemin refaits d'après l'image** (23/12/2026, `docs/captures/personnages-2312-comparaison.png` : image / avant / après), sans génération payante :
  - Fillette au bonnet, grande soeur, les deux petits : fiches `fillette`, `grande_soeur`, `petit`, `petite` de `habitants.py` → `game/modeles/habitants/`. Nouvelles clés :
    `leger` (moins de faces), `epaules`, `jupe` (bas, rayon), `ourlet`, `taille`, `tablier_robe` (coque qui suit la jupe), `bas_couleur`, manches `ballon`, coiffures `frange` / `lisse`,
    chapeaux `bonnet` / `capeline`, humeur `gai`. Les deux filles sont rapprochées (même taille à l'écran que sur l'image).
    Amy n'a pas été réexportée : son bras nu serait un peu différent (coupé au coude) si on la refait.
  - Voisin et promeneuse (aussi passant et dame de la rue) : `rhabiller.py -- voisin|promeneuse` recolore la texture selon la couleur ET la position 3D (barbe et sangle effacées,
    chemise bleu-gris, jupe brun-mauve), rogne le chapeau du voisin, pose celui de la promeneuse. Puis `animer_enfant.py` sur `<nom>-image.blend` avec l'ANCIENNE texture
    (les paumes y sont reconnues à leur clarté), puis `game/outils/changer_texture_glb.py modele.glb <nom>_couleur_image.png`, puis `--import`.
    Bras resserrés : clé `ecart` de `PROFILS` (`animer_adulte.py`).
  - Essais : `--essai=habitants --chemin` (ceux du chemin) ou `--marcheurs` (seulement la marche). Pièges : `--fixed-fps 30` se met AVANT `--`, sinon il est ignoré et le pied semble patiner ;
    les poses des squelettes ne se mettent pas à jour en `--headless`. `--sans-manette` : ignore la manette (l'auteur joue peut-être à autre chose).
    Fenêtre de test hors écran et sans focus : `game/override.cfg` temporaire (`display/window/size/no_focus`, `initial_position`), à supprimer ensuite.
  - Vitesse au départ, 1600×900 : 37,3 i/s (37 à 39 avant ; +96 appels de dessin). Fleuve élargi compris. Essais quete, rive, maison, sauver, relire, habitants réussis.
  - `critique-visuelle` : 4 → 6,5/10 (voisin et promeneuse 7,5), puis retouches pas renotées (36,1 i/s) : bras le long de la robe (allure `calme`), yeux plus petits, petits en brun et
    gris-bleu côte à côte, voisin dégagé du poteau. Restent : jupe de la promeneuse trop longue (bottines cachées), contour d'encre des enfants trop fin, mains simples, cheveux de la grande soeur à relever.

- **Finitions des personnages du chemin** (23/12/2026, `docs/captures/personnages-2312-v2-comparaison.png` : image / avant / après) :
  - Contour : les personnages sculptés (`habitants.py`, couleurs sur les sommets) utilisent maintenant le « trait à l'écran » (`personnage_sommets()` dans `materiaux.gd`), comme les
    modèles IA ; l'ancien trait gonflé ne se voyait presque pas. Trait moins aminci au loin (minimum 0,68 au lieu de 0,45 dans `contour.gdshader`, puis plus fin de 14 à 21 m). Touche aussi la rue.
  - Mains à quatre doigts et pouce (`doigts()` dans `habitants.py`) : exportées pour les quatre enfants du chemin seulement ; Amy, Joe, Ben, Collins et Muff les auront à leur prochain export.
  - Grande soeur : coiffure `releve` (bandeaux, chignon bas, oreilles visibles). Fillette : manches `ballon`, bandeaux fins, bord du bonnet plus épais. Petits côte à côte (`largeur` 0,86).
    `PIEDS_FILLETTES` (`cour_polly.gd`) : pas d'herbe ni de fleur sous elles (une fleur traversait la robe) ; à changer si on les déplace dans `jeu.gd`.
  - Promeneuse : jupe remontée de 8,5 cm et élargie de profil (`rhabiller.py`), bottines visibles, pieds rapprochés (`serre`), tournée vers le voisin. Piège : reconnaître le tissu par sa COULEUR
    (avis des sommets voisins), pas par la distance à la jambe, sinon des coins de jupe restent en bas.
  - Vitesse au départ, 1600×900 : 37 à 38 i/s. Essais habitants, quete, maison, rive, sauver, relire réussis.
  - `critique-visuelle` : 7/10 (5,5 avant), puis jupe, bonnet, manches et petits corrigés (pas renoté). Restent : bouches un peu de travers en gros plan, robes peu plissées,
    voisin visible jusqu'aux jambes (derrière la palissade sur l'image), étiquette « Parler » de Huck posée sur lui.

- **Passe « jeu » : outils en main, pêche, scène de Ben** (23/12/2026, `docs/captures/jeu-2312-palissade-peche.png`) :
  - `outils_main.gd` (`OutilsMain`) : pinceau, lance-pierre et canne visibles dans la main de Tom. `peche.gd` (`Peche`) : lancer, attendre, ferrer (E), 5 poissons + une botte, records.
    `quete_palissade.gd` (`QuetePalissade`) : au 3e morceau peint, Ben arrive ; réponses à choix (`_demander()` dans `jeu.gd`) ; il paie en trésors et peint ; fin chez Polly.
    Prises et trésors : page « Carnet de Tom » du menu de pause, et sauvegarde (`VERSION` inchangée, les anciennes parties se chargent).
  - La peinture descend sur le piquet (`peinture_fraiche.gdshader`, calque `material_overlay`). `Pnj.aller_a()` : envoyer un PNJ quelque part. Allure `peintre`.
  - Dialogues : la caméra vise entre les deux et tourne sur le côté si l'un cache l'autre (`interlocuteur`, `camera_joueur.gd`) ; carte et outils cachés ; le PNJ s'ouvre vers la caméra.
  - Pièges : garder l'ordre de `_hud.quetes` ([0] Huck, [1] clôture) ; Huck collé à Tom prenait la touche E à la place de la clôture (`_placer_huck()`) ; si Tom ou Ben change de pose,
    `--essai=outils` affiche la distance entre les poils du pinceau et le bois.
  - Nouveaux essais : `--essai=palissade|peche|outils`. Tous réussis, 38 i/s au départ et devant la clôture (1600×900).
  - `critique-visuelle` 6 puis 7/10, puis Huck et le chien reculés pendant les dialogues (pas renoté). Restent : tête de Ben (cheveux en calotte, peau pâle, sans ombre), pinceau un peu petit,
    Tom vu de dos face à Polly, étiquettes « Clic D » qui mordent sur les icônes, pointe de chemin triangulaire devant la véranda.

- **Ben refait par Hyper3D** (23/12/2026, 1 génération payante, accord de l'auteur ; `docs/captures/ben-h3d-comparaison.png` : fiche / avant / après) :
  `game/modeles/ben_h3d.glb` (26 000 triangles, 1,5 m dans le jeu), clés `ia`, `marche`, `course` dans `habitants_rue.gd`.
  - **La fiche était fausse** (casquette, manches courtes) : refaite dans Gemini d'après les photos de l'animé (tête nue, bretelles, chemise vert pâle, pantalon anthracite).
    Toujours comparer la fiche aux captures de `references/` AVANT une génération payante. Le téléchargement de Gemini ouvre une fenêtre « Enregistrer sous » : c'est l'auteur qui clique.
  - Chaîne dans `game/modeles/ia/ben-hyper3d/` : `normaliser_hyper3d.py` → `alleger_voxel.py ... 26000 0.0014` (voxel fin : sinon les mèches disparaissent) → `preparer_ia.py --serre` →
    `uv_zone_haute.py ben.fbx zones.json 0.83` → `finir_texture_ben.py` (chaque point rangé par matière, réutilisable) ; `rig_auto.py ... reperes.json ben-naturel.blend --naturel` →
    `animer_enfant.py ... ben` (petits pas, bras écartés par le ventre, il peint le bras levé) → `--import`.
  - Le pinceau suit la main de Ben avec `OutilsMain`, comme pour Tom ; il se tient à `Z_CLOTURE + 0.71`. Animation « peindre » jouée par `pnj.gd` quand `peint` est vrai.
  - Nouvel essai : `--essai=habitants --ben`. Essais palissade, outils, quete, sauver, relire, peche réussis. 36,5 i/s au départ, 41 dans la rue.
  - `critique-visuelle` 7,5/10, puis mèches, plis, front et bras corrigés (pas renoté). Restent : mèches encore courtes, contact du pinceau peu lisible de loin, chien et caisse devant Ben quand il peint.

- **Refonte du monde, étape 1 : la maison de Becky, lieu modèle** (23/12/2026, `docs/captures/monde-becky-2312.png`, `monde-rue-2312-avant-apres.png`) :
  - Décision de l'auteur : l'image de gameplay donne le style de TOUT le jeu ; on refait d'abord les lieux, les autres PNJ ensuite. Il aime Tom, Huck, Tante Polly et Marie (= la grande sœur du chemin, `grande_soeur.glb`, précisé le 24/12/2026) : ne pas y toucher.
    Plan, positions et ordre : `docs/09-plan-monde.md`. NotebookLM de l'auteur (épisodes de la série) : par Claude in Chrome, il ne connaît que les dialogues.
  - `quartier_thatcher.gd` (colline « thatcher » de `Relief`, chemin depuis la rue entre la grange et la maison jaune, jardin, portail) ;
    modèles `maison_thatcher` et `portail_thatcher` de `devanture.py` (`ouverture_arc()` = baie cintrée, `planches_vert()`).
  - **`abords.gd` (`Abords`)** : à réutiliser pour chaque lieu : prairie, herbe au pied, plate-bande, haie, clôtures, allée de briques, lisière de forêt.
    `Village.palette_maison(c, mur, toit, cadre)` : palette d'une maison modelée comme celle de Polly.
  - Rue, maisons voisines, école, église : ombres brun chaud (plus lavande), toits bruns ; lanternes au bord du trottoir, bords des chemins fondus dans l'herbe (`m.terre_ruban`, `bord_uv`, UV2), lisière au sud et à l'ouest.
  - Pièges : un chemin de deux points de large passe SOUS la bosse d'une colline (six points en travers) ; ses bords doivent être enfouis, sinon un trait d'encre traverse la pelouse.
  - Essais : `--essai=becky`, et `--essai=lieux [--lieu=debut] --photos=dossier` (12 points de vue et leur vitesse en un lancement ; le jeu met ~40 s à démarrer).
  - Vitesse 1600×900 : départ 37 (39 avant), Becky 31 à 40, rue 34 à 37. Huit essais réussis (becky, quete, maison, rive, palissade, peche, sauver, relire).
    Point le plus lent : le haut du chemin de Becky (31). Les habitants de la rue ne sont plus dessinés au-delà de 60 m, les herbes des prairies au-delà de 45 m.
  - `critique-visuelle` : style 6,5 puis 6,5, forme 7 puis 7,5 ; ensuite clôture prolongée, briques plus petites, toit et tour rehaussés (pas renoté).
    Encore violets : entrepôt et blocs du quai, caisses du trottoir, clôture et stèles du cimetière. Ciel : gros nuage symétrique au bout de la rue (image en miroir).
    (Pelouses et violet : corrigés à l'étape 2.) Reste : fleuve invisible au bout du chemin de Becky (la maison jaune le bouche).

- **Refonte du monde, étape 2 : tous les lieux** (23/12/2026, l'auteur a validé le style de la maison de Becky ; `docs/captures/monde-lieux-2312-avant-apres.png`, `-nouveaux.png`) :
  - `devanture.py` : `corps()` (maison à deux pans : ouvertures décrites par des listes), `veranda()`, `cheminee()`, `marches()`, `sous()` (repère dans un repère) ; nouveaux modèles
    `ecole`, `eglise`, `banque`, `docteur`, `maison_village`, `maison_etage`, `cabane_huck`, `entrepot`, `manoir_douglas`, `grille_douglas`.
  - Nouveaux fichiers : `quartier_maisons.gd` (une ligne de `Village.LIEUX` avec la clé `modele` = une maison avec clôture, fleurs, arbre), `quartier_douglas.gd`. École, église, bois, cabane, quai, île refaits dans les leurs.
  - `decor.gdshader` : `pelouse` (herbe peinte, même fonction sur les bords des chemins), ornières, `motif = 4` (briques) ; `teinte_ombre` par défaut n'est plus lavande.
    `ciel.gdshader` : l'image se répète 7 fois à l'endroit avec des raccords fondus (en miroir, les nuages étaient symétriques).
  - **Vitesse** : `_separer_traits()` (`cour_polly.gd`) met le trait d'encre gonflé des lieux éloignés dans un objet à part, coupé au-delà de 32 m (+4 i/s chez Becky). Pièces fines cachées après 50 m
    (méta `piece_fine`), prairies après 38 m. `--sans-contour` mesure ce trait. 1600×900 : 31 à 55, départ 38.
    Point le plus lourd : la rue vue vers l'EST (`est-rue`), 29,8 à 30,4 avec Wallpaper Engine allumé : aucune marge, mesurer là avant d'ajouter quoi que ce soit au village.
    Habitants : sans ombre ni contour au-delà de 16 m (`_alleger_habitants`, `jeu.gd`), pas dessinés après 50 m ; ombres du soleil sur 32 m ; `mesh_lod_threshold` 3 ; matériaux `sans_ombre`. L'occlusion (OccluderInstance3D) n'apportait rien.
  - Portes : `Abords.perron()` (palier + pente) remplace les blocs pleins qui arrêtaient Tom à 2-5 m. La rue peinte (`_bords_de_rue`) doit rester plus large que le plan de terre de `_sol()`, sinon triangles.
  - Pièges : une erreur de type dans un `quartier_*.gd` arrête aussi tout ce qui suit dans `Village.construire` ; `_cartes` avec une liste vide affiche des erreurs ; ruban de `Relief.route` : bandes de bord de 20 cm (`_travers`).
  - Essais : `--essai=village` (Tom marche jusqu'à six portes et doit les toucher, en haut des marches), `--essai=lieux` a 20 points de vue, plus 5 vers l'est (`bash travail/lieux.sh est`). `--essai=habitants` ne se juge PAS en `--headless`. Tous réussis.
  - `critique-visuelle` 6,5/10, puis 7/10 après corrections (cabane 7/7,5, école 7,5/7,5, quai 7/6), puis triangles de la rue corrigés (pas renoté).
    À reprendre d'abord : quai (haut mur de pierres en pente), écorce et racines des troncs proches, touffes d'herbe, taches d'ombre rondes sur les toits, raccord du ciel visible dans la rue.
    Restent : grille du manoir sans volutes, caverne de l'île trop carrée, touffes d'herbe toutes pareilles, vitres toutes du même bleu, intérieurs, accès à l'île, pont de l'école, grande place, grotte, maison hantée. Ensuite : les autres PNJ.

- **Finitions des décors** (24/12/2026, `docs/captures/decors-finis-2412-avant-apres.jpg`, `-quai.jpg`) :
  - `game/outils/dessiner_matieres.py` (numpy + Pillow, noms `pierres ecorce feuillage ciel`) dessine `textures/{pierres,ecorce,feuillage}.png` et `ciel_boucle.jpg`
    (ciel qui boucle : dégradé du panorama + nuages peints ENTIERS découpés et reposés, dont une copie à l'envers ; dessiner ou fondre un bord de nuage laissait des fantômes). `decor.gdshader` : image `matiere`, `motif` 3 écorce, 5 pierres (mouillées et écume au ras de l'eau), 6 coeur des feuillages.
  - Quai (`quartier_fleuve.gd`) : terre-plein à 1,7 m, talus de pierres dans l'eau, pavage, passerelle qui descend au ponton (0,42 m), balles, caisses, tonneaux.
    `hauteur_quai()` est lue par `Relief.hauteur()`. Murs invisibles « MursDuQuai » sur la couche 8 (masque de Tom, de Huck et du chien : 1 | 8), pour que cailloux et ligne de pêche passent.
  - Racines : `racines()` dans `arbre.py`, tirage au hasard à part (branches et feuillages inchangés). Ombres des feuillages en grappes de feuilles (`_grappe_ombre`), plus en boules.
  - Herbe : chaque touffe a son allure (`feuillage.gdshader`), peu de grands massifs et beaucoup de petites touffes (`Abords.prairie`). Une carte collée à la caméra rétrécit au lieu d'être tramée.
  - Piège : une pente faite avec une boîte tournée peut monter à l'envers sans que la photo le montre (Tom restait bloqué au pied de la passerelle) : toujours un essai qui marche dans les DEUX sens.
  - Tache claire au pied des gros troncs : l'évasement prenait le soleil en dégradé ; dans `motif` 3 la limite soleil / ombre suit maintenant les plaques d'écorce (`face_ombre`).
  - Nouveaux essais `--essai=quai` et `quai_amis` (Huck et le chien suivent). Tous réussis (quai, quai_amis, quete, peche, rive, village, becky, maison, palissade, outils, sauver, relire, habitants).
  - Vitesse 1600×900 : départ 35 à 39, bois 36 à 39, quai 48 à 54, ponton 33 à 35. Rue vers l'est : inchangée au bruit près, 29 à 32, AUCUNE marge au-dessus de 30.
    Des creux à 20-22 apparaissent sur une mesure isolée (fond d'écran animé) et disparaissent en remesurant : en faire trois.
  - `critique-visuelle` 6,5 puis 7/10 (toutes les vues en progrès), puis ciel, bout du ponton, pied des troncs et boules des buissons corrigés (pas renoté).
    Restent : talus encore trop raide vu du ponton (30° dans la série), pavage façon carrelage, tablier du ponton caché depuis la terre, balles toutes pareilles, coeurs lisses des arbres vus de près,
    pelouse du quai un peu vide, lierre sur les troncs, grille du manoir sans volutes.

- **Becky Thatcher par Hyper3D** (25/12/2026, 1 génération payante, accord de l'auteur ; `docs/captures/becky-2512.jpg`) :
  `game/modeles/becky_h3d.glb` (28 000 triangles, 1,6 m). Elle se promène dans le jardin de la maison Thatcher (`habitants_rue.gd`) ; pas dans la rue, qui n'a aucune marge de vitesse.
  - Fiche Gemini comparée à l'animé AVANT la génération, puis validée par l'auteur. Tout est dans `game/modeles/ia/becky-hyper3d/`.
    Chaîne : `normaliser_hyper3d.py` → `alleger_voxel.py` (28000, 0.0014) → `preparer_ia.py --serre` → `uv_zones_becky.py` → `finir_texture_becky.py` → `rig_auto.py --naturel` →
    `animer_enfant.py -- becky-naturel.blend game/modeles/becky_h3d.glb becky --texture=becky_couleur_final.png` → `--import`.
  - **Visage dessiné puis projeté** (`dessiner_visage()` dans `finir_texture_becky.py`) : la texture du visage est éclatée en îlots, la retoucher sur place montre des coutures.
    On dessine le visage de face (1000 px = 22 cm) et on le projette sur les triangles tournés vers l'avant. À réutiliser pour les prochains personnages ;
    il faut d'abord `visage-reference.png` : `blender -b -P game/outils/blender/vue_tete.py -- becky-norm.glb <prefixe>` (il écrit `<prefixe>visage.png`), 3e argument de `finir_texture_becky.py`.
  - `animer_adulte.py` : profil `becky`, mains `tablier`, nouvelle clé `raideur` (part de la cuisse dans la jupe). Pan gauche du tablier, oublié par l'IA, peint dans la texture (la fiche se contredit entre profil et dos : on a gardé le dos, deux pans égaux).
  - Essais : `--essai=becky` (elle se promène, Tom lui parle), `--essai=habitants --becky`. `sauver` et `relire` ont besoin de `--partie=essai`.
  - Vitesse 1600×900 : départ 38, chez Becky 36 à 41, rue vers l'est 31,6. `critique-visuelle` 7,5/10 deux fois, puis coutures, bleu et mains corrigés (pas renoté).
    Restent : ombre qui coupe le visage de profil (réglage commun à tous les personnages), bouche immobile quand elle parle, jupe peu plissée, contour d'encre irrégulier de loin.

- **Amy Lawrence par Hyper3D** (25/12/2026, 1 génération payante, accord de l'auteur ; `docs/captures/amy-2512.jpg` : fiche / avant / après) :
  `game/modeles/amy_h3d.glb` (26 000 triangles, 1,58 m), devant la boulangerie (`habitants_rue.gd`) ; repli : `habitants/amy.glb`.
  - L'animé n'a qu'un portrait d'elle (`references/personnages/amy-lawrence/`) : tout ce qui est sous la poitrine (longue jupe rousse, bas blancs, souliers lacés) est inventé.
  - **Avant de payer, écarter les bras de la jupe sur les vues face et dos** (rotation de 10°, script de travail `travail/amy/bras.py`) : aucune main soudée, rien à découper. À refaire pour chaque robe.
  - Chaîne de Becky dans `game/modeles/ia/amy-hyper3d/`, avec `uv_zones_amy.py` et `finir_texture_amy.py` (3 arguments : cuite, zones, sortie). Nouveau dans ce dernier :
    `points()` peint d'après la position 3D (plis de jupe en pointe et fronces à bord net, reflets des cheveux) ; bords de la tête lissés par l'avis des points voisins.
    Profil `amy` et mains `jointes` dans `animer_adulte.py`.
  - Essais : `--essai=amy` (Tom s'approche et lui parle), `--essai=habitants --amy`. Réussis, avec becky, quete, village, sauver, relire, peche, outils, palissade, maison, quai, rive.
  - Vitesse 1600×900, nouvelle / ancienne Amy en alternant (fond d'écran animé allumé) : de près (`--lieu=rue-nord`) 40,5 / 40,3 puis 39,5 / 42,7 ; rue vers l'est 32,4 / 31,9 puis 29,4 / 29,7.
    Pas d'écart net dû à Amy, mais **la rue vers l'est passe souvent sous 30** (25,8 à 32,4 sur dix mesures, avec l'une comme avec l'autre) : à alléger avant d'ajouter des habitants.
  - `critique-visuelle` 7,5/10 deux fois, puis plis moins nombreux, noeud plus vert, taches de rousseur et cou corrigés (pas renoté). Restent, propres à Amy : ourlet trop droit, mains jointes
    peu séparées, poignet cassé quand elle parle. Communs à tous : ombre dure sur le visage de profil, blancs lilas à l'ombre, contour irrégulier, bouche immobile.

- **Joe Harper par Hyper3D** (25/12/2026, 1 génération payante, accord de l'auteur ; `docs/captures/joe-2512.jpg` : fiche / avant / après) :
  `game/modeles/joe_h3d.glb` (26 000 triangles, 1,68 m), devant la boucherie (`habitants_rue.gd`) ; repli : `habitants/joe.glb`. Fiche refaite dans Gemini d'après l'animé (celle de décembre était trop trapue).
  - Chaîne (dossier `game/modeles/ia/joe-hyper3d/`) : `normaliser_hyper3d.py` → `alleger_voxel.py` (26000, 0.0014) → `preparer_ia.py --serre` → **`reparer_uv.py`** → **`uv_positions.py`** →
    `finir_texture_joe.py` (cuite, positions.npz, sortie) → `rig_auto.py --naturel` → `animer_enfant.py -- joe-naturel.blend game/modeles/joe_h3d.glb joe --texture=joe_couleur_final.png` (animations de Tom) → `--import`.
  - **Taches noires : une cause trouvée.** Des triangles de texture se recouvrent (161 sur 26 000 chez Joe) ; `reparer_uv.py` leur donne une place libre. À essayer sur les tabliers du boulanger et de l'épicier.
  - `carte_positions.py` : position 3D de chaque point de la texture, donc on peint par endroit (`X, Y, H`). `finir_texture_joe.py` est le modèle à copier pour un personnage suivant.
  - `aisselle_douce()` dans `animer_enfant.py` (Joe seulement) : poids fondus entre manche et gilet soudés. Couper net faisait des dents.
  - Essais : `--essai=joe`, `--essai=habitants --joe`. Réussis, avec amy, becky, village, quete, sauver, relire, palissade, outils, peche, maison, quai, rive.
  - Vitesse 1600×900, nouveau / ancien Joe en alternant : rue vers l'est 30,4 / 31,0 puis 30,9 / 30,5 ; devant la boucherie (`rue-nord`) 41,5 contre 40,0 et 41,1. Pas d'écart, mais la rue vers l'est n'a toujours aucune marge.
  - `critique-visuelle` 7,5/10, puis sourcils et bouche moins furieux, boucles, taches de rousseur et aisselles corrigés (pas renoté). Restent : oreilles grandes, mâchoire moins carrée que dans l'animé,
    main molle quand il parle. Communs à tous : blancs lilas à l'ombre, contour irrégulier de loin, bouche immobile.

- **Tabliers du boulanger et de l'épicier nettoyés** (26/12/2026, gratuit ; `docs/captures/tabliers-2612.jpg` : avant / après, au repos puis en marche) :
  - Trois causes différentes : triangles de texture superposés ou jamais cuits (`reparer_uv.py`, puis `finir_texture_tablier.py`), deux VRAIS trous dans le tablier du boulanger (`boucher_trous.py` y coud
    une pièce), et déchirures au moment de séparer la main du tissu (`animer_adulte.py` : la numérotation des sommets change dès qu'on rebouche un trou, on passe maintenant par `pv`).
  - Chaîne, dans `game/modeles/ia/mixamo/` : `reparer_uv.py` → (`boucher_trous.py`, boulanger) → `uv_positions.py` → `finir_texture_tablier.py` → `rig_auto.py --naturel` → `animer_enfant.py ... --texture=<nom>_couleur_propre.png` → `--import`.
    Nouvelles clés de `PROFILS` : `pieces` (la pièce cousue suit le tissu voisin), `vert` (bouts de manche soudés au tablier vert).
  - Essai : `--essai=habitants --marchands`. Réussi, avec les 13 autres essais. Vitesse 1600×900 : rue vers l'est 31,6, `rue-nord` 42,4 (une mesure, inchangé au bruit près).
  - `critique-visuelle` 4 → 7,5/10. Restent : petite marque en forme de couture à la hanche gauche de l'épicier, tache vert foncé sous sa main droite, tirets sous le noeud du boulanger, virgule grise sur sa poitrine, blanc lilas à l'ombre (commun à tous).
    John Rogers a encore des taches noires sur son tablier : même méthode à lui appliquer.

- **Version 0.2.0 publiée** (27/12/2026, demande de l'auteur) : `refonte-audit` fusionnée dans `main`, zips Windows et Linux sur la page Releases.
  - Pour la suivante : monter `file_version` / `product_version` dans `export_presets.cfg`, lancer `game/outils/exporter.ps1`, décompresser le zip dans un dossier vide et lancer l'exe
    (`-- --capture=...`, puis avec `--rendering-method gl_compatibility`), puis `gh release create`. `--essai=` ne marche pas dans l'exe (`outils/` n'est pas exporté). Linux jamais testé.
  - Avant de publier : regarder chaque image nouvelle (`docs/bible-da/comparaison-temoin-v5.png` contenait une capture de l'animé). Restent sur le PC : skills Blender (pas de nous) et `.mcp.json`.

- **Refonte d'après des images Gemini faites par Claude, et chasse aux bugs** (27/12/2026, l'auteur : « la 0.2.0 est pleine de bugs, pas très jolie ; crée tes images de référence avec Gemini ») ;
  `docs/captures/lieux-2712-avant-cible-apres.jpg` (0.2.0 / cible / maintenant), `-nouveaux.jpg`. Rien de payant.
  - **Méthode ABANDONNÉE le 28/12/2026 (elle garde les erreurs du jeu ; partir de l'animé, voir en haut)** : capture du jeu (`--essai=lieux --lieu=x`) + `gameplay-imagine.jpg` envoyées à Gemini (« repeins l'image 2 dans le style de l'image 1, même caméra »)
    → `references/concept/lieux/{rue-enfilade,quai-ponton,cabane-huck,ecole,eglise}.jpg`. `gameplay-imagine.jpg` reste prioritaire.
  - **Deux robots** : `--essai=audit` (ce qui se voit contre ce qui arrête Tom) et `--essai=errance --graine=1..6` (Tom court au hasard depuis 38 endroits : chute, eau, sortie du monde, blocage). Les lancer après tout changement de décor.
  - **Piège trouvé** : Godot ignore SANS RIEN DIRE une forme de collision qui n'est pas l'enfant direct d'un corps : on traversait balles de coton, caisses, tonneaux. `_collision()` remonte maintenant jusqu'au corps.
    Bords du monde fermés par des murs sur la couche 8 (`BordDuMonde*`, `BoutsDePlage`).
  - **Résolution 3D automatique** (`_regler_echelle`, `jeu.gd`) : 1,0 → 0,7 sous 31,5 i/s, l'interface reste nette. Coupée par les options de test, sauf `--echelle-auto`.
    Rue vers l'est : 27 à 28 i/s en pleine résolution, 31 à 32 avec. Départ 37. Toujours aucune marge dans la rue.
  - `accessoires.py` → `game/modeles/accessoires/` (tonneaux, étals, charrette, lanternes, stèles, balançoire, bûches, clôture...), posés par `Village.accessoire()`. Étalages dans les vitrines, saloon à battants.
    `Materiaux.effacable()` : un poteau collé à la caméra s'efface. `Abords.rocher()`. `m.feuilles_soleil` et `m.tronc_soleil` : bois, église, école (la cour de Polly garde ses couleurs mesurées).
  - Quai : marches, ponton usé, roseaux, reflets sombres près de la rive. Cabane : bardeaux, linge, corde, fougères. École : cloche, clôture, balançoire. Église : clocher ouvert, stèles moussues ; un arbre était au milieu de son chemin.
  - **Herbe en relief** (`herbe_peinte`, `decor.gdshader`, hors de la cour de Polly : `ailleurs`) et `m.coeur_soleil` (coeurs de feuillage plus clairs et plus petits) : le plus gros gain visuel de la passe, presque gratuit.
    **Piège** : une couleur écrite en dur dans un shader (`vec3(0.3)`) est en LINÉAIRE et s'affiche bien plus claire ; l'eau sombre sortait laiteuse. Seuls les uniformes `source_color` sont convertis.
  - `critique-visuelle` : rue 6,5 ; quai 6 puis 6,5 ; cabane 7,5 puis 6,5 ; école 7,5 deux fois ; église 6,5 deux fois ; puis fougères, rochers, bout du ponton ouvert, murs crème, vitres grises corrigés (pas renoté).
    Restent : plage et chemin à droite du quai, reflets dans l'eau, troncs trop unis à la cabane, collines nues de l'autre rive, cimetière caché vu du bas du chemin, socle de l'école caché par la pente, cheval pour la charrette.

- **L'auditeur, et la maison de Becky refaite d'après l'animé** (28/12/2026 ; commité le 29/12, pas publié) ; `docs/captures/becky-anime-2812.jpg` (avant / après) :
  - Premier passage de `auditeur-anime` sur tout le jeu : école 7, manoir 6, église 6, rue 5, quai 5, cabane 5, maisons 4, nature 4, île 4, Becky 3,5. Registre `docs/10-audit-anime.md`, rapports avec mesures `docs/audits/`.
    Son avis : les bâtiments se reconnaissent, pas l'endroit (trop de vert, de fleurs et de rangement ; ni grands vides, ni terre battue, ni foule).
  - Images de l'animé cherchées sur internet : planches d'épisodes dans `references/episodes/planches/` (sources dans `references/SOURCES.md`, jamais publiées). Les titres des planches ep10 et ep13 sont intervertis à la source.
  - **La maison ocre était très probablement celle d'une voisine** : `maison_becky()` (`devanture.py`) → `maison_becky.glb`, bleu-vert, étage en débord sur une baie, porche et galerie à arches. `quartier_thatcher.gd` refait
    (jardin vidé, allée en biais, haie). L'ancienne `maison_thatcher.glb` n'est plus posée : à confirmer avec l'auteur (voisine ou suppression). Note 3,5 → 7,5 → 8 ; dernières retouches pas renotées.
  - Couleurs de l'animé partout : toits brun-violet sombre (rue, maisons, église, école), école ocre-olive, plus de mousse pendante. `Abords.haie()` est taillée au carré (`m.haie_dessus`). `usure` à 0 supprime le damier des planches.
  - Avant l'audit, le même jour : Becky, manoir, maisons, île et quai avaient été repris d'après des images Gemini ; c'est cette méthode que l'auteur a refusée.
  - Essais : `--essai=becky` monte sous le porche, longe la galerie et regarde Becky faire un aller-retour. Tous réussis (16 essais et 6 graines d'errance, habitants avec fenêtre).
  - Vitesse 1600×900, pleine résolution : départ 36, Becky 32 à 39, manoir 37, rue 30 à 34 ; sous 30 : rue vers l'est 26 (31 avec la résolution automatique, celle du jeu normal), croisement est 29. AUCUNE marge dans la rue.
  - À faire, dans l'ordre conseillé : port (entrepôts rouges, vapeur à quai, foule) ; place du puits (alléger la rue AVANT) ; cimetière agrandi ; pont couvert ; île ; jardin et grille du manoir ; maison en L et cours de terre ;
    grand pré et colline fleurie. Chez Becky : son chien Caesar et la servante (nouveaux personnages, accord de l'auteur).

- **Cabane de Huck refaite d'après l'animé, avec un intérieur** (28/12/2026, commité le 29/12, pas publié ; `docs/captures/cabane-huck-2812.jpg`, rapport `docs/audits/2026-12-28-cabane-apres.md`) :
  - Dans la fourche, à 4,3 m : `BRANCHES_CABANE`, `PLATE_FORME`, `PIECE`, `OUVERTURE` dans `quartier_bois.gd` sont la SEULE source des mesures, lue aussi par `arbre_huck.py` (→ `arbres/arbre_huck.glb`)
    et `devanture.py` (`cabane()`, un fichier par mur : `cabane_huck_{base,o,n,e,s,toit}`). `rue/cabane_huck.glb` ne sert plus. Place : `ARBRE_CABANE` (85, -18), à recopier dans `Village.LIEUX`.
  - `scripts/cabane_huck.gd` : E pour grimper et descendre (trajet guidé, `en_trajet`), Huck suit puis s'assied contre le tronc, le chien attend en bas, les murs entre la caméra et Tom s'effacent,
    `limite` et `cap_voulu` de la caméra. La quête se termine quand Tom et Huck sont en haut. Animations `grimper` (Tom, Huck) et `assis` (Huck) dans `animer_enfant.py`.
  - Cachée : jeunes arbres, `_noisetier()` (feuillu depuis le sol), écorce gris-violet `m.tronc_bois`. Une seule lisière à l'est (celle du village et celle du bois se doublaient).
  - Pièges : un essai qui marche tout droit se bloque dans un tonneau selon la vitesse de la machine (`_aller` dit maintenant contre quoi Tom bute) ; mesurer `becky-portail` comme témoin avant d'accuser une baisse de vitesse.
  - Essais `--essai=cabane`, et `sauver_cabane` puis `relire_cabane` avec `--partie=essaicab` (vraie sauvegarde faite dans la pièce). 16 essais, habitants du chemin et 6 graines d'errance réussis. Vitesse 1600×900 (ordinateur 8 % plus lent que le matin, mesuré sur le témoin) : bois 30 à 31, clairière 31, sentier 31,
    ponton 28 à 30 (30,5 le matin). Meilleure série : départ 38,7, bois 35,3, clairière 35,1, ponton 32,6. Manoir vers le bois (`est-manoir`) : 28. AUCUNE marge.
  - Auditeur 5 → 6,5 → 7,5, dernières retouches pas renotées. Restent : clairière trop rase, troncs couchés et foyer trop simples, ciel ouvert à gauche.

- **Les 49 épisodes indexés** (28/12/2026, rien de changé dans le jeu, commité le 29/12, pas publié) : `docs/11-index-episodes.md` (lieu → épisode et temps).
  - Pièges de la clé : images **~30 % trop sombres** (formes oui, couleurs non : prendre les images carrées `references/episodes/epNN-*.jpg`) et **coupées en haut et en bas** (série en 4:3).
  - `planche_audit.py` prend aussi les nouvelles images en pleine qualité (`debarcadere`, `puits`, `cimetiere`, `pont-couvert`, `ile-jackson`, `cabane-de-huck`).
  - Écarts trouvés avec le jeu : tableau dans `docs/10-audit-anime.md`. Le plus gros : la cabane de Huck (murs évasés, toit en pyramide, bois jaune-ocre, grande clairière) et le port (entrepôts rouges, estacade).

- **Maison de Polly refaite d'après l'animé, avec intérieur, et rendu poussé au maximum** (29/12/2026, commité le jour même, pas publié ; auditeur : extérieur 8,5, intérieur 8, mur 8) :
  - L'ancienne exception (maison de l'image de gameplay) est LEVÉE : maison blanche à deux étages, volets brun-rouge, porche, escalier extérieur et balcon (`devanture.py`, `maison_polly()`), cour, grange rouge.
    La clôture à piquets est remplacée par le grand mur de planches de l'épisode 2 (2,4 m, caisse ; les 10 sections et la quête sont gardées).
  - Intérieur : `scripts/interieur_polly.gd` (lieu à part en x = 600), `shaders/interieur.gdshader`, meubles `outils/blender/meubles.py` → `modeles/interieur/`, portes et caméra `scripts/portes_polly.gd`
    (E aux trois portes ; Huck et le chien attendent dehors). Essais `--essai=interieur`, `sauver_interieur` / `relire_interieur`.
  - Rendu : MSAA 4x, image calculée 1,5 fois plus grande, ombres à 90 m, plus aucune coupure au loin, résolution automatique coupée. **Environ 7 i/s sur ce PC** (34 avec `-- --leger`, qui rend l'ancien rendu).
  - Restent : arbre et barrière de rondins face au mur, vide sombre dans deux vues intérieures, montants de porte chez Tom ; portes et caméra jamais essayées à la main.
  - **À faire, demandé par l'auteur le 29/12 (après avoir joué), à ne pas commencer sans qu'il le demande** :
    (1) réparer les bugs à l'intérieur de la maison (il ne les a pas encore décrits : les lui demander) ;
    (2) la **case de Jim** dans la cour de Polly, qui manque (`docs/11-index-episodes.md` : ép. 10 22:04, 23 02:03, 33 04:43, 05:06 dedans, 10:23, 34 02:10).

- **Case de Jim** (29/12/2026 ; `docs/captures/case-de-jim-2912.jpg`, rapport `docs/audits/2026-12-29-case-de-jim.md`) : `scripts/case_jim.gd` (décor, porte qui s'ouvre seule,
  intérieur dans le monde avec murs effacés, Huck et le chien attendent dehors), au bout sud de la grange. Le potager est réduit, la barrière entre jardin et remise retirée.
  Essai `--essai=case_jim` (fichier à part `outils/essai_case_jim.gd`). Auditeur 6 puis 7,5, dernières retouches pas renotées. Cela remplace le point (2) « à faire » ci-dessus.
- **La carte reprise d'après l'animé** (29/12/2026, branche `claude/project-thread-mfb83g`) : les lieux peuvent être déplacés si l'animé les montre ailleurs
  (restent fixes : vue de départ, maison et cour de Polly). Port, place, église, cimetière, ruisseau et pont couvert, école, maisons, nature et île Jackson refaits ;
  l'île (z = -92) est accessible par le radeau au bout du ponton (`scripts/radeau.gd`, E ; `--essai=ile`). État, notes et restes : `docs/09-plan-monde.md`,
  `docs/10-audit-anime.md`. Références Gemini faites depuis l'animé seulement : `references/gemini-anime/` (jamais publiées).

- **Une carte où l'on ne s'ennuie pas** (29/12/2026, `scripts/aventures.gd`, demande de l'auteur) : trésor des pirates (Muff Potter, devinettes, E pour creuser),
  pirates de l'île (Joe Harper), course au pont (John Rogers), 12 trouvailles cachées ; suivi à l'écran et page « Aventures » du carnet ; clé `aventures` de la sauvegarde.
  Essai `--essai=aventures` (long : le lancer seul, plus de 170 s) ; il vérifie aussi que chaque trouvaille s'atteint à pied. Nature reprise : ferme (`ferme.glb`), grand pré
  ouvert, arbre seul, mare cachée, berges et piles du pont. Ne pas lancer deux errances de la même graine en même temps (elles écrivent le même journal).
  Restent (auditeur, nature 7 puis retouches pas renotées) : maisons trop près du ruisseau (l'animé n'y montre que le bois), route large près de la mare.

## PC Windows (depuis le 01/12/2026)
- Xeon E3-1245 v5, 8 Go, GPU intégré **Intel HD P530** (pas une vraie carte graphique).
- Godot 4.7.2 (winget) : `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe`
  (lancer depuis `game/` avec `--path .`). En compatibilité, Godot passe par ANGLE (Direct3D 11).
- **Blender 5.2.3 LTS (depuis le 15/12/2026)** : `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe` (la 4.5.5 reste installée mais on ne l'utilise plus ;
  `BLENDER_EXE` est réglé sur la 5.2 dans `.claude/settings.local.json`, que le pack de skills lit). Addon Blender MCP activé dans la 5.2
  (`%APPDATA%\Blender Foundation\Blender\5.2\scripts\addons\blender_mcp.py`). `devanture.py` vérifié en 5.2 ; les autres scripts `game/outils/blender/` n'ont pas encore été retestés en 5.2.
  Après avoir refait un `.glb`, lancer `godot --headless --path . --import` : sinon le jeu garde l'ancien modèle.
- Mesures (scène « comme l'image ») : ~80 images/s en 1280×720, ~49 en 1920×1080, à l'arrêt comme en marchant.
  Forward+ (Vulkan) marche aussi : 52 en 1080p (sans vraies lumières).
- Piège : la mini-carte redessinée à chaque pas coûtait ~23 ms par image sur ce PC. Son fond est maintenant
  dessiné une seule fois dans une image (`hud.gd`, `_preparer_fond_carte`).

## Méthode « comme l'image » (depuis le 01/12/2026)
- Capture du jeu avec la caméra par défaut, puis comparaison côte à côte avec `references/concept/gameplay-imagine.jpg`
  (image de suivi : `docs/captures/image-cible-v1-comparaison.png`). On corrige l'écart le plus visible, puis on recommence.
- La scène suit la composition de l'image : maison de trois quarts au fond à gauche, potager en rangs derrière la palissade,
  chemin qui s'ouvre sur un fleuve très large (autre rive à ~250 m), vapeur au loin, grands arbres à droite.
- Soleil haut, à droite, vers le fleuve (`direction_soleil` = (0.45, 0.82, -0.3)) : ombres vers la gauche et vers la caméra.
- Nuages = grandes cartes peintes (`forme 3` de `feuillage.gdshader`), placées dans `_nuages()`.
- Les trous du feuillage dans la carte d'ombres sont alignés sur les rayons du soleil (`ombre_carte.gdshader`).
- Passe « décor » du 01/12/2026 (v25-v27, `docs/captures/image-cible-v27-comparaison.png`) : troncs en tronçons penchés avec
  fourche (`_arbre`, `_tige` dans `cour_polly.gd`) et d'un brun plus chaud ; verts du feuillage réchauffés (ombres vert
  chaud au lieu de bleu-vert, défauts de `feuillage.gdshader`) ; bateau à vapeur à coque sombre, peu de brume
  (`bateau_vapeur.gd`) ; deux arbres reculés pour dégager le bateau. Restent : ombres tachetées du chemin (feuilles),
  bateau encore pâle, rive d'en face à garnir d'arbres, troncs encore trop lisses.
- Passe « chemin et lumière » (v28-v32, `image-cible-v32-comparaison.png`) : le chemin est surtout éclairé avec des ombres
  tachetées par les feuilles (trous du feuillage plus petits et plus nombreux dans `ombre_carte.gdshader`), ombre du sable
  plus sombre et chaude, sable plus orangé ; ciel plus clair (`ciel.gdshader`) ; deux grands arbres à gauche derrière la
  maison ; arbre du premier plan réduit ; fillettes rapprochées du chemin (`jeu.gd`) ; bateau blanc moins lilas.
  ~48 images/s en 1080p. Restent : fissures et cailloux du chemin, contours « à la main » du feuillage,
  visages de Tom/Huck.
- Passe « bateau et rive » (v33-v35, `image-cible-v35-comparaison.png`) : la fumée du bateau était cachée par la cime d'un
  arbre (piège : déplacer un arbre peut masquer le bateau) ; arbres écartés (x=25 à 38), bateau à x=25, fumée refaite en
  34 petites bouffées sombres puis claires ; deux langues de terre boisées sur l'autre rive (`_rive_en_face`) ; écorce
  avec reflets chauds et stries plus marquées. ~48 images/s en 1080p.
- Passe « sol » (v36-v37, `image-cible-v37-comparaison.png`) : 240 petits cailloux et 46 fissures en zigzag sur le chemin
  (`_details_chemin`), ombre du sable taupe plutôt que brun-rouge. Restent : contours « à la main » du feuillage,
  visages de Tom/Huck, troncs encore simples. Le chien : contour réglé à 0.0035 (0.005 = points noirs, 0 = silhouette molle).
  Cimes relevées (tronc jusqu'à 5,2 t, feuillage à 6,3 t, `image-cible-v39-1080p.png`) : on voit les troncs et le ciel entre eux.
  Feuillage : trait 2,4 px au lieu de 1,4 et nervures dans les paquets (`feuillage.gdshader`, `image-cible-v40-1080p.png`).
  Huck regarde vers la caméra au départ (`jeu.gd`, `regarder(... + Vector3(1,0,7))`) : sur les captures il regardait Tom,
  donc de profil. Les visages de Tom et Huck, vus de face (`--seul --camera=180,4,1.3 --visee=1.25`), sont déjà très réussis.
  Pieds de troncs évasés, trait plus épais (`image-cible-v42-comparaison.png`).
  Troncs en S (4 tronçons) + une branche basse (`image-cible-v43-1080p.png`, 02/12/2026). Vitesse à remesurer :
  16 i/s mesurés pendant que l'auteur jouait en même temps (deux jeux ouverts).
  Vérifié le 01/12/2026 : `--tester-actions` OK (parler, lance-pierre), aucune erreur ; manette et longue durée non testées.
- Ciel peint par Gemini (02/12/2026, `docs/captures/ciel-gemini-comparaison.png`) : `game/textures/ciel_gemini.jpg`
  (panorama 21:9, importé limité à 2048 px + mipmaps), plaqué par `ciel.gdshader` (`utiliser_image`) en 4 copies
  en miroir de 90° × 38° autour de la caméra ; remplace les cartes `_nuages()`. `--ciel-calcule` revient à l'ancien ciel.
  ~50 images/s en 1080p (47 avec l'ancien). Gemini se pilote dans le navigateur intégré (compte de l'auteur).
- **Projection peinte** (02/12/2026, `docs/captures/peinture-v2-comparaison.png` et `-mouvement.png`) : Gemini a refait
  l'image de gameplay sans personnages ni interface (`references/concept/gameplay-decor-seul.jpg`, copiée en
  `game/textures/peinture_decor.jpg`, importée sans compression). Elle est projetée comme une diapositive depuis la
  caméra de départ (`_activer_projection` dans `jeu.gd`, `shaders/projection_peinte.gdshaderinc`, incluse par décor,
  feuillage, eau, contour des décors et ciel ; `recevoir_projection = false` pour le chien et les contours des
  personnages). Vue de départ = la peinture au pixel près ; en marchant, la peinture s'étire sur la géométrie ;
  hors de son champ, ancien décor. Le filtre pellicule devient neutre. `--sans-peinture` la coupe.
  ~46 images/s en 1080p. Pour donner une image à Gemini : la mettre dans le Drive de l'auteur (connecteur Drive),
  puis « + > Ajouter depuis Drive » (le collage et le téléversement direct ne marchent pas dans le volet).
- Personnages calés sur l'image (02/12/2026, `docs/captures/persos-v3-comparaison.png`) : Tom part de z=5,55,
  mesure 1,77 m (`tom.gd`, HAUTEUR), caméra à 3,95 m (`camera_joueur.gd`) → caméra au même endroit qu'avant ;
  Huck et chien placés d'après leurs pieds sur l'image ; fillettes à droite (x+4,7 / x+5,7), petits enfants au bout
  du chemin. `ZONES_LIBRES` (`cour_polly.gd`) : pas de buisson ni plante là où la peinture montre de l'herbe dégagée
  (sinon un objet 3D peint cache un personnage, qui « disparaît » dans la peinture : piège de la projection).
  `--pose-image[=t,h,c]` fige Tom, Huck et le chien en pleine marche (défaut 0.75,0.25,0.25) pour comparer.
  Comparer en `--resolution 1600x900` : en « 1920x1080 » la fenêtre fait en réalité 1920×1061 (barre de titre).
  Superposition à 50 % : script `superpose` (cadrage = celui de la projection, image 1,792 contre écran 1,778).
- Piège corrigé : l'exclusion des objets de la carte d'ombres comparait un StringName à des String (`String(c.name)`).

## Options de test (après `--` sur la ligne de commande de Godot)
- `--capture=fichier.png --images=N` : prend une image et mesure la vitesse (synchro verticale coupée).
- `--camera=lacet,tangage,distance` et `--visee=hauteur` : placent la caméra.
- `--position=x,z`, `--marcher` : placent Tom, ou le font marcher.
- `--seul` / `--seul=huck` / `--seul=chien` : un seul personnage à l'écran.
- `--manette` : boutons de manette dans l'interface.
- `--dialogue` : ouvre le dialogue avec Huck.
- `--cacher=Chemin1,Chemin2` : cache des noeuds (pour mesurer leur coût).
- `--tester-actions` : test automatique de peindre / tirer / pêcher.
- `--tester-manette` : envoie de faux signaux de manette (stick gauche, stick droit, bouton ○) et mesure les effets ;
  OK le 01/12/2026 (Tom avance, la caméra tourne, il saute). Une vraie manette reste à essayer à la main.
- `--action=peindre` (tirer, parler, pecher_lancer...) : Tom joue cette animation (pour la photographier).
- `--sans-ombre` : coupe les ombres portées peintes ; `--debug-ombre` : affiche la carte d'ombres.
- `--bande-annonce` : vidéo de présentation jouée toute seule (`scripts/bande_annonce.gd`, ~40 s, titre, 5 plans,
  carton avec GitHub et Discord). Filmer : `godot --path . --write-movie export/bande-annonce.avi --fixed-fps 30
  --resolution 1920x1080 -- --bande-annonce` (image par image : fluide même sur la HD P530, ~3 min). Pas de ffmpeg
  sur le PC : MP4 fait par le transcodeur de Windows (Media Foundation via PowerShell), 08/12/2026.
  La peinture projetée est coupée pendant le plan du fleuve (elle ne colle qu'à la vue de départ).

## Héritage du vieux Mac (MacBook Pro 2014, Intel Iris 5100) — à revoir sur un PC plus puissant
- Rendu **gl_compatibility** : sur ce Mac, les lumières de Godot affichaient tout en noir et Vulkan plantait.
  - Tous les shaders sont donc `unshaded` : le soleil est calculé à la main via les uniformes globaux
    `direction_soleil`, `couleur_soleil`, `couleur_lointain`.
  - Les ombres portées sont « peintes » : carte calculée une seule fois (`ombres_peintes.gd`), ombres rondes sous les personnages.
  - Sur un PC avec une vraie carte graphique, on peut passer en **Forward+** avec de vraies lumières et ombres.
- Optimisations nécessaires sur ce Mac :
  - fusion des objets par matériau (`fusion.gd`) ;
  - interface en couches ;
  - pas de MSAA, lissage FXAA dans `pellicule.gdshader`.
- Mesures sur ce Mac : ~48 images/s à l'arrêt, ~41 en marchant.
- La police de l'interface est cherchée parmi les polices du système (Avenir Next Condensed sur Mac).
  Sous Windows, elle se rabat sur Arial Narrow ou Arial : mieux vaut inclure une police dans le projet.
- Blender 5 ne fonctionne pas sur les Mac Intel ; la plupart des scripts ont été écrits avec Blender 4.5 LTS (le PC Windows utilise la 5.2).

## Pièges GDScript / Godot rencontrés
- `trait` est un mot réservé en GDScript 4.7 : utiliser `ligne`.
- La fusion d'objets demande que les noeuds soient déjà dans l'arbre : fabriquer les modèles dans `_ready`.
- Redessiner toute l'interface à chaque image coûtait ~17 images/s sur le vieux Mac.

## Assets 3D
- Pour transformer une image en modèle : skill image-vers-3d-profondeur.
- Après chaque rendu visé, appeler le sous-agent critique-visuelle ; 4 tours au plus.
- Sauvegarder le .blend avant tout execute_blender_code.
- Exporter en .glb low-poly pour Godot.
