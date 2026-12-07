// Lecture des ombres portées « peintes » (voir scripts/ombres_peintes.gd).
// La carte d'ombres est une image vue depuis le soleil : chaque pixel retient
// la hauteur (vers le soleil) de l'objet le plus haut à cet endroit.
// Un point est à l'ombre si quelque chose se trouve entre lui et le soleil.

global uniform sampler2D ombre_carte;
global uniform vec3 ombre_centre;
global uniform vec3 ombre_axe_x;
global uniform vec3 ombre_axe_y;
global uniform vec3 ombre_soleil;
global uniform float ombre_taille;
global uniform float ombre_active;

float _ombre_hauteur(ivec2 px) {
	vec2 c = texelFetch(ombre_carte, px, 0).rg;
	return (c.r + c.g / 255.0) * 400.0 - 200.0;
}

// Renvoie 0 (au soleil) à 1 (à l'ombre), avec des bords nets mais lissés.
float ombre_portee(vec3 p, float biais) {
	if (ombre_active < 0.5) {
		return 0.0;
	}
	vec3 d = p - ombre_centre;
	vec2 uv = vec2(dot(d, ombre_axe_x), dot(d, ombre_axe_y)) / ombre_taille + 0.5;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	float h = dot(p, ombre_soleil) + biais;
	vec2 taille = vec2(textureSize(ombre_carte, 0));
	vec2 st = uv * taille - 0.5;
	vec2 f = fract(st);
	ivec2 b = ivec2(floor(st));
	ivec2 maxi = ivec2(taille) - 1;
	float o00 = step(h, _ombre_hauteur(clamp(b, ivec2(0), maxi)));
	float o10 = step(h, _ombre_hauteur(clamp(b + ivec2(1, 0), ivec2(0), maxi)));
	float o01 = step(h, _ombre_hauteur(clamp(b + ivec2(0, 1), ivec2(0), maxi)));
	float o11 = step(h, _ombre_hauteur(clamp(b + ivec2(1, 1), ivec2(0), maxi)));
	float o = mix(mix(o00, o10, f.x), mix(o01, o11, f.x), f.y);
	// Bord net, comme une ombre peinte.
	return smoothstep(0.3, 0.7, o);
}

// Débogage : affiche directement la carte projetée (ombre_active = 2).
vec3 ombre_debogage(vec3 p) {
	vec3 d = p - ombre_centre;
	vec2 uv = vec2(dot(d, ombre_axe_x), dot(d, ombre_axe_y)) / ombre_taille + 0.5;
	vec2 taille = vec2(textureSize(ombre_carte, 0));
	return vec3(texelFetch(ombre_carte, ivec2(uv * taille), 0).rg, 0.0);
}
