# Audit franc de l'existant (18/12/2026)

> Branche `refonte-audit`. Aucun fichier du jeu n'a été modifié : seuls ce document et le plan
> (`08-plan-refonte.md`) ont été ajoutés. Rien n'a été envoyé en ligne, rien de payant utilisé.

**Comment lire les étiquettes.** Chaque constat porte une étiquette de fiabilité :
**[V]** vérifié pendant cet audit (jeu lancé, capture regardée, code lu) · **[N]** repris des notes du dépôt
(`CLAUDE.md`, `docs/`), pas revérifié · **[I]** déduit, à confirmer.

Mesures faites sur ce PC (Xeon E3-1245 v5, Intel HD P530), 1600×900, Forward+, Godot 4.7.2.
Les captures de l'audit sont dans le dossier temporaire de la session ; la planche « trois styles » est
`docs/captures/refonte-3-styles.png` (non publiée, comme toutes les captures non citées).

---

## 1. Verdict en une phrase

Le projet a de **bons morceaux isolés** (quelques bâtiments, les arbres, le ciel, l'interface, les sons, la
quête de la palissade) mais **pas de direction artistique unique** : le jeu mélange trois styles, quatre chaînes
de fabrication de personnages et deux systèmes de rendu, et tout le soin a été concentré sur **une seule vue**
(le départ). Dès qu'on tourne la caméra ou qu'on s'éloigne de la cour, le rendu retombe. Ton jugement
« c'est encore dégueulasse » est, sur ce point, **exact**.

## 2. Pourquoi on a plafonné (la cause, pas les symptômes)

1. **Largeur avant profondeur.** En dix jours on a ajouté rue, église, école, bois, quai, île, 11 habitants,
   sons, trait d'encre… sans jamais amener un seul lieu ou un seul personnage au niveau « fini ». Résultat : beaucoup
   de choses, aucune convaincante. **[N]** (feuille de route + historique git)
2. **Le style n'a jamais été tranché.** Trois cibles coexistent (section 3). On a corrigé « l'écart le plus
   visible » à chaque tour, vers une cible qui change selon la page lue. **[V]**
3. **Soin concentré sur une caméra.** La « peinture projetée » (`_activer_projection`) colle une image de Gemini sur
   la géométrie *seulement* depuis le point de départ et s'efface au-delà de 8 à 22 m. Le départ est donc beau par
   construction, le reste est le vrai jeu. **[V]** (code + captures : départ très réussi, rue et colline nettement
   plus plates)
4. **Les générateurs IA fabriquent du réaliste** (textures cuites, topologie sale) ; on a ensuite passé des
   semaines à les rattraper (aplats par script, tabliers rattachés au bassin, « parler » qui déchire…). **[N]**
   C'est le mauvais outil pour un style en aplats, et c'est la raison des 4 chaînes parallèles.
5. **Pas de filet de sécurité** : aucun test automatique de non-régression, 33 options de test noyées dans
   `jeu.gd`, mesure de qualité = « je regarde une capture ». **[V]**

## 3. Écart avec la direction artistique visée

Trois images, trois styles (voir `docs/captures/refonte-3-styles.png`) :

| | **A. Dessin animé 1980** (captures de `references/`) | **B. Image cible** (`gameplay-imagine.jpg`) | **C. Le jeu aujourd'hui** |
|---|---|---|---|
| Personnages | Aplats sans ombre, trait brun fin, gros yeux ovales, joues rondes roses | Aplats avec ombre douce, trait brun, visages très expressifs, détails de tissu | Ombrage en deux tons + liseré de lumière, trait écran, texture IA « grainée » (trames) |
| Décors | Gouache plate, violet/lavande dans l'ombre, coups de pinceau visibles, rue grise et boueuse | Peinture moderne riche : lumière, feuillage dense, herbe détaillée | Mélange : bâtiments propres et saturés, sol d'herbe uniforme, feuillage en cartes à traits |
| Lumière | Quasi absente | Soleil marqué, ombres portées longues | Vraies ombres Forward+ + peinture projetée au départ |

**Constats [V]**
- La rue du jeu (sable orangé uniforme, façades bleues/rouges très saturées) n'a presque rien de la rue de l'anime
  (terre grise mouillée, façades ternes, ciel jaune-vert de fin de journée).
- Les décors hors cour sont **vides et plats** : colline de l'église = grande pelouse verte, stèles violettes
  lisses, puits isolé ; les buissons ressemblent à des choux-fleurs.
- Les visages des personnages IA portent des **taches et trames** visibles de près ; Huck regarde de côté avec le
  regard « éteint » (capture `habitants-hyper3d-sud.png`) ; les habitants de la rue partagent la même mimique.
- Les 11 habitants appartiennent à **trois familles incompatibles** : formes simples (fillettes), sculptés par script
  (Collins, Joe, Amy, Muff, Ben), Hyper3D réaliste (Pat, John, boulanger, épicier). Côte à côte, c'est visible.
- **Dilemme déjà enregistré** (`CLAUDE.md`) : l'image cible « prime » sur l'anime pour Tom, Huck, le chien et la maison
  de Polly, alors que ta demande d'aujourd'hui est « le dessin animé de 1980 en cel shading ». Ces deux consignes
  ne sont pas compatibles telles quelles. **→ décision n°1 du plan.**

## 4. Bugs, défauts et manques

### 4.1 Confirmés pendant l'audit
| # | Constat | Étiquette |
|---|---|---|
| B1 | `--carte=…` plante : `Node not found: CourPolly/OmbresPeintes/CarteOmbres` puis `get_texture on null` (déjà noté dans CLAUDE.md, jamais corrigé) | **[V]** |
| B2 | Quête principale « Explorer la forêt avec Huck » : jamais terminée, aucun code ne la fait avancer ; seule la quête de la palissade a une logique | **[V]** (grep : seules lignes 36 et 222) |
| B3 | « Niveau 6 » est une valeur écrite en dur (`hud.gd:29`), non reliée à une règle ; la canne à pêche affiche un message, sans pêche (`docs/04-gameplay.md`) | **[V]** |
| B4 | Aucune sauvegarde (`FileAccess`/`ConfigFile` absents du code) ; fermer le jeu efface la progression | **[V]** |
| B5 | Mode de secours `gl_compatibility` : image **pâle et délavée**, ombres de personnages peintes « maison » ; c'est pourtant le mode des cartes graphiques faibles | **[V]** (capture) |
| B6 | Au point `--position=-20,13` (rue), la caméra est collée à un grand mur sans détail, Tom et Huck devant : soit la position de test est dans un bâtiment, soit la caméra n'évite pas les murs | **[V]** observé, cause **[I]** |
| B7 | Boulanger, épicier, John Rogers : l'animation « parler » déchire leur tablier → désactivée (`sans_parler`), donc ils ne bougent pas en dialogue | **[N]** + code (`pnj.gd:164`) |
| B8 | Taches noires de cuisson sur les côtés des tabliers Hyper3D ; Pat « pas encore passé aux aplats » | **[N]** |
| B9 | Mixamo refuse certains modèles (voisin, promeneuse : cause inconnue) → contournement `rig_auto.py` | **[N]** |
| B10 | L'île Jackson est un décor sans collision, inaccessible ; plusieurs lieux (grotte, maison hantée, autre rive) n'existent pas | **[N]** |

### 4.2 Vérifié « sans erreur » (pour être juste)
- Lancement au départ avec `--tester-actions` (peindre, tirer, pêcher) : **aucune ligne d'erreur** ; `--tester-manette` :
  terminé sans erreur ; captures en rue, sur la colline, sur le ponton : aucune erreur de script. **[V]**
- Donc les « beaucoup trop de bugs » que tu vois sont **probablement visuels et de jouabilité** (collisions,
  caméra, animations, comportements) que des lancements automatisés ne détectent pas. **→ décision n°2 : ta liste.**
  Je ne peux pas inventer ces bugs ; il faut que tu les listes (ou qu'on joue ensemble une session).

### 4.3 Ce qui manque pour que ce soit un jeu
Boucle de jeu (objectifs enchaînés, récompenses), sauvegarde, menu et réglages, intérieurs, cycle jour/nuit,
vraie pêche, journal/collections, musique, localisation anglaise, histoire jouable (une seule quête vraie),
comportements de PNJ (11 habitants font des rondes ou restent plantés). **[V]/[N]**

## 5. Performances

| Vue (1600×900, Forward+) | i/s | GPU ms | Appels de dessin |
|---|---|---|---|
| Départ (cour de Polly) | **34,4** | 28,3 | 616 |
| Rue principale | 42,8 | 22,1 | 378 |
| Colline de l'église | 53,5 | 17,5 | 192 |
| Ponton | 52,4 | 17,8 | 230 |
| Départ en `gl_compatibility` | 41,3 | CPU 19,6 | 429 |

**[V]** Le départ, vue la plus travaillée, est la **plus lente** et à seulement 4 i/s de la limite de 30 ; le trait
d'encre, les ombres réelles et le feuillage coûtent. La carte HD P530 est le goulot (CPU à 1,6 ms). Il n'y a **aucune
marge** pour ajouter des personnages détaillés ou de la végétation dense à cet endroit. **→ décision n°3** : la
cible de vitesse (« jamais sous 30 », `CLAUDE.md`) contredit la note « qualité avant vitesse » du 02/12.

## 6. Architecture du code **[V]** (tailles) / **[I]** (jugements)

- **Le monde est construit par du code, pas par des scènes.** `jeu.tscn` ne contient que 4 nœuds ; `cour_polly.gd`
  (1 197 lignes) fabrique maison, palissade, arbres, herbe, chemin, lointain, fleuve. Conséquence : impossible de
  voir, déplacer ou corriger un objet dans l'éditeur Godot ; tout changement = relecture de code. Pour un auteur
  débutant, c'est le plus gros frein. **[I]**
- `jeu.gd` (761 lignes) cumule orchestration, quêtes, commandes, interactions et **~33 options de test**.
- `village.gd`, `quartier_*.gd` suivent le même modèle (code qui construit) : propre dans l'ensemble (316 / 144 /
  161 / 144 / 240 lignes) mais sans données séparées du code (lieux dans `Village.LIEUX`, c'est la bonne idée).
- **Deux systèmes de rendu parallèles** : ombres réelles (Forward+) et ombres peintes (compat), 12 shaders dont
  plusieurs en doublon (`ombre_ronde`, `ombre_carte`, `ombre_projetee`, `ombre_portee`, `ombre_reelle`, `pellicule`,
  `toon`…), plus la projection peinte, qui est un hack lié à une caméra.
- **Aucun test automatique**, aucune sauvegarde, pas de gestion d'erreurs de chargement (un `.glb` manquant → repli
  silencieux sur des formes simples : le jeu « marche » en ayant l'air cassé).
- Dépôt : 393 fichiers suivis, 168 Mo ; 502 Mo de captures et 772 Mo de modèles hors dépôt (ignorés). Sain.
- **Risque de perte [V] :** la branche `test-godot-4.8` (contient tout le travail depuis 5 commits : rue, habitants
  Hyper3D, Pixal3D…) **n'existe que sur ce disque** (`git branch -vv` : aucune branche distante). Si le PC lâche, 5 commits
  disparaissent ; les modèles IA bruts (`game/modeles/ia/`, 390 Mo) n'ont aucune sauvegarde non plus. **→ décision n°8.**
  Aussi : les skills `.claude/skills/*` et `.mcp.json` ne sont pas suivis.

## 7. Pipeline des personnages **[N]** sauf mention

| Chaîne | Personnages | Résultat | Verdict |
|---|---|---|---|
| Formes simples (code) | fillettes, enfants, repli | Cohérent mais enfantin, sans visage | **jeter** (placeholders) |
| Sculpté par script Blender (`habitants.py`, `commun.py`) | Collins, Joe, Amy, Muff, Ben, Pat, boulanger, épicier | Critique interne **6/10**, même mimique, corps rigide articulé sans squelette | **garder comme base de proportions**, pas comme final |
| Hunyuan3D → Mixamo | Tom, Huck, chien, Polly, voisin, promeneuse | Squelette et animations de qualité, **visage et textures flous/IA** | **garder squelette + animations**, refaire le corps visible |
| Hyper3D (payant) | Pat, John, boulanger, épicier | Fidélité forme 8/10, **animation 4,5/10**, textures réalistes à remettre en aplats, tabliers qui se déchirent | **arrêter**, les générateurs ne suivent pas le style |
| Pixal3D / Hunyuan 2.1 / Kaggle / Colab | essais (Pat, Ben, Tom) | 5-7/10, pipeline fragile | **archiver** |
| `rig_auto.py` + `assembler_mixamo.py` + `aplats_texture.py` | rustines | Marchent mais empilent des contournements | **garder l'idée du squelette commun**, simplifier |

Cause racine : **on demande à des IA de fabriquer un style qu'elles ne savent pas faire** (aplats, visage dessiné,
topologie propre) puis on corrige par script. Il faut inverser : *construire* le personnage dans le style, avec les
IA seulement pour la référence 2D.

## 8. À garder / à jeter

**À garder (valeur réelle)**
- Références (`references/`), bible de la série (`docs/01`, `02`), `CLAUDE.md` pour l'histoire des pièges.
- Interface (`hud.gd`) : conforme à l'image, déjà optimisée en couches ; à rebrancher sur de vraies données.
- Quête de la palissade (logique 10 morceaux), dialogues, lance-pierre.
- Bâtiments modelés dans Blender (`devanture.py`, `game/modeles/rue/*.glb`) et arbres (`arbre.py`) : meilleurs éléments du jeu.
- Ciel peint (`ciel_gemini.jpg`), sons fabriqués par script (à juger à l'oreille), relief (`relief.gd`) comme idée.
- Savoir-faire Mixamo : `mixamo.js`, squelette 41 os, animations nommées en français.
- Skill `creer-personnage` : à réécrire pour la nouvelle méthode.

**À jeter ou archiver (rien n'est supprimé : tout reste dans git et dans la branche d'origine)**
- Projection peinte, ombres peintes, filtre pellicule, rendu de secours pâle (voir décision n°6).
- Monolithes `cour_polly.gd` et options de test dans `jeu.gd` (à remplacer par des scènes et un outil de test séparé).
- Personnages Hyper3D / Pixal3D / Hunyuan comme modèles finaux ; scripts Kaggle/Colab (archive).
- Scènes `test_*.tscn`, ancien arbre simple, fonctions « repli » devenues mortes.
- La règle « l'image prime pour les persos, l'anime pour les décors » (décision n°1).

## 9. Les cinq risques de la refonte
1. Refaire le jeu **sans** trancher le style reproduit exactement le problème. → décision n°1 d'abord.
2. Refaire tout d'un coup : même plafond. → tranche verticale, puis extension.
3. Qualité des personnages plafonnée à ~6/10 sans modeleur humain. → décision n°4 (budget/moyens).
4. Vitesse : 34 i/s au départ sur HD P530 laisse zéro marge. → décision n°3.
5. Perte de données (branche locale uniquement). → décision n°8.
