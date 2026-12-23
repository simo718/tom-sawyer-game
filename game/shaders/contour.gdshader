// Contour façon dessin animé (technique de la « coque inversée »).
// On redessine l'objet un peu gonflé, en n'affichant que l'arrière :
// il dépasse tout autour et forme un trait.
// À mettre en « Next Pass » (passe suivante) du matériau personnage ou décor.
//
// - Personnages : trait brun très foncé (l'encre des cellulos).
// - Décors : trait de la couleur de l'objet en plus sombre, comme dans les fonds peints.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

#include "res://shaders/bruit.gdshaderinc"
#include "res://shaders/projection_peinte.gdshaderinc"
// Faux = cet objet ne reçoit pas la peinture projetée (personnages, poils du chien).
uniform bool recevoir_projection = false;

global uniform vec4 couleur_lointain;

// Couleur du trait.
uniform vec4 couleur_contour : source_color = vec4(0.10, 0.07, 0.07, 1.0);
// Épaisseur du trait.
uniform float epaisseur : hint_range(0.0, 0.1) = 0.02;
// Si activé, le trait garde la même épaisseur à l'écran quelle que soit la distance.
uniform bool epaisseur_constante = true;
// Trait « à l'écran » (pixels, pour une image de 1080 de haut ; 0 = ancien trait gonflé en mètres).
// Méthode des jeux d'animation : épaisseur constante à l'écran, et traits intérieurs là où
// un bras passe devant le corps. Obligatoire pour les personnages animés : avec un squelette,
// Godot ne gonfle pas le maillage (VERTEX déplacé sans effet, constaté le 07/12/2026).
uniform float trait_ecran = 0.0;
uniform float recul_trait = 0.015;
// Mêmes bosses que le matériau décor (feuillage), pour que le trait suive la forme.
uniform float relief = 0.0;
uniform float frequence_relief = 1.6;
// Le trait se fond aussi dans le lointain.
uniform float force_brume : hint_range(0.0, 1.0) = 0.0;
uniform float brume_debut = 25.0;
uniform float brume_fin = 160.0;

varying float distance_camera;
varying vec3 pos_monde;

void vertex() {
	if (relief > 0.0) {
		vec3 pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += NORMAL * bosses_feuillage(pm, frequence_relief) * relief;
	}
	vec3 position_vue = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	distance_camera = length(position_vue);
	if (trait_ecran > 0.0) {
		// Le trait est repoussé de quelques cm derrière le corps : il reste sur la silhouette et là où
		// un bras passe devant le corps, mais ne gribouille plus les petits creux (yeux, mèches).
		vec4 p = PROJECTION_MATRIX * vec4(position_vue + normalize(position_vue) * recul_trait, 1.0);
		vec3 nv = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 o = (PROJECTION_MATRIX * vec4(nv, 0.0)).xy;
		o = o / max(length(o), 0.00001);
		// Un peu plus fin au loin (les petits personnages du fond ne deviennent pas des taches noires).
		float px = trait_ecran * VIEWPORT_SIZE.y / 1080.0 * clamp(5.0 / distance_camera, mix(0.68, 0.40, smoothstep(14.0, 21.0, distance_camera)), 1.0);
		p.xy += o * px * 2.0 / VIEWPORT_SIZE * p.w;
		POSITION = p;
		pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else {
		float e = epaisseur;
		if (epaisseur_constante) {
			// Le trait grossit avec la distance, donc reste constant à l'écran.
			e *= clamp(distance_camera * 0.15, 0.3, 4.0);
		}
		VERTEX += NORMAL * e;
		pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
}

void fragment() {
	float b = smoothstep(brume_debut, brume_fin, distance_camera) * force_brume;
	ALBEDO = mix(couleur_contour.rgb, couleur_lointain.rgb, b);
	if (recevoir_projection) {
		vec4 pp = projection_peinte(pos_monde);
		ALBEDO = mix(ALBEDO, pp.rgb, pp.a);
	}
}
