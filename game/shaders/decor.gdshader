// Décors « peints à la main », comme les fonds de Taizaburō Abe dans la série.
// Ce qui rend l'effet peinture :
// - des coups de pinceau : la couleur varie un peu, en taches étirées ;
// - des ombres bleu-lavande (et pas grises) sur les faces à l'ombre ;
// - des motifs dessinés : planches à clin des maisons, planches verticales des palissades ;
// - le lointain qui se fond dans la couleur bleutée de l'horizon ;
// - pour le feuillage : des bosses et une ombre irrégulière, en « paquets » de feuilles.
//
// La couleur (soleil, ombre lavande) est calculée ici ; la vraie lumière de Godot ne sert qu'à dire
// où tombent les ombres portées (voir ombre_reelle.gdshaderinc).
shader_type spatial;

#include "res://shaders/bruit.gdshaderinc"
#include "res://shaders/ombre_portee.gdshaderinc"
#include "res://shaders/ombre_reelle.gdshaderinc"
#include "res://shaders/projection_peinte.gdshaderinc"
// Faux = cet objet ne reçoit pas la peinture projetée (personnages, poils du chien).
uniform bool recevoir_projection = true;

global uniform vec3 direction_soleil;
global uniform vec4 couleur_soleil;
global uniform vec4 couleur_lointain;

// --- Couleur et lumière ---
uniform vec4 couleur : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 teinte_ombre : source_color = vec4(0.66, 0.66, 0.88, 1.0);
// Reflet sur le dessus (feuillage éclairé, herbe) : couleur et force.
uniform vec4 couleur_reflet : source_color = vec4(1.0, 1.0, 0.85, 1.0);
uniform float force_reflet : hint_range(0.0, 1.0) = 0.0;
uniform float seuil : hint_range(-1.0, 1.0) = 0.0;
// Douceur de la limite ombre/lumière (les décors sont plus doux que les personnages).
uniform float douceur : hint_range(0.0, 0.5) = 0.08;
// Rend la limite d'ombre irrégulière (paquets de feuilles).
uniform float ombre_irreguliere : hint_range(0.0, 1.5) = 0.0;
// Force des ombres portées reçues (1 = pleine ; moins pour le bois peint en blanc, qui reste lumineux).
uniform float force_ombre_portee : hint_range(0.0, 1.0) = 1.0;

// --- Coups de pinceau ---
uniform float force_pinceau : hint_range(0.0, 0.5) = 0.08;
uniform float taille_pinceau = 1.0;
// Touches de gouache à bord net (plus sombres et plus claires).
uniform float force_taches : hint_range(0.0, 0.5) = 0.06;

// --- Texture peinte (aquarelle CC0, dossier textures/) : on n'en garde que les VARIATIONS
//     (taches, lavis, grain du papier) ; la couleur reste celle choisie ci-dessus. ---
uniform sampler2D peinture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float force_peinture : hint_range(0.0, 1.5) = 0.0;
// Taille d'une répétition de la texture, en mètres.
uniform float echelle_peinture = 4.0;

// --- Bord irrégulier (chemin de terre) : au-delà de « bord_demi_largeur » (+ bruit) autour de
//     x = bord_centre, on peint de l'herbe : l'herbe grignote le bord du chemin. 0 = pas de bord. ---
uniform float bord_demi_largeur = 0.0;
uniform float bord_centre = 0.0;
uniform vec4 couleur_bord : source_color = vec4(0.43, 0.63, 0.27, 1.0);

// --- Pied des murs et des troncs plus sombre (comme peint sur les fonds) ---
uniform float assombrir_pied : hint_range(0.0, 0.6) = 0.2;
uniform float hauteur_pied = 1.3;

// --- Motif dessiné : 0 = aucun, 1 = lignes horizontales (planches à clin, briques),
//     2 = lignes verticales (planches de palissade, porte), 3 = écorce (crevasses qui ondulent) ---
uniform int motif = 0;
uniform float pas_motif = 0.2;
uniform float force_motif : hint_range(0.0, 1.0) = 0.35;
// Vrai : le motif s'applique aussi aux surfaces penchées (rangs de bardeaux sur un toit).
uniform bool motif_partout = false;

// --- Bosses (feuillage) ---
uniform float relief = 0.0;
uniform float frequence_relief = 1.6;

// --- Lointain bleuté ---
uniform float force_brume : hint_range(0.0, 1.0) = 0.55;
uniform float brume_debut = 25.0;
uniform float brume_fin = 160.0;

varying vec3 pos_monde;
varying vec3 normale_monde;

void vertex() {
	vec3 pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (relief > 0.0) {
		VERTEX += NORMAL * bosses_feuillage(pm, frequence_relief) * relief;
		pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	pos_monde = pm;
	normale_monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Trait fin qui se répète tous les « 1 » de la coordonnée c (anti-crénelé).
float lignes(float c) {
	float f = fract(c);
	float w = fwidth(c);
	float t = 1.0 - smoothstep(0.0, max(w * 1.5, 0.08), f);
	// Les lignes s'effacent au loin, quand elles deviennent trop serrées.
	return t * clamp(1.5 - w * 2.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(normale_monde);
	vec3 an = abs(n);

	// On « peint » sur le plan qui fait face à la surface.
	vec2 p;
	float le_long;
	if (an.y > 0.6) {
		p = pos_monde.xz;
		le_long = pos_monde.x;
	} else if (an.x > an.z) {
		p = pos_monde.zy;
		le_long = pos_monde.z;
	} else {
		p = pos_monde.xy;
		le_long = pos_monde.x;
	}

	// Coups de pinceau : grandes taches étirées + petites traces.
	vec2 q = p / taille_pinceau;
	float taches = fbm2(vec2(q.x * 0.7, q.y * 1.6));
	float traces = bruit2(q * vec2(2.4, 10.0));
	float variation = (taches - 0.5) * 2.0 + (traces - 0.5) * 0.6;
	vec3 col = couleur.rgb * (1.0 + variation * force_pinceau);
	// Touches nettes, comme posées au pinceau.
	float sombre = smoothstep(0.76, 0.79, bruit2(q * vec2(1.2, 6.0) + 5.0));
	float claire = smoothstep(0.78, 0.81, bruit2(q * vec2(1.5, 7.0) + 13.0));
	col *= 1.0 - sombre * force_taches + claire * force_taches * 0.8;

	// Lavis d'aquarelle : rapport entre la texture et sa couleur moyenne
	// (la plus petite version de l'image = sa moyenne).
	if (force_peinture > 0.0) {
		vec3 t = texture(peinture, p / echelle_peinture).rgb;
		vec3 moyenne = textureLod(peinture, vec2(0.5), 12.0).rgb;
		vec3 rapport = clamp(t / max(moyenne, vec3(0.02)), vec3(0.4), vec3(1.8));
		col *= mix(vec3(1.0), rapport, force_peinture);
	}

	// Motif dessiné.
	if (motif == 1 && (an.y < 0.6 || motif_partout)) {
		col *= 1.0 - lignes(pos_monde.y / pas_motif) * force_motif;
	} else if (motif == 2 && an.y < 0.6) {
		col *= 1.0 - lignes(le_long / pas_motif) * force_motif;
	} else if (motif == 3) {
		// Écorce : longues crevasses à la plume, qui ondulent et s'interrompent (image de gameplay).
		// On tourne autour du tronc avec l'angle de la normale : pas de rayures droites « velours côtelé ».
		float tour = atan(n.x, n.z) / pas_motif;
		float onde = (bruit2(vec2(tour * 0.7, pos_monde.y * 1.1)) - 0.5) * 1.6;
		float crete = abs(bruit2(vec2(tour + onde, pos_monde.y * 0.55)) - 0.5);
		float w = fwidth(crete);
		float coupe = smoothstep(0.42, 0.62, bruit2(vec2(tour * 0.8 + 9.0, pos_monde.y * 1.3)));
		float crevasse = (1.0 - smoothstep(0.012, 0.03 + w * 1.5, crete)) * coupe * clamp(1.3 - w * 5.0, 0.0, 1.0);
		// Plaques d'écorce : deux bruns voisins, bord net.
		float plaque = smoothstep(0.50, 0.54, bruit2(vec2(tour * 0.9 + onde, pos_monde.y * 0.8) + 31.0));
		col *= mix(0.90, 1.08, plaque) * (1.0 - crevasse * force_motif);
	}

	if (bord_demi_largeur > 0.0) {
		float ecart = abs(pos_monde.x - bord_centre);
		float limite = bord_demi_largeur - 0.15 + (fbm2(vec2(pos_monde.z * 0.9, pos_monde.x * 0.3)) - 0.5) * 0.9
			+ (bruit2(vec2(pos_monde.z * 6.0, pos_monde.x)) - 0.5) * 0.18;
		// Terre craquelée : fines crevasses brunes, interrompues, et taches plus sombres (image de gameplay).
		vec2 pc = pos_monde.xz;
		float onde = bruit2(pc * 2.3);
		float fente = abs(bruit2(pc * 1.25 + onde * 0.5) - 0.5);
		float large_px = fwidth(fente);
		float zone = bruit2(pc * 0.55 + 40.0);
		float fissure = (1.0 - smoothstep(0.006, 0.014 + large_px, fente)) * smoothstep(0.58, 0.68, zone * 0.6 + onde * 0.4) * clamp(1.4 - large_px * 22.0, 0.0, 1.0);
		col *= 1.0 - 0.38 * fissure;
		col *= mix(vec3(1.0), vec3(0.90, 0.85, 0.78), smoothstep(0.42, 0.72, onde * 0.45 + zone * 0.55));
		// Bord : l'herbe rase gagne peu à peu sur la terre, par taches, au lieu d'une ligne découpée.
		float melange = (ecart - limite) * 1.1 + (onde - 0.5) * 0.55 + (bruit2(pc * 9.0) - 0.5) * 0.45;
		vec3 h = couleur_bord.rgb * (1.0 + (fbm2(pc * 0.6) - 0.5) * 0.25);
		vec3 pele = mix(col, h, 0.55);   // terre où l'herbe commence à pousser
		col = mix(col, pele, smoothstep(-0.30, -0.18, melange));
		col = mix(col, h, smoothstep(0.02, 0.12, melange));
	}

	// Le bas des surfaces verticales est plus sombre (terre, herbe, humidité).
	float pied = 1.0 - smoothstep(0.0, hauteur_pied, pos_monde.y);
	col *= 1.0 - pied * assombrir_pied * (1.0 - an.y);

	// Deux couleurs : au soleil et dans une ombre portée. Tout ce qui ne dépend pas de l'ombre
	// (bruit, brume, peinture projetée) n'est calculé qu'une fois (07/12/2026 : ~2 fois moins de calcul).
	// Lumière du soleil, ombre lavande.
	float ndl = dot(n, normalize(direction_soleil));
	if (ombre_irreguliere > 0.0) {
		ndl += (bruit3(pos_monde * 1.3) - 0.5) * ombre_irreguliere;
	}
	float l_soleil = smoothstep(seuil - douceur, seuil + douceur, ndl);
	// Ombres portées « peintes » (ancien système ; 0 avec les vraies ombres).
	if (ombre_active > 0.5) {
		l_soleil *= 1.0 - ombre_portee(pos_monde + n * 0.06, 0.12) * force_ombre_portee;
	}
	// Dans une ombre portée : même teinte lavande que les faces à l'ombre.
	float l_ombre = l_soleil * (1.0 - force_ombre_portee);
	float reflet = smoothstep(0.35, 0.9, n.y) * force_reflet;
	vec3 c_soleil = mix(col, couleur_reflet.rgb, reflet * l_soleil) * mix(teinte_ombre.rgb, vec3(1.0), l_soleil);
	vec3 c_ombre = mix(col, couleur_reflet.rgb, reflet * l_ombre) * mix(teinte_ombre.rgb, vec3(1.0), l_ombre);
	// Le lointain se fond dans l'horizon.
	float d = length(pos_monde - CAMERA_POSITION_WORLD);
	float b = smoothstep(brume_debut, brume_fin, d) * force_brume;
	c_soleil = mix(c_soleil * couleur_soleil.rgb, couleur_lointain.rgb, b);
	c_ombre = mix(c_ombre * couleur_soleil.rgb, couleur_lointain.rgb, b);
	if (recevoir_projection) {
		vec4 pp = projection_peinte(pos_monde);
		c_soleil = mix(c_soleil, pp.rgb, pp.a);
		c_ombre = mix(c_ombre, pp.rgb, pp.a);
	}
	couleur_soleil_finale = c_soleil;
	couleur_ombre_finale = c_ombre;
	ALBEDO = vec3(1.0);
	LIGHT_VERTEX += NORMAL * 0.05;  // évite la trame d'ombre sur les murs et les volets
	if (ombre_active > 1.5) {
		couleur_soleil_finale = ombre_debogage(pos_monde);
		couleur_ombre_finale = couleur_soleil_finale;
	}
}
