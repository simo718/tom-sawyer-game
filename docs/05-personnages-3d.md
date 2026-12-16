# Personnages 3D par IA — marche à suivre

But : remplacer Tom, Huck et le chien (sculptés par script) par des modèles faits par une IA « image vers 3D »,
puis animés avec Mixamo. Claude s'occupe ensuite de tout le reste dans Blender et Godot.

## Les outils choisis (déc. 2026)

| Étape | Outil | Prix |
|---|---|---|
| 1. Fiches des personnages (images) | ChatGPT ou Gemini (création d'images) | gratuit |
| 2. Image → modèle 3D | **Hunyuan3D** (3d.hunyuan.tencent.com) à essayer en premier, **Tripo** (tripo3d.ai) en second | gratuit (quota par jour / par mois) |
| 3. Squelette + animations | **Mixamo** (mixamo.com, compte Adobe gratuit) | gratuit |

Payer seulement si les essais gratuits ne suffisent pas : un mois de Tripo Pro (~20 $), puis résilier.
Attention : avec l'offre gratuite de Tripo, les modèles créés sont publics sur leur site.

Mixamo ne sait animer que les personnages à deux jambes : **le chien sera animé par Claude** dans Blender.

## Étape 1 — Les fiches personnages

Les outils 3D veulent : **un seul personnage, en entier (de la tête aux pieds), debout, bras écartés vers le bas
(« A-pose »), sans objet dans les mains, sur fond blanc uni, vu de face.**
Une vue de dos et une de profil aident encore plus (Hunyuan3D et Tripo acceptent plusieurs vues).

Dans ChatGPT ou Gemini, joindre l'image de référence (dossier `references/concept/personnages/`)
et coller le texte correspondant (en anglais, ces outils le comprennent mieux).

### Tom — joindre `tom-reference.png`
```
Character turnaround sheet of this exact boy, same face, hair, clothes and colors, same 2D anime style
(1980s Japanese TV anime look, clean dark brown ink outlines, flat cel shading).
Three full-body views side by side: front, side, back. Head to bare feet fully visible.
Neutral A-pose: standing straight, arms slightly away from the body, hands open and relaxed.
Straw hat with brown band, yellow shirt with sleeves rolled to the elbows, dark blue overalls trousers
with blue suspenders, barefoot. Nothing in his hands. Plain white background, no shadows, no text.
```

### Huck — joindre `huck-reference-1.png` et `huck-reference-2.png`
```
Character turnaround sheet of this exact boy, same face, hair, clothes and colors, same 2D anime style
(1980s Japanese TV anime look, clean dark brown ink outlines, flat cel shading).
Three full-body views side by side: front, side, back. Head to bare feet fully visible.
Neutral A-pose: standing straight, arms slightly away from the body, hands open and relaxed.
Old brown felt hat, messy dark brown hair, freckles, red shirt with rolled sleeves,
worn ochre-brown overalls with rolled-up legs, barefoot. Nothing in his hands.
Plain white background, no shadows, no text.
```

### Le chien — joindre `chien-reference-1.png` et `chien-reference-2.png`
```
Character turnaround sheet of this exact small dog, same 2D anime style (1980s Japanese TV anime look,
clean dark brown ink outlines, flat cel shading). Small white shaggy dog like a little bobtail,
long fur fringe over the eyes, black nose, fluffy tail up.
Three full-body views side by side: front, side, back. Standing still on four legs, legs straight,
mouth closed. Plain white background, no shadows, no text.
```

Si le résultat change le visage ou les habits : redemander en précisant ce qui ne va pas.
Enregistrer les images réussies dans `references/concept/personnages/` (ex. `tom-fiche.png`).
**Montrer les fiches à Claude avant de passer à l'étape 2.**

## Étape 2 — Image → 3D

1. Sur Hunyuan3D (ou Tripo) : choisir « image to 3D » (ou « multi-view » si on a face / profil / dos séparés ;
   Claude peut découper la fiche en trois images).
2. Choisir la qualité la plus haute proposée, **avec texture**.
3. Télécharger au format **GLB** (ou FBX).
4. Ranger dans `game/modeles/ia/` (ex. `tom-hunyuan.glb`, `tom-tripo.glb`).

Tom : fiche validée le 01/12/2026 (`tom-fiche.png`), découpée en `tom-face.png`, `tom-profil.png`, `tom-dos.png`
(carrés 1024 px). Le profil montre son **côté droit** (il regarde vers la gauche de l'image).

Huck : fiche Gemini validée le 01/12/2026 (`huck-fiche.jpg`), découpée de la même façon en `huck-face.png`,
`huck-profil.png`, `huck-profil-droit.png` (profil retourné), `huck-dos.png`.

Huck, Hunyuan3D fait le 01/12/2026 par Claude via Chrome (mêmes réglages que Tom) : `huck-hunyuan.glb` (500k faces),
`huck-hunyuan-retopo.glb` (22 473 faces). `preparer_ia.py` → `game/modeles/ia/mixamo/huck.fbx` (+ `huck_couleur.png`, texture OK).
Mixamo (01/12/2026) : **choisir « Skeleton LOD : 2 Chain Fingers (41) »**. Le squelette standard (65) échoue sur Huck
(« Unknown error while generating motion ») ; le menu se règle au clavier (clic puis flèches), sinon il reste sur 65.
→ `game/modeles/ia/mixamo/huck-squelette.fbx`. Pas besoin de retélécharger les animations : celles de Tom
(`tom-anims/`, même squelette, même taille) marchent telles quelles sur Huck.
`assembler_mixamo.py -- huck-squelette.fbx tom-anims game/modeles/huck_ia.glb`. Dans le jeu : `jeu.gd` (tenue de Huck,
clés `ia`, `hauteur`, `hauteur_ia`) et `pnj.gd` (attendre / marcher / courir / parler pendant un dialogue).
~50 images/s en 1080p, comme avant.

Chien (01/12/2026) : fiche faite par Claude dans Gemini via Chrome (`chien-fiche.jpg`), découpée par
`decouper_chien.py`-like (même échelle pour les 3 vues, pattes alignées) en `chien-face/profil/profil-droit/dos.png`.
Hunyuan3D multi-vues, mêmes réglages → `chien-hunyuan.glb`. Plus d'essai gratuit pour la retopologie :
`alleger_decimation.py` (Blender, décimation à 24 000 faces) → `chien-hunyuan-retopo.glb`, puis `preparer_ia.py`
→ `chien_prepare.glb` (texture bakée). **Pas de Mixamo pour un quadrupède** : `animer_chien.py` crée le squelette
(racine, dos, cou, tête, 2 os de queue, 4 pattes en 2 os), les poids (distance aux os) et 3 animations
(`attendre`, `trotter`, `courir`), blanchit le pelage (la fiche IA est crème) → `game/modeles/chien_ia.glb`.
Dans le jeu : `chien.gd` (`MODELE_IA`, `ECHELLE_IA`, vitesses de référence), ~47 images/s en 1080p.
Un chien regarde vers -Y dans Blender (sa gauche = +X). Pistes d'amélioration : refaire une vraie retopologie
Hunyuan quand les essais reviennent ; ajouter « assis », « content » ; adoucir les traits de poil.

**Fait pour Tom (01/12/2026), recette qui marche :**
1. Hunyuan3D « 高模生成 » → « 图生3D » → « 上传多视图 » : face = 正图, dos = 背图, profil = 左图
   (le personnage regarde vers la gauche de l'image), profil retourné = 右图. Modèle V3.6, 500k faces,
   texture 4K, « 去光处理 » (suppression de l'éclairage) activé, format PNG. ~10 min. → `tom-hunyuan.glb`.
2. Hunyuan3D « 低模拓扑 » (retopologie) sur ce résultat : nombre de faces adaptatif, quadrilatères (四边面).
   → `tom-hunyuan-retopo.glb` (~23 000 faces, sans texture, décalé de ~1,7 cm : le script le recale).
3. `blender -b --factory-startup -P game/outils/blender/preparer_ia.py -- detaille.glb retopo.glb sortie.fbx`
   déplie le modèle allégé et y recopie la couleur du détaillé. → `game/modeles/ia/mixamo/tom.fbx`.
   (Simplement alléger le modèle détaillé abîme la texture : taches aux coutures.)
Chaque génération Hunyuan (modèle ou retopologie) consomme un des essais gratuits du jour.
Le dossier `game/modeles/ia/` contient un `.gdignore` : Godot n'importe pas ces fichiers bruts.

**Tripo, essayé le 01/12/2026 : écarté.** Avec l'offre gratuite, le multi-vues et le téléchargement (même GLB 2K)
demandent un abonnement. Le modèle fait depuis la seule vue de face (55 crédits sur 200) est moins fidèle :
chemise jaune vif, sans les traits d'encre, cheveux plus sombres. On garde Hunyuan3D.

Faire Tom d'abord, avec les deux outils : Claude compare et on garde le meilleur pour les trois.

## Étape 3 — Mixamo (Tom et Huck)

Claude prépare d'abord un fichier **FBX** propre à partir du modèle choisi (allégé, bien orienté).
Ensuite, toi :
1. mixamo.com → se connecter (compte Adobe gratuit) → « Upload Character » → envoyer le FBX ;
2. placer les ronds (menton, poignets, coudes, genoux, aine) comme indiqué, puis valider ;
3. télécharger les animations demandées par Claude (marcher, courir, attendre, parler, lancer, pêcher, peindre…),
   format **FBX**, « With Skin » pour la première, « Without Skin » pour les suivantes ;
4. ranger dans `game/modeles/ia/mixamo/`.

**Fait pour Tom (01/12/2026) :** squelette Mixamo standard (41 os « mixamorig: », 65 avec doigts en option),
repères placés avec la symétrie. → `game/modeles/ia/mixamo/tom-squelette.fbx` (T-pose, avec peau, texture incluse).
Animations « Without Skin », FBX, 30 i/s, « In Place » pour la marche et la course
→ `game/modeles/ia/mixamo/tom-anims/` : attendre (Breathing Idle), marcher (Walking), courir (Running),
sauter (Jump, sur place), parler (Talking), tirer (Throw), pecher_lancer (Fishing Cast), pecher_attendre (Fishing Idle).
Mixamo n'a **pas** d'animation pour peindre : Claude la fait dans Blender.
Piège : Chrome enregistre ces fichiers tantôt dans `Documents` sous leur nom anglais, tantôt en `.tmp` dans
`Téléchargements` (contenu complet, à renommer). Dans Blender 4.5, appliquer une action demande aussi `action_slot`.

**Dans le jeu (01/12/2026) :**
`blender -b --factory-startup -P game/outils/blender/assembler_mixamo.py -- tom-squelette.fbx tom-anims game/modeles/tom_ia.glb`
puis `godot --headless --path . --import`. Le script refait les bras de « attendre » (Breathing Idle lève les
avant-bras ; sur l'image, Tom laisse pendre ses bras) et crée « peindre ». Dans Godot : shader personnage avec
texture (`utiliser_texture`), échelle 1,6 / 1,16, ~50 images/s en 1080p comme avant.

## Tante Polly (07/12/2026) et le script Mixamo

Modèle : site Hunyuan V3.6 (meilleur que Kaggle, `docs/captures/polly-3d-v1-comparaison.png`), allégé par
« 低模拓扑 », `preparer_ia.py` → `game/modeles/ia/mixamo/polly.fbx`. Squelette Mixamo 41 os (repères posés à la
main, menton remonté au menton, genoux devinés sous la jupe) → `polly-squelette.fbx`.

**Script Mixamo** (`game/outils/mixamo/mixamo.js`), injecté dans l'onglet mixamo.com connecté : cherche des
animations et les télécharge par l'API du site (6 animations en une minute, sans clic ni capture).
Restent à la main : l'envoi du FBX et les repères. Pièges : `fetch` vers le stockage Amazon est bloqué (CORS),
le script ouvre donc un simple lien ; un appel long dépasse le délai de l'outil → lancer sans `await`
et lire `window.__fini`. Mixamo déconnecte après 24 h sans visite.

Animations de Polly (`polly-anims/`) : attendre (Female Idle), marcher (Female Normal Walk, sur place),
courir (Female Run Forward), parler (General Conversation : pieds immobiles, mieux sous une jupe que
Standing Arguing), gronder (Yelling In Anger), menacer (Vexed Shaking Of The Fist).

Assemblage : `assembler_mixamo.py ... polly_ia.glb --garder-bras --jupe`
- `--garder-bras` : les bras refaits (faits pour Tom) pendaient dans la jupe ; ceux de Mixamo vont bien.
- `--jupe` : la jupe est rattachée au bassin (20 % de cuisse) ; seuls chevilles et souliers sous l'ourlet
  (trouvé par la largeur du modèle) suivent les pieds. Sans ça, chaque pas déchire la robe.
Dans le jeu : PNJ « Tante Polly » au pied de la véranda (`jeu.gd`), 1,95 m (fichier 1,157).
Piège corrigé dans `pnj.gd` : un PNJ immobile était « fusionné » en un bloc, ce qui faisait disparaître un modèle
à squelette. `--seul=polly` marche maintenant pour tout habitant.
Captures : `docs/captures/polly-jeu-v1-*.png`. Restent : petits rabats de l'ourlet aux pieds, corps sans trait
d'encre ni ombre (plus plat que Tom).

## Ce que Claude fait ensuite
- alléger les modèles (vitesse ≥ 30 images/s), les passer au style du jeu (aplats + trait d'encre) ;
- corriger le visage si la texture de l'IA est floue ;
- animer le chien ; brancher tout dans Godot ; captures « comme l'image ».


## Voisin et promeneuse (07/12/2026) — squelette posé dans Blender (Mixamo les refusait)

- Concept par texte sur Hunyuan (« 概念设计 ») : l'envoi d'images au « 高模生成 » reste bloqué sur « 上传中 », le texte marche ; puis « 一键转3D » →
  « 高模生成 », V3.6, 500k, texture 4K png. Le bouton « 下载 » (glb) n'apparaît que quand le modèle est chargé dans
  la vue ; si elle reste sur « 加载中 », recharger la page puis cliquer la vignette.
- Mixamo échoue sur les deux (« Unknown error while generating motion »), quel que soit le maillage
  (décimé, `alleger_voxel.py`, `alleger_voxel.py --quad`), le squelette (41 ou 25 os) ou la place des coudes.
  `polly.fbx` renvoyé le même jour passe : le problème vient de ces modèles. Piste suivante : poser le squelette
  nous-mêmes dans Blender (squelette Mixamo de Polly recalé + poids automatiques), sans Mixamo.
- Requête de pose du squelette (capturée avec `mixamo.espionner()`), unités Mixamo (hauteur ramenée à ~100) :
  `PUT /api/v1/characters/<id>/rig` corps
  `{"rigging_inputs":{"chin":{x,y,z},"larm":…,"rarm":…,"lelbow":…,"relbow":…,"lknee":…,"rknee":…,"groin":…,
  "orientation":{"x":0,"y":0,"z":0,"w":1},"symmetric":true,"for":"both","skeleton-lod":"ThumbIndex"}}`
  (`larm`/`rarm` = poignets ; LOD : "" = 65 os, "ThumbIndexRing" = 49, "ThumbIndex" = 41, "NoFingers" = 25),
  puis `GET /characters/<id>/monitor` jusqu'à `completed` ou `failed`.

### Solution : `rig_auto.py` (squelette sans l'auto-rigger de Mixamo)
1. Allègement étanche : `alleger_voxel.py -- <nom>-hunyuan.glb <nom>-hunyuan-retopo.glb` (voxels fins + décimation
   à 24 000 faces ; ne pas utiliser `--quad`, il perd le bord du chapeau), puis `preparer_ia.py` comme d'habitude
   → `game/modeles/ia/mixamo/<nom>.fbx`.
2. Repères en centimètres depuis les pieds (x, hauteur), un seul côté : `game/modeles/ia/mixamo/<nom>-reperes.json`
   (`chin`, `larm` = poignet, `lelbow`, `lknee`, `groin`). On les lit sur une vue de face rendue dans Blender.
3. `blender -b --factory-startup -P game/outils/blender/rig_auto.py -- polly-squelette.fbx <nom>.fbx <nom>-reperes.json <nom>-squelette.blend C:/chemin/absolu/apercu`
   : reprend le squelette 41 os de Polly, recale les articulations au centre des membres, poids automatiques
   (vérifier `POIDS : sommets sans os 0`), puis replie bras et jambes à l'angle de repos de Polly : ses
   animations jouent alors telles quelles. Aperçus (repos/test de face et profil) : chemin **absolu** obligatoire.
4. `assembler_mixamo.py -- <nom>-squelette.blend <dossier-anims> game/modeles/<nom>_ia.glb` (il accepte un `.blend` ;
   `--garder-bras --jupe` pour une robe longue, comme la promeneuse).
- Animations : celles de Polly (`polly-anims/`) ; le voisin a en plus « Standing Idle » et « Weight Shift Idle »
  téléchargées avec `mixamo.js` (Polly comme personnage actif du compte). Piège : elles arrivent dans
  `Téléchargements` en `<uuid>.tmp` : les renommer en `.fbx`.
- Dans le jeu : clé `ia` + `hauteur_ia` de la tenue (`jeu.gd`), regard vers Tom + (0,0,3) pour être vus de face.
  Promeneuse à x+0,9, z=-8 (à droite du chapeau de Tom ; plus à gauche, les chapeaux la cachaient).
  Captures : `docs/captures/rig/*-planche.png`, `docs/captures/habitants-v5-depart.png`.
- Restes : le voisin lève un peu la tête à l'arrêt ; tache sombre sur sa main (texture).

## Les neuf habitants de la rue en Hunyuan3D (commencé le 16/12/2026)

Personnages : collins, joe, amy, muff, pat, ben, john, boulanger, epicier. Les `.glb` de `habitants.py` restent en repli
(`pnj.gd` prend la clé `ia` de la tenue en priorité, puis `glb`).

- **Fiches : les 9 sont faites** (Gemini, navigateur intégré, description en texte sans image jointe) et découpées en 4 vues :
  `references/concept/personnages/<nom>-{fiche.jpg,face,profil,profil-droit,dos}`. Le boulanger et l'épicier sont inventés
  (aucune capture de la série).
- **Modèles Hunyuan générés le 16/12** (V3.6, 500k, 4K png, multi-vues) : collins, joe, amy, muff. Fichiers pas encore dans le projet.
- **Restent à générer : pat, ben, john, boulanger, epicier** (5 essais, soit le quota d'une journée).
- Hunyuan : 5 essais gratuits par jour le 16/12 ; « 概念设计 » (image depuis du texte) **consomme aussi un essai** ;
  deux générations en parallèle au maximum.
- **Piège : le Chrome piloté peut être sur un autre ordinateur** (16/12 : aucun `chrome.exe` sur ce PC). Les envois de fichiers
  marchent, mais les téléchargements arrivent sur l'autre machine. Vérifier avec `Get-Process chrome` avant de compter dessus.
- Suite, pour chaque modèle : `game/modeles/ia/<nom>-hunyuan.glb` → `alleger_voxel.py` → `preparer_ia.py` → Mixamo (un essai)
  ou `rig_auto.py` → `assembler_mixamo.py` → clés `ia` / `hauteur` / `hauteur_ia` dans `habitants_rue.gd`.
  Appeler Blender 4.5 pour ces scripts (pas retestés en 5.2).
