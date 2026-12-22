// Fonctions de « bruit » : des valeurs pseudo-aléatoires qui varient en douceur.
// Elles servent à imiter les coups de pinceau des décors peints de la série,
// les nuages du ciel et les bosses du feuillage.

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float bruit3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i + vec3(0.0, 0.0, 0.0)), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Le même bruit, mais lu dans une petite image de hasard (textures/bruit.png, 256 x 256) : une seule lecture au lieu
// de quatre tirages calculés. Le décor en fait une quinzaine par pixel (22/12/2026).
global uniform sampler2D bruit_image : filter_linear, repeat_enable;

float bruit2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = x - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(bruit_image, (i + f + 0.5) / 256.0, 0.0).r;
}

// Plusieurs couches de bruit superposées (grosses taches + petits détails).
float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * bruit2(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v / 0.875;
}

// Bosses du feuillage : grosses touffes + petites feuilles (bord dentelé).
float bosses_feuillage(vec3 pm, float frequence) {
	return (bruit3(pm * frequence) - 0.5) + (bruit3(pm * frequence * 3.3 + 7.0) - 0.5) * 0.4;
}
