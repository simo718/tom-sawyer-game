// COPIE de trait_ecran.gdshader pour la scène témoin (P1/P2) : épaisseur réglable (`largeur`), sans pochoir.
// Trait d'encre sur toute l'image (style des jeux d'animation, 07/12/2026).
// Un grand rectangle collé à la caméra relit, pour chaque pixel, la profondeur et l'orientation
// des surfaces (calculées par Godot pendant le rendu) : là où la profondeur saute (silhouette d'un
// piquet, d'un tronc, d'une branche) ou là où l'orientation change d'un coup (angle d'une maison,
// bord d'une planche), il pose un trait d'encre brun foncé, de la même épaisseur partout.
// Le trait s'efface au loin, là où commence la peinture projetée (qui a déjà ses propres traits).
// Profondeur seule (relire les orientations obligeait Godot à les calculer : beaucoup plus cher).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pas sur les personnages (ils ont leur propre trait ; personnage.gdshader écrit 2 dans le pochoir).

uniform sampler2D profondeur : hint_depth_texture, filter_nearest;

uniform vec4 couleur_encre : source_color = vec4(0.17, 0.11, 0.08, 1.0);
// Saut de profondeur (relatif) qui fait un trait de silhouette.
uniform float seuil_profondeur = 0.035;
// Cassure de pente (relative) qui fait un trait d'angle (coin de maison, bord de planche).
uniform float seuil_angle = 0.012;
uniform float force = 0.85;
// Épaisseur du trait en pixels (à la définition d'écran actuelle).
uniform float largeur = 2.0;
// Le trait s'efface entre ces deux distances (mètres).
uniform float fondu_debut = 18.0;
uniform float fondu_fin = 32.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_vue(vec2 ndc, float z, vec4 lz, vec4 lw) {
	vec4 p = vec4(ndc, z, 1.0);
	return -dot(lz, p) / dot(lw, p);
}

float lire(vec2 uv, vec4 lz, vec4 lw) {
	return distance_vue(uv * 2.0 - 1.0, texture(profondeur, uv).x, lz, lw);
}

void fragment() {
	mat4 ip = transpose(INV_PROJECTION_MATRIX);
	vec4 lz = ip[2];
	vec4 lw = ip[3];
	vec2 texel = largeur / VIEWPORT_SIZE;
	float d = lire(SCREEN_UV, lz, lw);
	if (d > fondu_fin) {
		discard;
	}
	float dd = lire(SCREEN_UV + vec2(texel.x, 0.0), lz, lw);
	float dg = lire(SCREEN_UV - vec2(texel.x, 0.0), lz, lw);
	float db = lire(SCREEN_UV + vec2(0.0, texel.y), lz, lw);
	float dh = lire(SCREEN_UV - vec2(0.0, texel.y), lz, lw);
	float saut = (d - min(min(dg, dd), min(dh, db))) / d;
	float trait = smoothstep(seuil_profondeur, seuil_profondeur * 1.6, saut);
	float casse = max(abs(dg + dd - 2.0 * d), abs(dh + db - 2.0 * d)) / d;
	trait = max(trait, smoothstep(seuil_angle, seuil_angle * 1.8, casse) * (1.0 - step(seuil_profondeur, abs(saut))));
	trait *= 1.0 - smoothstep(fondu_debut, fondu_fin, d);
	if (trait < 0.02) {
		discard;
	}
	ALBEDO = couleur_encre.rgb;
	ALPHA = trait * force;
}
