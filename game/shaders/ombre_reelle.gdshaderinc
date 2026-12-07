// Vraies ombres de Godot (rendu Forward+, 07/12/2026), sans perdre le style peint.
// Le shader calcule lui-même ses deux couleurs finales dans fragment() :
//   - couleur_soleil_finale : le point au soleil ;
//   - couleur_ombre_finale  : le même point dans une ombre portée (teinte lavande).
// Il met ALBEDO = 1, et light() choisit entre les deux selon l'ombre du soleil (ATTENUATION),
// calculée par Godot avec sa carte d'ombres : arbres, maison, palissade, personnages, tout projette.
// La lumière ambiante de l'environnement doit être noire (sinon tout serait délavé).
varying vec3 couleur_soleil_finale;
varying vec3 couleur_ombre_finale;

// (macro : une fonction ordinaire n'a pas le droit d'écrire dans un « varying »)
#define GARDER_COULEUR(k, c) if ((k) == 0) { couleur_soleil_finale = (c); } else { couleur_ombre_finale = (c); }

void light() {
	DIFFUSE_LIGHT += mix(couleur_ombre_finale, couleur_soleil_finale, ATTENUATION);
}
