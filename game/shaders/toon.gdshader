// Cel-shading façon dessin animé 1980 (cellulo).
// - Aplats de couleur : une zone éclairée, une zone d'ombre, transition franche.
// - L'ombre est teintée (bleu-violet) au lieu d'être grise, comme sur les cellulos.
//
// IMPORTANT : sur le Mac Intel du projet, les lumières de Godot (mode Compatibilité)
// ne fonctionnent pas. Ce shader calcule donc lui-même la lumière du soleil,
// à partir de « direction_soleil » (réglage global du projet : Paramètres du projet
// > Globales des shaders). Changer cette valeur change le soleil pour tout le jeu.
shader_type spatial;
render_mode unshaded;

// Direction VERS le soleil, partagée par tous les objets (heure de la journée).
global uniform vec3 direction_soleil;
// Teinte générale de la lumière (blanc le jour, orangé au coucher, bleuté la nuit).
global uniform vec4 couleur_soleil;

// Couleur de l'objet (aplat principal).
uniform vec4 couleur : source_color = vec4(0.85, 0.55, 0.25, 1.0);
// Couleur multipliée dans la zone d'ombre (plus bas = plus sombre).
uniform vec4 teinte_ombre : source_color = vec4(0.62, 0.60, 0.78, 1.0);
// Où commence l'ombre (-1 à 1). 0 = moitié de l'objet. Plus haut = plus d'ombre.
uniform float seuil : hint_range(-1.0, 1.0) = 0.05;
// Douceur de la transition lumière/ombre (0 = coupure nette).
uniform float douceur : hint_range(0.0, 0.2) = 0.015;

void fragment() {
	// Normale de la surface dans le monde (et pas vue depuis la caméra).
	vec3 normale_monde = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndl = dot(normale_monde, normalize(direction_soleil));
	float eclaire = smoothstep(seuil - douceur, seuil + douceur, ndl);
	vec3 lumiere = mix(teinte_ombre.rgb, vec3(1.0), eclaire) * couleur_soleil.rgb;
	ALBEDO = couleur.rgb * lumiere;
}
