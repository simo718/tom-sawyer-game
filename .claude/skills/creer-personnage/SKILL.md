---
name: creer-personnage
description: >
  Marche à suivre pour créer un personnage 3D du jeu Tom Sawyer (Godot) à partir d'images, comme on l'a fait
  pour Tom, Huck et le chien : fiche de personnage dans Gemini, découpe des vues, modèle 3D par Hunyuan3D,
  allègement, squelette et animations (Mixamo pour un humain, script Blender pour un animal), puis
  branchement dans le jeu. Utilise ce skill dès que l'auteur veut ajouter, refaire ou améliorer un personnage
  ou un animal du jeu (Becky, Tante Polly, Sid, Injun Joe, Muff Potter, un chat, un cheval, un PNJ du village...),
  même s'il ne dit pas « modèle 3D », « Hunyuan » ou « Mixamo ».
---

# Créer un personnage du jeu (méthode Tom / Huck / chien)

L'auteur est débutant et parle français : il juge sur le résultat à l'écran, pas sur la technique.
Tu pilotes toi-même les sites (Gemini, Hunyuan3D, Mixamo) dans **son Chrome**, où il est déjà connecté
(outils `mcp__claude-in-chrome__*`). Il a dit « occupe-toi de le faire » : ne lui demande que ce qui
relève du goût (le personnage lui ressemble-t-il ?) ou d'une connexion à refaire.

Le but est l'image cible `references/concept/gameplay-imagine.jpg` et, pour Tom/Huck/chien,
`references/concept/charadesign-imagine.jpg` : un style anime années 80, aplats + trait d'encre.
Reste fidèle à la série Nippon Animation (1980) pour les autres personnages (captures dans `references/`).

Repères dans le projet :
- Détails et historique : `docs/05-personnages-3d.md` (à compléter à chaque nouveau personnage).
- Scripts Blender : `game/outils/blender/` (`preparer_ia.py`, `alleger_decimation.py`,
  `assembler_mixamo.py`, `animer_chien.py`).
- Scripts de découpe de ce skill : `scripts/decouper_humain.py`, `scripts/decouper_animal.py`.
- Blender 4.5 : `C:\Program Files\Blender Foundation\Blender 4.5\blender.exe` (toujours `-b --factory-startup`).
- Godot : voir `CLAUDE.md` (exécutable « console » pour les tests, `--headless --import` après chaque `.glb`).

Dans la suite, `<nom>` est le nom du personnage en minuscules sans accent (ex. `becky`).

---

## Étape 1 — La fiche du personnage (Gemini)

Pourquoi : Hunyuan3D reconstruit beaucoup mieux un personnage à partir de 4 vues cohérentes
(face, profil, dos) que d'une seule image ; la fiche fixe aussi le design avant de dépenser des essais 3D.

1. Rassemble 1 ou 2 images de référence du personnage (captures de la série ou image de l'auteur)
   dans `references/concept/personnages/<nom>-reference-1.png`.
2. Dans Gemini (gemini.google.com, déjà connecté) : « + » → importer les références, puis ce texte
   (adapte la description ; garde l'anglais, Gemini le suit mieux) :

   Humain :
   ```
   Generate an image: Character turnaround sheet of this exact <boy/girl/woman/man>, same face, hair, clothes
   and colors, same 2D anime style (1980s Japanese TV anime look, clean dark brown ink outlines, flat cel shading).
   Three full-body views side by side: front, side, back. Head to feet fully visible.
   Neutral A-pose: standing straight, arms slightly away from the body, hands open and relaxed.
   <description précise : coiffure, habits, couleurs, chapeau, pieds nus ou chaussures>. Nothing in the hands.
   Plain white background, no shadows, no text.
   ```
   Animal : même texte avec « this exact small <animal> », « Standing still on four legs, legs straight,
   mouth closed ».
3. Vérifie la fiche toi-même : mêmes habits et couleurs que la référence, trois vues cohérentes,
   **bras écartés du corps** (sinon Mixamo colle les bras au torse), rien dans les mains.
   Si un détail cloche, redemande en précisant ce qui ne va pas.
4. Télécharge (bouton de téléchargement de l'image). Piège : Chrome l'enregistre souvent en
   `Téléchargements\<uuid>.tmp` (un JPEG complet, vérifier `ffd8` au début) ou dans `Documents`
   sous `Gemini_Generated_Image_*.jpg`. Copie-la en `references/concept/personnages/<nom>-fiche.jpg`.
5. Montre la fiche à l'auteur si c'est un personnage nouveau : c'est une question de goût.

## Étape 2 — Découper les vues

```
python .claude/skills/creer-personnage/scripts/decouper_humain.py <nom>-fiche.jpg <dossier> <nom>
python .claude/skills/creer-personnage/scripts/decouper_animal.py <nom>-fiche.jpg <dossier> <nom>
```
(lance-les depuis `references/concept/personnages/`, dossier `.`)

- Humain : chaque vue est ramenée à la même hauteur (920 px dans un carré de 1024).
- Animal : **même échelle pour les trois vues et pattes sur la même ligne** — un animal est bien plus
  large que haut de profil ; la découpe « humain » déformerait les proportions.
- Les deux produisent `<nom>-face.png`, `<nom>-profil.png`, `<nom>-profil-droit.png` (miroir), `<nom>-dos.png`.
  Regarde-les : le script s'arrête s'il ne trouve pas exactement 3 silhouettes (fond pas blanc, ombres...).

## Étape 3 — Modèle 3D (Hunyuan3D)

Site : 3d.hunyuan.tencent.com → « 高模生成 » (modèle détaillé). **3 générations gratuites par jour**
(compteur « 今日剩余生成次数 » en haut à droite) : il en faut 2 par personnage (modèle + allègement).

1. « 图生3D » → « 上传多视图 » → « + » pour ouvrir les cases. Envoie les fichiers avec `file_upload`
   sur les champs cachés (trouvés avec `find`) :
   **正图** = face, **背图** = dos, **左图** = `<nom>-profil.png` (il regarde vers la gauche de l'image),
   **右图** = `<nom>-profil-droit.png`.
   Piège : une case reste parfois vide sans message ; fais une capture et renvoie le fichier manquant.
2. Réglages : modèle **V3.6**, **500k** faces, « 纹理设置 » : **4K**, « 去光处理 » activé, format **png**.
3. « 立即生成 », environ 10 min (attends avec une commande `sleep` en arrière-plan, pas en boucle).
4. « 下载 » → **glb** (~50 Mo). Range-le en `game/modeles/ia/<nom>-hunyuan.glb`.
   (Le dossier `ia/` a un `.gdignore` : Godot ne charge pas ces fichiers bruts.)

## Étape 4 — Version allégée

Pourquoi : 500 000 faces, c'est trop pour le PC (GPU intégré, objectif ≥ 30 images/s) ; il faut ~22 000 faces.

- Si un essai reste : « 低模拓扑 » (menu de gauche) sur le modèle, faces adaptatives, **四边面**,
  « 立即生成 », puis télécharger en glb → `game/modeles/ia/<nom>-hunyuan-retopo.glb`.
  C'est le meilleur résultat (vraies quadrilatères, se plie bien aux articulations).
- Sinon (plus d'essais) : décimation dans Blender, moins propre mais suffisante :
  `blender -b --factory-startup -P game/outils/blender/alleger_decimation.py -- <nom>-hunyuan.glb <nom>-hunyuan-retopo.glb 24000`

Puis recopie la couleur du modèle détaillé sur le modèle allégé :
```
blender -b --factory-startup -P game/outils/blender/preparer_ia.py -- <nom>-hunyuan.glb <nom>-hunyuan-retopo.glb <sortie> 2048
```
- Humain → sortie `game/modeles/ia/mixamo/<nom>.fbx` (pour Mixamo).
- Animal → sortie `game/modeles/ia/<nom>_prepare.glb`.
Ne fais pas simplement « alléger le modèle détaillé » : la texture garde des taches aux coutures.
Vérifie l'image `*_couleur.png` produite (les morceaux doivent avoir les bonnes couleurs).

## Étape 5a — Humain : squelette Mixamo

1. mixamo.com (déjà connecté) → « Upload Character » → `file_upload` du `<nom>.fbx`.
2. Repères (menton, poignets, coudes, genoux, entrejambe) : glisse-les avec `left_click_drag` depuis la
   colonne de gauche, symétrie cochée, puis **vérifie avec un zoom** avant de valider.
3. **Skeleton LOD : « 2 Chain Fingers (41) »**. Le squelette standard (65) échoue sur nos modèles
   (« Unknown error while generating motion » ou retour silencieux à l'écran des repères).
   Piège : `form_input` ne change pas vraiment ce menu ; clique dessus puis `Down Down Enter`,
   et vérifie par un zoom qu'il affiche « 2 Chain Fingers (41) ».
4. Next → attends l'aperçu (il marche) → Next. Mixamo remplace le personnage précédent du compte : sans
   importance, tout est déjà dans le projet.
5. DOWNLOAD (FBX Binary, T-pose, avec peau) → `game/modeles/ia/mixamo/<nom>-squelette.fbx`
   (Chrome l'enregistre souvent `Documents\<nom>.fbx` ou en `.tmp`).

**Si Mixamo refuse le personnage** (« Unknown error while generating motion », cas du voisin et de la
promeneuse le 07/12/2026) : ne t'acharne pas, pose le squelette dans Blender avec
`game/outils/blender/rig_auto.py` (squelette de Polly recalé d'après des repères en cm, poids automatiques).
Allège alors avec `alleger_voxel.py` (sans `--quad`) avant `preparer_ia.py`. Marche à suivre complète :
`docs/05-personnages-3d.md`, section « Voisin et promeneuse ». Le `.blend` produit remplace
`<nom>-squelette.fbx` dans `assembler_mixamo.py`, et les animations de Polly jouent telles quelles.

**Animations par script (07/12/2026)** : injecte `game/outils/mixamo/mixamo.js` dans l'onglet Mixamo
(`javascript_tool`), puis `mixamo.chercher("female walk")` et
`mixamo.telechargerAnimations([{id, nom, surPlace}])` (sans `await` si c'est long : résultat dans `window.__fini`).
Le personnage aussi : `mixamo.telechargerPersonnage("<nom>-squelette")`. Fichiers sur le Bureau.
Robe longue : ajoute `--garder-bras --jupe` à `assembler_mixamo.py` et prends des animations aux pieds immobiles.

**Animations** : un humain de taille proche de Tom (1,1–1,3 m dans le fichier) peut réutiliser
`game/modeles/ia/mixamo/tom-anims/` telles quelles (même squelette 41 os) — c'est ce qu'on a fait pour Huck.
Pour un adulte ou des gestes propres (Tante Polly qui gronde, Injun Joe...), télécharge les animations
voulues sur Mixamo : FBX, « Without Skin », 30 i/s, « In Place » pour marcher/courir, nommées en français
dans un dossier `<nom>-anims/` (`attendre.fbx`, `marcher.fbx`, `courir.fbx`, `parler.fbx`...).

Assemble :
```
blender -b --factory-startup -P game/outils/blender/assembler_mixamo.py -- <nom>-squelette.fbx <dossier-anims> game/modeles/<nom>_ia.glb
```
Le script refait les bras de « attendre », « marcher » et « courir » (Mixamo garde les bras écartés et pliés
devant, effet « robot » que l'auteur a remarqué) et crée « peindre ». Vérifie les poses avec une planche
d'images rendue dans Blender (voir l'aperçu dans `docs/05-personnages-3d.md`).

## Étape 5b — Animal : squelette par script

Mixamo ne sait pas faire les quadrupèdes. `animer_chien.py` crée le squelette (racine, dos, cou, tête,
2 os de queue, 4 pattes en 2 os), les poids et les animations `attendre`, `trotter`, `courir` :
```
blender -b --factory-startup -P game/outils/blender/animer_chien.py -- <nom>_prepare.glb game/modeles/<nom>_ia.glb <apercu_prefixe>
```
Les positions des os sont réglées pour le chien (0,8 m, regarde vers -Y, sa gauche = +X). Pour un autre
animal, copie le script et **mesure d'abord** le modèle (rendu de profil, boîte englobante) pour replacer
épaules, hanches, cou, tête et queue. Regarde toujours la planche d'aperçu : pattes qui se déchirent ou
corps qui suit une patte = rayons d'influence à revoir. Le script blanchit aussi le pelage (`BLANC`) :
mets 0 pour un animal qui n'est pas blanc.

## Étape 6 — Dans le jeu (Godot)

1. `godot --headless --path . --import` (sinon le jeu garde l'ancien fichier).
2. Chargement : `ModelePersonnage.charger_anime(parent, "res://modeles/<nom>_ia.glb", echelle, ligne)`
   (`modele_personnage.gd`). Il applique le rendu du jeu (aplats + trait d'encre) et met en boucle
   les animations listées dans `ANIMS_EN_BOUCLE` (ajoute-y les nouvelles boucles).
   - PNJ humain : dans `jeu.gd`, ajoute à sa tenue `ia = "res://modeles/<nom>_ia.glb", hauteur = <m>,
     hauteur_ia = <hauteur du fichier>` ; `pnj.gd` choisit attendre/marcher/courir/parler tout seul.
   - Animal : sur le modèle de `chien.gd` (`MODELE_IA`, `ECHELLE_IA`, vitesses de référence).
   Garde l'ancien modèle comme repli (le jeu doit marcher même sans le `.glb`).
3. Trait d'encre : 0,016 pour un humain. Pour un modèle décimé (poils, fourrure), un trait épais fait des
   points noirs : le chien est à 0,0035.
4. Vérifie, toujours avec l'exécutable « console » :
   - `--seul=<nom>` (ou `--seul`) `--camera=180,4,1.3 --visee=1.25 --capture=...` : visage de face ;
   - capture « comme l'image » 1080p et comparaison côte à côte avec `references/concept/gameplay-imagine.jpg` ;
   - `--marcher --rafale=<dossier>` : 16 images de la marche (bras, pieds) ;
   - vitesse : jamais sous 30 images/s (la ligne « Images par seconde » de `--capture`).
   Ne mesure pas la vitesse pendant que l'auteur joue : deux jeux ouverts faussent la mesure.
   Ne tape rien au clavier pendant une capture : la fenêtre prend le focus et le personnage bougerait.

## Étape 7 — Garder la trace

- Ajoute une section au personnage dans `docs/05-personnages-3d.md` (fichiers, réglages, pièges nouveaux).
- Mets à jour `CLAUDE.md` si un fichier ou une règle change, et la mémoire du projet si c'est utile.
- Montre à l'auteur une capture avant/après et dis franchement ce qui n'est pas encore comme l'image.
