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
	// Au ras de la berge : eau vert sombre où se reflètent les arbres, en bandes brisées par les rides.
	float d_rive = bord - pos_monde.z;
	if (d_rive < 34.0) {
		float pres_bord = (1.0 - smoothstep(12.0, 34.0, d_rive)) * smoothstep(1.5, 6.0, length(pos_monde - CAMERA_POSITION_WORLD)) * (1.0 - smoothstep(9.0, 12.5, p.x) * (1.0 - smoothstep(24.0, 38.0, p.x)));
		float ride = (bruit2(vec2(p.x * 0.7 + t * 0.12, p.y * 3.2)) - 0.5) * 2.2;
		float arbres = smoothstep(0.40, 0.52, bruit2(vec2((p.x + ride) * 0.22, 3.0 + p.y * 0.02)) + (1.0 - d_rive / 34.0) * 0.22);
		col = mix(col, vec3(0.13, 0.31, 0.36), pres_bord * 0.80);
		col = mix(col, vec3(0.035, 0.115, 0.085), pres_bord * arbres * 0.72);
	}
	// L'île Jackson se reflète de la même façon (centre et rayons : quartier_fleuve.gd, ILE).
	vec2 qi = p - vec2(-58.0, -74.0);
	float d_ile = (length(qi / vec2(32.8, 10.5)) - 1.0) * mix(9.8, 24.0, clamp(abs(qi.x) / max(length(qi), 0.1), 0.0, 1.0));
	if (d_ile < 20.0) {
		float ombre = (1.0 - smoothstep(6.0, 20.0, d_ile)) * smoothstep(1.5, 6.0, length(pos_monde - CAMERA_POSITION_WORLD));
		float ride = (bruit2(vec2(p.x * 0.7 + t * 0.12, p.y * 3.2)) - 0.5) * 2.2;
		float arbres = smoothstep(0.36, 0.62, bruit2(vec2((p.x + ride) * 0.24, 9.0 + p.y * 0.02)) + (1.0 - d_ile / 20.0) * 0.16);
		col = mix(col, vec3(0.13, 0.33, 0.33), ombre * 0.85);
		col = mix(col, vec3(0.040, 0.135, 0.080), ombre * arbres * 0.95);
		col = mix(col, vec3(0.62, 0.74, 0.70), (1.0 - smoothstep(0.1, 0.45, d_ile + (bruit2(p * 1.3 + t * 0.15) - 0.5) * 0.5)) * 0.6);   // liseré au bord du sable
	}
	float calme = d_ile < 20.0 ? 1.0 - smoothstep(9.0, 20.0, d_ile) : 0.0;   // l'eau à l'abri de l'île : pas de longues traînées pâles
	// (Couleurs écrites en linéaire : dans un shader, vec3(0.3) s'affiche comme un gris à 58 %, pas 30 %.)
	float clair_reflet = d_rive < 34.0 ? 0.45 * (1.0 - 0.6 * (1.0 - smoothstep(12.0, 34.0, d_rive)) * (1.0 - smoothstep(9.0, 12.5, p.x) * (1.0 - smoothstep(24.0, 38.0, p.x)))) : 0.45;
	// Reflets en longues traînées horizontales qui ondulent doucement.
	float tr = fbm2(vec2(p.x * 0.05 + t * 0.02, p.y * 0.6));
	col = mix(col, couleur_reflet.rgb, smoothstep(0.55, 0.75, tr) * clair_reflet * (1.0 - 0.9 * calme));
	// Étincelles de soleil : petites touches blanches qui clignotent.
	float e = bruit2(vec2(p.x * 1.6 - t * 0.6, p.y * 5.0 + t * 0.3));
	float e2 = bruit2(vec2(p.x * 2.3 + t * 0.4, p.y * 7.0));
	// Elles se serrent en une nappe de lumière au bout du chemin, et restent rares ailleurs (image de gameplay).
	vec3 vers = pos_monde - CAMERA_POSITION_WORLD;
	float ecart_nappe = (vers.x / max(-vers.z, 0.1) - 0.17) / 0.10;
	float nappe = exp(-ecart_nappe * ecart_nappe) * step(vers.z, 0.0);
	// De près, une étincelle ferait une grosse tache blanche : elle devient un trait de ride plus fin et plus rare.
	float pres_cam = 1.0 - smoothstep(6.0, 22.0, length(vers));
	float etincelle = step(mix(1.08, 0.66, nappe) + pres_cam * 0.17, e * e2 * 1.7);
	col = mix(col, vec3(1.0), etincelle * mix(0.85, 0.5, pres_cam) * (1.0 - 0.7 * calme));
	// Le lointain se fond dans le bleu pâle de l'horizon.
	float dist = length(pos_monde - CAMERA_POSITION_WORLD);
	col = mix(col, couleur_lointain.rgb, smoothstep(60.0, 260.0, dist) * 0.4);
	vec4 pp = projection_peinte(pos_monde);
	ALBEDO = mix(col, pp.rgb, pp.a);
}
