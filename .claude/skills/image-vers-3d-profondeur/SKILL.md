---
name: image-vers-3d-profondeur
description: Construire un modèle 3D dans Blender (via Blender MCP) à partir d'une seule image de référence, en s'appuyant sur une carte de profondeur. À utiliser quand on demande de transformer une image, un dessin ou un concept en modèle 3D (objet, arme, accessoire, élément de décor) pour le jeu.
---

# Image → modèle 3D par la méthode de la carte de profondeur

Idée (vue chez Oddblock Studios) : une image seule ne dit pas l'épaisseur des formes.
On fournit donc à Claude **l'image d'origine + sa carte de profondeur en niveaux de gris**,
avec une légende explicite, pour qu'il déduise le relief avant de modéliser.

## Étapes

1. **Préparer la référence**
   - Image nette, objet centré, fond uni de préférence, vue de face.
   - La copier dans `references/<nom>/reference.png` du projet.

2. **Produire la carte de profondeur**
   - Lancer : `python .claude/skills/image-vers-3d-profondeur/depth_map.py references/<nom>/reference.png`
   - Le script écrit `reference_depth.png` à côté (modèle Depth Anything V2 Small, licence Apache-2.0).
   - Convention de ce script : **clair = proche de la caméra, foncé = loin**. Toujours rappeler cette convention avant d'interpréter l'image.

3. **Lire les deux images avant de toucher à Blender**
   - Décrire en quelques lignes : silhouette, parties en relief, parties creuses, symétries,
     épaisseur relative de chaque partie (ex. « la garde dépasse nettement de la lame »).
   - Estimer des proportions chiffrées (hauteur totale = 1, largeur, épaisseurs).
   - Écrire ce plan dans `references/<nom>/plan.md`.

4. **Modéliser via Blender MCP**
   - Sauvegarder le fichier .blend avant tout `execute_blender_code`.
   - Construire pièce par pièce (blocage simple d'abord, détails ensuite), en respectant le plan.
   - Matériaux : reprendre les couleurs de la référence ; rester low-poly si l'objet part dans Godot.

5. **Vérifier**
   - Faire un rendu de face avec le même cadrage que la référence, l'enregistrer dans `references/<nom>/rendu_vN.png`.
   - Confier la comparaison au sous-agent `critique-visuelle` (référence + carte de profondeur + rendu).
   - Corriger les points signalés, puis recommencer. Arrêter quand la note atteint 8/10 ou après 4 tours, et dire où l'on s'est arrêté.

6. **Exporter pour Godot**
   - Export glTF binaire (`.glb`), échelle appliquée, origine au bon endroit, dans le dossier d'assets du jeu.

## Règles
- Ne jamais inventer un détail absent de la référence sans le signaler.
- Si la carte de profondeur contredit l'image (reflets, ombres), faire confiance à la silhouette et le noter.
