# Contributing / Contribuer

Be kind: see the [code of conduct](CODE_OF_CONDUCT.md). Next steps: [roadmap](docs/06-feuille-de-route.md). / Soyez bienveillants : [code de conduite](CODE_OF_CONDUCT.md), [feuille de route](docs/06-feuille-de-route.md).

Thank you for wanting to help! / Merci de vouloir aider !

## English

1. **Say hello first**: open an issue (or comment on an existing one), or drop by our
   [Discord](https://discord.gg/KAG2pttuvv) (`#développement`), to say what you'd like to work on.
   This avoids two people doing the same thing.
2. **Fork** the repository, work on a branch, then open a **pull request** with a short description
   and, for anything visual, a before/after screenshot.
3. **The target image rules**: `references/concept/gameplay-imagine.jpg` (scene and HUD) and
   `references/concept/charadesign-imagine.jpg` (Tom, Huck, the dog) are the reference for the look.
   Visual changes are judged by putting a capture of the game next to that image.
4. **Keep it running at 30 fps or more** on modest hardware. Please give your GPU and the fps you measured
   (`--capture=file.png --images=N` prints the frame time; see `CLAUDE.md`).
5. **No images or audio ripped from the anime** (or any copyrighted source). Original work, CC0, or properly licensed only;
   say where each asset comes from in your pull request.
6. Code and comments are in French so far. You may write in English; the project owner reads both
   (with a little help).

Your work will be credited in [CREDITS.md](CREDITS.md), the biggest contributors by name with what they did.

By contributing, you agree that your code is released under the MIT licence and your other work
(models, images, sounds, texts) under CC BY-NC-SA 4.0, like the rest of the project.

## Français

1. **Commencez par un ticket** (*issue*) ou passez sur notre [Discord](https://discord.gg/KAG2pttuvv)
   (`#développement`) pour dire sur quoi vous voulez travailler.
2. **Forkez** le dépôt, travaillez sur une branche, puis ouvrez une **pull request** avec une courte description
   et, si c'est visuel, une capture avant / après.
3. **L'image cible fait foi** : `references/concept/gameplay-imagine.jpg` et `references/concept/charadesign-imagine.jpg`.
4. **Jamais sous 30 images/s** sur une machine modeste : indiquez votre carte graphique et la vitesse mesurée.
5. **Aucune image ni aucun son tiré de l'animé** : uniquement du travail original, du CC0 ou sous licence compatible ;
   indiquez la provenance de chaque fichier.

Votre travail sera cité dans [CREDITS.md](CREDITS.md), les plus gros contributeurs nommément avec leur apport.

En contribuant, vous acceptez que votre code soit publié sous licence MIT et le reste (modèles, images, sons, textes)
sous CC BY-NC-SA 4.0.

## Ideas to start with / Idées pour commencer

- Clean up or remake a character model (faces are blurry) — see `docs/05-personnages-3d.md` for the current pipeline.
- Make the `gl_compatibility` renderer look like Forward+ (it is too pale).
- Remodel Aunt Polly's house by hand from `references/concept/maison-*.png`.
- Add the village street, the school, Jackson Island, the cave.
- Music and ambient sounds (river, birds, steamboat).
- An English translation of the dialogue and the HUD.
