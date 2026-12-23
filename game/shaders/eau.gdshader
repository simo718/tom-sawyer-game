// L'eau du Mississippi, peinte : bleu profond au loin, plus clair près de la rive,
// avec des reflets du ciel en traînées et des étincelles de soleil qui scintillent.
shader_type spatial;
render_mode unshaded;

#include "res://shaders/bruit.gdshaderinc"
#include "res://shaders/projection_peinte.gdshaderinc"

global uniform vec4 couleur_lointain;

uniform vec4 couleur_profonde : source_color = vec4(0.47, 0.73, 0.88, 1.0);
uniform vec4 couleur_rive : source_color = vec4(0.55, 0.80, 0.92, 1.0);
uniform vec4 couleur_reflet : source_color = vec4(0.78, 0.90, 0.97, 1.0);
// Ligne de la rive proche (z, en mètres) et largeur du dégradé.
uniform float z_rive = -48.0;
// L'anse au bout du chemin : même formule que rive(x) dans cour_polly.gd.
const float ANSE = 14.5;
uniform float largeur_rive = 10.0;

varying vec3 pos_monde;

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_monde.xz;
	float t = TIME;
	// Près de la rive : plus clair.
	float bord = z_rive + ANSE * smoothstep(12.7, 15.0, p.x) * (1.0 - smoothstep(21.5, 29.0, p.x));
	float rive = 1.0 - smoothstep(0.0, largeur_rive, bord - pos_monde.z);
	vec3 col = mix(couleur_profonde.rgb, couleur_rive.rgb, rive * 0.8);
	// Reflets en longues traînées horizontales qui ondulent doucement.
	float tr = fbm2(vec2(p.x * 0.05 + t * 0.02, p.y * 0.6));
	col = mix(col, couleur_reflet.rgb, smoothstep(0.55, 0.75, tr) * 0.45);
	// Étincelles de soleil : petites touches blanches qui clignotent.
	float e = bruit2(vec2(p.x * 1.6 - t * 0.6, p.y * 5.0 + t * 0.3));
	float e2 = bruit2(vec2(p.x * 2.3 + t * 0.4, p.y * 7.0));
	// Elles se serrent en une nappe de lumière au bout du chemin, et restent rares ailleurs (image de gameplay).
	vec3 vers = pos_monde - CAMERA_POSITION_WORLD;
	float ecart_nappe = (vers.x / max(-vers.z, 0.1) - 0.17) / 0.10;
	float nappe = exp(-ecart_nappe * ecart_nappe) * step(vers.z, 0.0);
	float etincelle = step(mix(1.08, 0.66, nappe), e * e2 * 1.7);
	col = mix(col, vec3(1.0), etincelle * 0.85);
	// Le lointain se fond dans le bleu pâle de l'horizon.
	float dist = length(pos_monde - CAMERA_POSITION_WORLD);
	col = mix(col, couleur_lointain.rgb, smoothstep(60.0, 260.0, dist) * 0.4);
	vec4 pp = projection_peinte(pos_monde);
	ALBEDO = mix(col, pp.rgb, pp.a);
}
