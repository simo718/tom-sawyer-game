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
- Pour les décors, la fidélité à l'animé reste exigée : les formes grossières sont refusées.
  Comparer avec les captures de `references/` avant de modéliser un lieu.
- **Tranché le 01/12/2026 :** la maison de Polly suit l'image de gameplay (plain-pied, planches gris-beige,
  véranda blanche côté chemin, volets vert olive), pas celle de l'animé. L'auteur veut avant tout le rendu de l'image.
- Objectif de vitesse : **jamais sous 30 images/s**.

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
- `game/outils/decouper_hud.gd` : découpe les images de l'interface dans l'image de gameplay.
- `game/textures/` : textures d'aquarelle **CC0** (Jonas Voland / Voxel Core Lab, licence jointe).
  Le shader décor n'en garde que les variations (`peinture`, `force_peinture`, `echelle_peinture`).
  Importées en VRAM compressée + mipmaps (régler le `.import` si on en ajoute). Pack complet : `references/textures-cc0/`.
- `docs/` : bible de la série, guide des épisodes, direction artistique, gameplay, captures de suivi.
- `references/` : captures de l'animé rangées par lieu et par personnage.
  `photo-tv-*` = photos de la télé ; les originaux HEIC sont dans `_photos-tele-originales/`.

## PC Windows (depuis le 01/12/2026)
- Xeon E3-1245 v5, 8 Go, GPU intégré **Intel HD P530** (pas une vraie carte graphique).
- Godot 4.7.2 (winget) : `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe`
  (lancer depuis `game/` avec `--path .`). En compatibilité, Godot passe par ANGLE (Direct3D 11).
- Blender 4.5.5 LTS : `C:\Program Files\Blender Foundation\Blender 4.5\blender.exe`.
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
- Blender 5 ne fonctionne pas sur les Mac Intel ; les scripts ont été écrits avec Blender 4.5 LTS.

## Pièges GDScript / Godot rencontrés
- `trait` est un mot réservé en GDScript 4.7 : utiliser `ligne`.
- La fusion d'objets demande que les noeuds soient déjà dans l'arbre : fabriquer les modèles dans `_ready`.
- Redessiner toute l'interface à chaque image coûtait ~17 images/s sur le vieux Mac.
