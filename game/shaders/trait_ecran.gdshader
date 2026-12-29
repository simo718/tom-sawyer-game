// Trait d'encre sur toute l'image (style des jeux d'animation, 07/12/2026).
// Un grand rectangle collé à la caméra relit, pour chaque pixel, la profondeur et l'orientation
// des surfaces (calculées par Godot pendant le rendu) : là où la profondeur saute (silhouette d'un
// piquet, d'un tronc, d'une branche) ou là où l'orientation change d'un coup (angle d'une maison,
// bord d'une planche), il pose un trait d'encre brun foncé, de la même épaisseur partout.
// Le trait s'efface au loin, là où commence la peinture projetée (qui a déjà ses propres traits).
// Profondeur seule (relire les orientations obligeait Godot à les calculer : beaucoup plus cher).
shader_type spatial;
// blend_mul : le trait assombrit la couleur de l'objet (herbe cernée de vert foncé, bois de brun), au lieu de poser du brun partout.
render_mode blend_mul, unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pas sur les personnages (ils ont leur propre trait ; personnage.gdshader écrit 2 dans le pochoir).
stencil_mode read, compare_not_equal, 2;

uniform sampler2D profondeur : hint_depth_texture, filter_nearest;

uniform vec4 couleur_encre : source_color = vec4(0.50, 0.43, 0.40, 1.0);
// Saut de profondeur (relatif) qui fait un trait de silhouette.
uniform float seuil_profondeur = 0.035;
// Cassure de pente (relative) qui fait un trait d'angle (coin de maison, bord de planche).
uniform float seuil_angle = 0.012;
uniform float force = 0.85;
// Le trait s'efface entre ces deux distances (mètres).
uniform float fondu_debut = 18.0;
uniform float fondu_fin = 32.0;
// Image calculée plus grand que l'écran (suréchantillonnage) : le trait s'élargit d'autant.
global uniform float epaisseur_trait_ecran;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Profondeur brute -> distance à la caméra (mètres) : seulement les deux lignes utiles de la matrice inverse.
float distance_vue(vec2 ndc, float z, vec4 lz, vec4 lw) {
	vec4 p = vec4(ndc, z, 1.0);
	return -dot(lz, p) / dot(lw, p);
}

void fragment() {
	mat4 ip = transpose(INV_PROJECTION_MATRIX);
	vec4 lz = ip[2];
	vec4 lw = ip[3];
	vec2 texel = 1.0 / VIEWPORT_SIZE;
	vec2 ndc = SCREEN_UV * 2.0 - 1.0;
	// Deux lectures « par 4 » au lieu de cinq lectures : le pixel et ses quatre voisins (trait de 1 pixel).
	float k = max(epaisseur_trait_ecran, 1.0);
	float zc, zd, zg, zb, zh;
	if (k > 1.001) {
		zc = textureLod(profondeur, SCREEN_UV, 0.0).r;
		zd = textureLod(profondeur, SCREEN_UV + vec2(k * texel.x, 0.0), 0.0).r;
		zg = textureLod(profondeur, SCREEN_UV - vec2(k * texel.x, 0.0), 0.0).r;
		zb = textureLod(profondeur, SCREEN_UV + vec2(0.0, k * texel.y), 0.0).r;
		zh = textureLod(profondeur, SCREEN_UV - vec2(0.0, k * texel.y), 0.0).r;
	} else {
		vec4 g1 = textureGather(profondeur, SCREEN_UV + 0.5 * texel);
		vec4 g2 = textureGather(profondeur, SCREEN_UV - 0.5 * texel);
		zc = g1.w; zd = g1.z; zg = g2.x; zb = g1.x; zh = g2.z;
	}
	float d = distance_vue(ndc, zc, lz, lw);
	// Ciel et lointain peint : rien.
	if (d > fondu_fin) {
		discard;
	}
	vec2 e = 2.0 * k * texel;  // un pixel de l'écran, en coordonnées -1..1
	float dd = distance_vue(ndc + vec2(e.x, 0.0), zd, lz, lw);
	float dg = distance_vue(ndc - vec2(e.x, 0.0), zg, lz, lw);
	float db = distance_vue(ndc + vec2(0.0, e.y), zb, lz, lw);
	float dh = distance_vue(ndc - vec2(0.0, e.y), zh, lz, lw);
	// Silhouette : le trait se pose juste autour de l'objet le plus proche (comme un contour dessiné).
	float saut = (d - min(min(dg, dd), min(dh, db))) / d;
	float trait = smoothstep(seuil_profondeur, seuil_profondeur * 1.6, saut);
	// Angle : la pente de la profondeur casse (creux ou bosse) sans grand saut.
	float casse = max(abs(dg + dd - 2.0 * d), abs(dh + db - 2.0 * d)) / d;
	trait = max(trait, smoothstep(seuil_angle, seuil_angle * 1.8, casse) * (1.0 - step(seuil_profondeur, abs(saut))));
	trait *= 1.0 - smoothstep(fondu_debut, fondu_fin, d);
	if (trait < 0.02) {
		discard;
	}
	ALBEDO = mix(vec3(1.0), couleur_encre.rgb, trait * force);
}
