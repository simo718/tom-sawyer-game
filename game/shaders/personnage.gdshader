// Personnages façon cellulo de la série (1980).
// Dans la série, les personnages sont peints en APLATS : une seule couleur par zone,
// presque sans ombre, entourés d'un trait brun foncé. On garde juste une ombre
// très légère pour que le volume se lise en 3D (réglable avec « teinte_ombre » :
// blanc = pas d'ombre du tout).
//
// Le contour est ajouté par le matériau « contour » en passe suivante.
shader_type spatial;
// Marque les personnages dans le pochoir : le trait d'encre du décor (trait_ecran.gdshader) les évite.
stencil_mode write, compare_always, 2;

#include "res://shaders/ombre_portee.gdshaderinc"
#include "res://shaders/ombre_reelle.gdshaderinc"

global uniform vec3 direction_soleil;
global uniform vec4 couleur_soleil;

// Couleur de l'aplat.
uniform vec4 couleur : source_color = vec4(1.0);
// Vrai : la couleur vient des sommets (personnage regroupé en un seul objet, voir fusion.gd).
uniform bool couleur_sommets = false;
// Vrai : la couleur vient d'une texture peinte (personnages faits par IA, voir docs/05-personnages-3d.md).
uniform bool utiliser_texture = false;
uniform sampler2D texture_couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Couleur multipliée dans la zone d'ombre. Proche du blanc = ombre discrète.
uniform vec4 teinte_ombre : source_color = vec4(0.90, 0.85, 0.82, 1.0);
// Où commence l'ombre (-1 à 1). Plus bas = moins d'ombre.
uniform float seuil : hint_range(-1.0, 1.0) = -0.5;
// 0 = normales du modèle telles quelles, 1 = forme de cylindre parfaitement lisse.
uniform float arrondi : hint_range(0.0, 1.0) = 0.65;
// Style « jeu d'animation » (inspiré des jeux anime de Bandai Namco, 07/12/2026) :
// liseré de lumière sur le bord du corps tourné vers le soleil (0 = aucun).
uniform float force_liseret : hint_range(0.0, 1.0) = 0.0;
uniform vec4 couleur_liseret : source_color = vec4(1.0, 0.96, 0.84, 1.0);
// Lumière de personnage (comme dans les jeux d'animation) : l'ombrage vient d'en haut à droite
// de la caméra plutôt que du soleil. Sinon, de dos (soleil vers le fleuve), Tom serait tout à l'ombre ;
// sur l'image cible, son dos est éclairé avec l'ombre sur le côté gauche. Les ombres portées restent celles du soleil.
uniform bool lumiere_personnage = false;
const vec3 LUMIERE_VUE = vec3(0.62, 0.55, 0.56);

varying vec3 pos_monde;

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 normale_monde = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Les modèles sculptés ont de petites bosses : avec un ombrage en aplats, elles font
	// des plaques irrégulières. On arrondit donc la normale vers celle d'un cylindre
	// vertical centré sur la pièce : la limite d'ombre devient une belle courbe nette,
	// comme sur un cellulo.
	vec3 axe_normale = pos_monde - vec3(NODE_POSITION_WORLD.x, pos_monde.y, NODE_POSITION_WORLD.z);
	if (length(axe_normale) > 0.001) {
		normale_monde = normalize(mix(normale_monde, normalize(axe_normale), arrondi));
	}
	vec3 lumiere = lumiere_personnage ? normalize((INV_VIEW_MATRIX * vec4(LUMIERE_VUE, 0.0)).xyz)
		: normalize(direction_soleil);
	float ndl = dot(normale_monde, lumiere);
	float eclaire = step(seuil, ndl);
	// Quand Tom passe dans l'ombre d'une maison ou d'un arbre, il s'assombrit aussi.
	// On regarde l'ombre sur l'axe de la pièce (tête, buste, bras...) et pas point par point :
	// sinon les taches de soleil du feuillage font des plaques sales sur le visage.
	vec3 axe = vec3(NODE_POSITION_WORLD.x, pos_monde.y, NODE_POSITION_WORLD.z);
	float ombre_peinte = ombre_portee(axe, 0.25);
	vec3 base = couleur_sommets ? COLOR.rgb : couleur.rgb;
	if (utiliser_texture) {
		base = texture(texture_couleur, UV).rgb * couleur.rgb;
	}
	// Liseré : bord de la silhouette (normale presque perpendiculaire au regard), côté soleil.
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float liseret = smoothstep(0.62, 0.7, bord) * smoothstep(0.05, 0.35, ndl) * force_liseret;
	for (int k = 0; k < 2; k++) {
		float e = eclaire * (1.0 - max(ombre_peinte, float(k)));
		vec3 c = base * mix(teinte_ombre.rgb, vec3(1.0), eclaire);
		// Dans l'ombre d'un arbre : assombri plus doucement (sinon taches sales, image cible : couleurs franches).
		c *= mix(mix(teinte_ombre.rgb, vec3(1.0), 0.45), vec3(1.0), 1.0 - max(ombre_peinte, float(k)));
		// Le liseré éclaircit la couleur au lieu de la remplacer : sinon il virait au gris sur un chapeau ou des cheveux sombres.
		c = mix(c, min(base * 1.35, vec3(1.0)) * couleur_liseret.rgb, liseret * e);
		GARDER_COULEUR(k, c * couleur_soleil.rgb)
	}
	ALBEDO = vec3(1.0);
	// L'ombre du soleil est cherchée 60 cm devant le corps, côté soleil : le personnage reçoit l'ombre des arbres et
	// des maisons, mais plus la sienne (elle faisait une trame sale sur la chemise et le visage, et rosissait le chien).
	LIGHT_VERTEX += normalize((VIEW_MATRIX * vec4(direction_soleil, 0.0)).xyz) * 0.6;
}
