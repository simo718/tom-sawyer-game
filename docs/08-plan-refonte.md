# Plan de refonte (proposition à valider)

> Suite de `07-audit-refonte.md`. Rien n'est lancé tant que tu n'as pas validé. Les durées sont en
> « séances de travail » (une conversation de plusieurs heures), pas en dates : je ne promets pas de calendrier.

## 0. Principes
1. **Un style, tranché une fois, écrit noir sur blanc** (bible), avant toute fabrication.
2. **Profondeur avant largeur** : on amène un petit morceau au niveau « fini » ; on gèle les nouveaux lieux
   (rue, église, école, bois, île…) tant que ce morceau n'est pas validé par toi.
3. **Mesurer, pas juger à l'œil seul** : points de vue fixes comparés à une image de référence, vitesse, zéro erreur.
4. **Rien n'est détruit** : la refonte se fait sur `refonte-audit` ; l'ancien jeu reste sur `test-godot-4.8` et `main`.
5. **Rien de payant ni d'envoyé en ligne sans ton accord explicite**, à chaque fois.

## 1. Bible de direction artistique (livrable de la phase 1)
Le squelette ci-dessous tient quel que soit ton choix de la décision n°1 ; les valeurs chiffrées attendent ta réponse.

| Rubrique | Contenu | Comment on le fixe |
|---|---|---|
| **Cible** | A (anime 1980), B (image cible) ou hybride | décision n°1, avec planche côte à côte |
| **Palette** | 12 à 16 couleurs par famille (peau, cheveux, tissus, bois, feuillage, ciel, terre, eau), valeurs mesurées sur les images de la cible choisie, ombre = teinte lavande, jamais gris | échantillonnage de pixels dans `references/` ; une planche `palette.png` |
| **Proportions** | Tête/corps, taille des yeux, des mains, pieds ; enfants (~5,5 têtes) / adultes (~7) ; tableau de mesures de Tom, Huck, Polly, Ben, chien | mesures sur `ep01-1899`, `dvd-vol1-tom-en-pied`, `charadesign-imagine` |
| **Trait** | Couleur (brun très foncé), épaisseur en pixels à 1080p, trait plus fin à l'intérieur, qui disparaît au loin | réglage unique dans un shader, jamais par objet |
| **Ombrage** | Personnages : 1 ton + 1 ombre franche (A) ou 2 tons doux (B) ; décors : lumière directionnelle + ombre lavande ; **un seul système** | une scène témoin de réglage de lumière |
| **Visage** | Planche de visages dessinés (yeux, bouche, sourcils, joues) par personnage et par émotion (6 minimum) | dessinés en 2D, projetés sur le modèle |
| **Décors** | Gouache : peu de détail fin, motifs de planches, ciel à longues traînées, lointain bleuté ; interdits : buissons « choux-fleurs », sol uniforme sans taches | liste de contrôle, une page par lieu |
| **Références image par image** | Un tableau : chaque point de vue du jeu ↔ 1 capture de l'anime ↔ 1 zone de l'image cible. Pour la tranche 1 : 6 vues (départ, palissade de face, véranda, chemin, fleuve, gros plan Tom/Huck) | construit à partir de `references/lieux/maison-tante-polly`, `palissade`, et la photo `photo-tv-tom-peint-la-palissade-ben` |

Les images de l'animé restent **dans `references/` (non publié)** ; la bible ne les copie pas dans les dossiers publiés,
elle cite leurs chemins.

## 2. Méthode de fabrication des personnages
**Problème à résoudre :** obtenir des personnages en aplats, au visage dessiné, au maillage propre, sur un squelette
commun, sans dépendre de générateurs qui produisent du réaliste.

**Proposition (à valider par un essai, pas une promesse) :**
1. **Référence 2D** : fiche de personnage (face, profil, dos, expressions) — les IA d'image (Gemini, déjà
   utilisé gratuitement) servent *seulement ici*, avec tes images cibles. Pas de génération 3D payante.
2. **Corps de base commun** modélisé dans Blender (script + retouche visuelle) avec **deux silhouettes** (enfant, adulte),
   un squelette unique de 41 os compatible Mixamo → les animations marchent pour tout le monde (marche, course, parler,
   saut, attendre). Fini les chaînes parallèles et le rig automatique rustiné.
3. **Couleur par zones, pas par texture** : une couleur de matériau par zone (peau, chemise, pantalon, chapeau, cheveux…),
   donc de vrais **aplats**, éditables en un clic ; l'ombre vient du shader, pas d'une texture cuite.
4. **Visage = texture dessinée** sur un masque de tête (système « planche d'expressions » : on change l'image des yeux/de
   la bouche selon l'émotion, comme dans les jeux d'animation). Les cheveux, chapeau et vêtements sont des pièces séparées.
5. **Trait** calculé au rendu (écran), validé *dans l'essai* sur un personnage avec squelette (point technique ouvert :
   l'ancien trait par « coque gonflée » ne fonctionnait pas sur les modèles à squelette, voir `CLAUDE.md`).

**Essai de Tom (1 personnage, ~2-3 séances) avec critères d'arrêt :**
- Réussi si, à 3 points de vue fixes, `critique-visuelle` à l'aveugle donne **≥ 8/10** face à la référence ET que tu valides.
- Au maximum **2 tours** de correction. Si on n'atteint pas 8/10 : **on s'arrête et on te repose la question** (décision n°4)
  au lieu de s'acharner.
- Mesure de coût : triangles, i/s avec Tom + Huck + chien + Polly à l'écran.

**Plafond de qualité à regarder en face :** nos personnages fabriqués par script sont notés **6/10** en critique
interne. Tenir 8 sans modeleur humain n'est pas garanti. D'où la décision n°4 : accepter ce plafond, modéliser
toi-même / avec un artiste, ou autoriser des outils payants (avec plafond de budget que tu fixes).

## 3. Architecture cible
- **Scènes Godot (`.tscn`) éditables** : une scène par lieu (`cour_polly.tscn`), des **préfabriqués** réutilisables
  (`maison_polly`, `palissade_section`, `arbre`, `buisson`, `personnage_base`). Le code ne « construit » plus le monde,
  il le charge ; on peut tout voir et déplacer dans l'éditeur.
- **Services globaux** (autoload) : `Quetes`, `Sauvegarde`, `Sons`, `Options`, `Dialogues` ; **données séparées du code**
  (fichiers de ressources pour PNJ, dialogues, lieux, quêtes).
- **Un seul chemin de rendu** (Forward+ à vraies lumières) ; le mode de secours est décidé à part (décision n°6).
  Suppression de la projection peinte, des ombres peintes, du filtre pellicule.
- **Outil de test séparé du jeu** (`outils/test/`) : parcours de points de vue fixes, mesures i/s, recherche d'erreurs ;
  une commande `tester.ps1` qui rend un rapport pass/fail. Fini les 33 options dans `jeu.gd`.
- **Dossier de sources** (`sources/` : .blend, planches de visages, scripts de fabrication) séparé de `game/`.
- Reprise, pas copie aveugle : on lit chaque ancien fichier avant de le réutiliser.

## 4. Tranche verticale 1 : « Cour de Tante Polly et quête de la palissade »
**Contenu (proposition) :** cour, maison de Polly (d'après l'image, décision déjà prise), palissade, potager, chemin,
fleuve et bateau en fond, **4 personnages** : Tom, Huck, Tante Polly, Ben Rogers (la scène de la palissade de l'anime les
réunit : référence `photo-tv-tom-peint-la-palissade-ben.jpg`) + le chien ; quête complète « Repeindre la clôture » de
bout en bout, dialogues, sons, interface branchée à de vraies règles, sauvegarde, menu minimal.
**Tranche 2 (ensuite) :** la rue principale. Elle réutilise déjà de bons bâtiments, mais demande 6 à 9 personnages :
c'est pourquoi je la mets après, pas avant.

**Définition de « fini » (toutes les cases à cocher) :**
1. 6 points de vue fixes, chacun apparié à une référence ; note `critique-visuelle` à l'aveugle **≥ 8/10**.
2. Aucune erreur ni avertissement sur un parcours scripté de 10 minutes (marche, saut, dialogues, quête, sauvegarde/chargement).
3. Vitesse : plancher fixé par la décision n°3, mesuré sur ton PC dans les 6 vues et en marche.
4. La quête se joue du début à la fin sans bug bloquant, y compris après sauvegarde et rechargement.
5. **Ta validation** sur captures et en jouant.
6. Gel : aucun nouveau lieu, personnage ou système ne démarre avant le feu vert.

## 5. Phases proposées
| Phase | Contenu | Sortie | Taille estimée |
|---|---|---|---|
| **P0 – Décisions** | Tu réponds à la section 6 | ce plan validé | — |
| **P1 – Bible DA** | Palette mesurée, proportions, planche de visages, réglage trait/lumière sur une scène témoin | `docs/bible-da/` + scène témoin, validée par toi | 1-2 séances |
| **P2 – Essai Tom** | Corps de base, rig commun, visage dessiné, trait, shader aplats | Tom ≥ 8/10 **ou** stop et décision | 2-3 séances |
| **P3 – Personnages de la tranche** | Huck, Polly, Ben, chien sur la même base | 5 personnages cohérents | 3-4 séances |
| **P4 – Décor de la cour** | Maison, palissade, arbres, herbe, chemin, fleuve en scènes éditables, un seul éclairage | cour au niveau bible | 3-5 séances |
| **P5 – Jeu** | Quête, dialogues, sauvegarde, menu, outil de test | tranche jouable | 2-3 séances |
| **P6 – Revue** | Définition de « fini » cochée, ta validation | feu vert ou liste de reprises | 1-2 séances |

Les fourchettes sont des estimations ouvertes ; P2 peut tout remettre en cause (c'est voulu).

## 6. Décisions qui te reviennent
Je recommande une réponse pour chacune, mais **tu tranches**.

1. **Le style cible (bloquant).** A : fidèle au dessin animé 1980 (aplats, gouache, rue grise) ; B : l'image cible actuelle
   (riche et moderne) ; **hybride (ma recommandation)** : dessin des personnages, couleurs et ambiance de l'anime A, avec
   la lisibilité et la lumière de l'image B. Voir `docs/captures/refonte-3-styles.png`. Tant que tu n'as pas répondu, je ne
   mesure aucune palette.
2. **Ta liste de bugs et de manques.** Mes lancements automatiques ne montrent presque aucune erreur ; les problèmes que tu
   vois sont visuels ou de jouabilité. Donne-moi 5 à 10 exemples (« quand je fais X, il se passe Y ») ou joue avec moi une
   séance et je note.
3. **La vitesse.** « Jamais sous 30 i/s » (CLAUDE.md) ou « qualité avant vitesse » (mémoire du 02/12) ? Et sur quelle machine :
   uniquement ton PC (HD P530) ou une carte graphique plus récente ? Aujourd'hui le départ est à 34 i/s.
4. **Moyens de fabrication des personnages.** (a) accepter le plafond ~6-7/10 de la méthode par script ; (b) tu modélises
   ou un artiste est engagé ; (c) outils payants (Hyper3D…) avec un **budget maximum que tu fixes**. Je propose :
   essai gratuit sur Tom d'abord, puis tu décides au vu du résultat.
5. **La première tranche.** Cour de Polly + palissade + 5 personnages (ma recommandation) ou la rue d'abord.
6. **Rendu de secours.** Forward+ seulement (le jeu exigera une carte compatible Vulkan, plus beau et plus simple) ou garder
   un mode de secours pâle. Ma recommandation : Forward+ seul pour la tranche, mode de secours plus tard.
7. **Périmètre du jeu dans la tranche.** « Niveau », vie, endurance : de vraies règles ou on les retire ? Sauvegarde et menu : oui ?
   Pêche : dans la tranche ou plus tard ?
8. **Sauvegarde du travail.** La branche `test-godot-4.8` n'est que sur ce disque. Je propose de pousser **toutes** les branches
   (et les skills/`.mcp.json` si tu veux) vers ton dépôt GitHub existant (`simo718/tom-sawyer-game`). Je ne le fais pas sans ton oui ;
   les modèles IA bruts (390 Mo) peuvent aller sur un disque externe.
9. **Que faire du contenu déjà créé** (rue, église, école, bois, île, 11 habitants) : les mettre en pause (je propose) ou les
   retirer de la scène principale pendant la tranche.
10. **Langue** : français seulement pour la tranche, anglais ensuite ?

## 7. Ce que j'ai fait / pas fait dans cette session
- Fait : branche `refonte-audit` (depuis `test-godot-4.8`), lancements du jeu à 5 endroits, relecture du code et des docs,
  ces deux documents, une planche de comparaison locale.
- Pas fait : aucune modification du jeu, aucun commit, aucun envoi en ligne, aucun achat de crédit.
