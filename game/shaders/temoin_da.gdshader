// Scène témoin de la bible DA (P1) : ombrage net en deux tons avec de VRAIES lumières (Forward+).
// ALBEDO ne porte que le motif (1 = rien, <1 = ligne dessinée) ; la couleur vient de la palette (clair / ombre).
shader_type spatial;
render_mode specular_disabled;

uniform vec3 clair : source_color = vec3(0.9, 0.8, 0.5);
uniform vec3 ombre : source_color = vec3(0.6, 0.5, 0.4);
uniform float seuil : hint_range(-1.0, 1.0) = 0.08;   // 0 = moitié éclairée
uniform float douceur : hint_range(0.0, 0.2) = 0.015; // 0 = coupure nette
uniform float lignes_y = 0.0;      // planches horizontales : nombre de lignes par mètre (0 = aucune)
uniform float lignes_x = 0.0;      // planches verticales
uniform float epaisseur_ligne = 0.06;
uniform float force_ligne = 0.22;  // assombrissement des lignes
uniform float taches = 0.0;        // petites variations de gouache (0 à 1)

varying vec3 pos_monde;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float m = 1.0;
	if (lignes_y > 0.0) {
		float f = fract(pos_monde.y * lignes_y);
		m -= force_ligne * (1.0 - smoothstep(0.0, epaisseur_ligne, f));
	}
	if (lignes_x > 0.0) {
		float f = fract((pos_monde.x + pos_monde.z) * lignes_x);
		m -= force_ligne * (1.0 - smoothstep(0.0, epaisseur_ligne, f));
	}
	if (taches > 0.0) {
		m -= taches * 0.12 * bruit(pos_monde.xz * 2.3 + pos_monde.y * 3.1);
	}
	ALBEDO = vec3(m);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float vu = smoothstep(seuil - douceur, seuil + douceur, ndl) * ATTENUATION;
	// ALBEDO (le motif) est multiplié après par Godot ; LIGHT_COLOR / PI = énergie du soleil.
	DIFFUSE_LIGHT += mix(ombre, clair, vu) * LIGHT_COLOR / PI;
}
