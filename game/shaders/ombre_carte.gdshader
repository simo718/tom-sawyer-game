// Sert uniquement à fabriquer la carte d'ombres (vue depuis le soleil).
// Écrit la hauteur de chaque objet, mesurée vers le soleil, sur deux canaux
// (rouge = grossier, vert = fin) pour être précis au demi-centimètre près.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/bruit.gdshaderinc"

global uniform vec3 ombre_soleil;

// Mêmes bosses que le matériau décor (feuillage).
uniform float relief = 0.0;
uniform float frequence_relief = 1.6;

varying float hauteur;
varying vec3 pos_monde;

void vertex() {
	vec3 pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (relief > 0.0) {
		VERTEX += NORMAL * bosses_feuillage(pm, frequence_relief) * relief;
		pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	hauteur = dot(pm, ombre_soleil);
	pos_monde = pm;
}

void fragment() {
	// Le feuillage laisse passer des taches de soleil : ombre « tachetée » sur le chemin.
	// Le motif des trous est le même tout le long d'un rayon de soleil (on écrase la position
	// sur un plan face au soleil) : les trous de toutes les couches de feuillage s'alignent.
	vec3 q = pos_monde - ombre_soleil * dot(pos_monde, ombre_soleil);
	if (relief > 0.5 && bruit3(q * 1.5) + bruit3(q * 4.2) * 0.55 > 0.52) {
		discard;
	}
	float v = clamp((hauteur + 200.0) / 400.0, 0.0, 1.0);
	float grossier = floor(v * 255.0) / 255.0;
	float fin = fract(v * 255.0);
	ALBEDO = vec3(grossier, fin, 0.0);
}
