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
uniform vec4 teinte_ombre : source_color = vec4(0.77, 0.73, 0.76, 1.0);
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
// Vrai : le fil du bois monte (poteaux, piquets) au lieu de courir à l'horizontale.
uniform bool fil_vertical = false;
// Touches de gouache à bord net (plus sombres et plus claires).
uniform float force_taches : hint_range(0.0, 0.5) = 0.06;

// --- Texture peinte (aquarelle CC0, dossier textures/) : on n'en garde que les VARIATIONS
//     (taches, lavis, grain du papier) ; la couleur reste celle choisie ci-dessus. ---
uniform sampler2D peinture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float force_peinture : hint_range(0.0, 1.5) = 0.0;
// Taille d'une répétition de la texture, en mètres.
uniform float echelle_peinture = 4.0;

// --- Bord irrégulier (chemin de terre) : au-delà de « bord_demi_largeur » (+ bruit) autour de
//     x = bord_centre, on peint de l'herbe : l'herbe grignote le bord du chemin. 0 = pas de bord. ---
uniform float bord_demi_largeur = 0.0;
uniform float bord_centre = 0.0;
// Vrai : la distance au centre et la demi-largeur viennent de UV2 (chemins courbes, Relief.route).
uniform bool bord_uv = false;
uniform vec4 couleur_bord : source_color = vec4(0.43, 0.63, 0.27, 1.0);

// --- Pelouse peinte : plaques de verts différents et touches de pinceau en brins (0 = non) ---
uniform float pelouse : hint_range(0.0, 1.0) = 0.0;

// --- Pied des murs et des troncs plus sombre (comme peint sur les fonds) ---
uniform float assombrir_pied : hint_range(0.0, 0.6) = 0.2;
uniform float hauteur_pied = 1.3;

// --- Motif dessiné : 0 = aucun, 1 = lignes horizontales (planches à clin, briques),
//     2 = lignes verticales (planches de palissade, porte), 3 = écorce, 4 = briques, 5 = pierres, 6 = feuilles (3, 5 et 6 : image « matiere ») ---
uniform sampler2D matiere : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform int motif = 0;
uniform float pas_motif = 0.2;
// Hauteur du premier joint : les lignes dessinées tombent sur les vraies planches du modèle.
uniform float phase_motif = 0.0;
// Bois peint patiné (motif 1) : chaque planche a sa teinte, la peinture s'écaille, le haut de la planche est dans l'ombre
// de celle du dessus. 0 = peinture neuve.
uniform float usure : hint_range(0.0, 1.0) = 0.0;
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

// Verts de la pelouse (image de gameplay : jamais un aplat). `v` = couleur de base ; loin, seules restent les grandes plaques.
vec3 herbe_peinte(vec2 p, vec3 v, float w) {
	float grand = bruit2(p * 0.13 + 3.0);
	float moyen = bruit2(p * 0.47 + 17.0 + grand);
	float plaque = grand * 0.55 + moyen * 0.45;
	vec3 c = v * mix(vec3(0.76, 0.86, 0.80), vec3(1.0), smoothstep(0.36, 0.47, plaque));
	c *= mix(vec3(1.0), vec3(1.10, 1.05, 0.96), smoothstep(0.60, 0.66, plaque));
	float net = clamp(1.3 - w * 9.0, 0.0, 1.0);
	if (net > 0.0) {
		// Brins : petites touches allongées, groupées en touffes.
		float touffe = smoothstep(0.50, 0.62, bruit2(p * 1.15 + 51.0));
		float brin = smoothstep(0.60, 0.68, bruit2(vec2(p.x * 13.0 + moyen * 5.0, p.y * 3.4)));
		float clair = smoothstep(0.70, 0.78, bruit2(vec2(p.x * 11.0 + 7.0, p.y * 3.0 + moyen * 3.0)));
		c *= 1.0 - brin * net * mix(0.07, 0.22, touffe);
		c *= 1.0 + clair * net * 0.10 * (1.0 - touffe);
	}
	// Hors de la cour de Polly (réglée sur l'image de gameplay) : vert plus doux et herbe en relief.
	// Chaque touffe a un côté au soleil et un côté à l'ombre.
	float ailleurs = smoothstep(16.0, 28.0, distance(p, vec2(13.0, 1.0)));
	if (ailleurs > 0.0) {
		vec3 d = c * mix(vec3(0.80, 0.80, 0.74), vec3(1.12, 1.02, 0.86), smoothstep(0.40, 0.62, bruit2(p * 0.21 + 9.0 + moyen * 0.5)));
		float net2 = clamp(1.4 - w * 5.0, 0.0, 1.0);
		if (net2 > 0.0) {
			vec2 q = p * 4.4 + moyen * 1.5;
			float relief_h = bruit2(q) - bruit2(q + vec2(0.30, -0.22));
			vec2 q2 = p * vec2(9.0, 6.0) + grand * 4.0;
			float fin = bruit2(q2) - bruit2(q2 + vec2(0.35, -0.30));
			d *= 1.0 + net2 * (smoothstep(0.04, 0.10, relief_h) * 0.17 - smoothstep(0.04, 0.11, -relief_h) * 0.18);
			d *= 1.0 + net2 * (smoothstep(0.05, 0.11, fin) * 0.16 - smoothstep(0.05, 0.12, -fin) * 0.18);
		}
		c = mix(c, d, ailleurs);
	}
	return c;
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

	// Taille d'un point de l'écran au sol (calculée hors des branches).
	float w_sol = fwidth(pos_monde.x) + fwidth(pos_monde.z);
	vec3 col;
	if (pelouse > 0.0) {
		col = herbe_peinte(pos_monde.xz, couleur.rgb, w_sol);
	} else {
		// Coups de pinceau : grandes taches étirées + petites traces.
		vec2 q = (fil_vertical && an.y < 0.6 ? p.yx : p) / taille_pinceau;
		float taches = fbm2(vec2(q.x * 0.7, q.y * 1.6));
		float traces = bruit2(q * vec2(2.4, 10.0));
		float variation = (taches - 0.5) * 2.0 + (traces - 0.5) * 0.6;
		col = couleur.rgb * (1.0 + variation * force_pinceau);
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
	}

	// Motif dessiné.
	float face_ombre = 0.0;   // écorce : les plaques creuses passent à l'ombre plus tôt (bord net, pas de dégradé)
	if (motif == 1 && (an.y < 0.6 || motif_partout)) {
		float rang_p = (pos_monde.y - phase_motif) / pas_motif;
		if (usure > 0.0 && an.y < 0.6) {
			float r_p = floor(rang_p);
			float h_p = hash2(vec2(r_p, 3.0));
			float bout = le_long / 3.4 + h_p * 5.0;
			float teinte_p = hash2(vec2(r_p, floor(bout)));
			col *= mix(1.0, mix(0.86, 1.10, teinte_p), usure);
			float net_p = clamp(1.3 - fwidth(rang_p) * 3.0, 0.0, 1.0);
			// Grain du bois, puis écailles : la planche grise réapparaît, surtout en bas des murs et au bord des planches.
			float grain = bruit2(vec2(le_long * 1.3 + h_p * 31.0, pos_monde.y * 34.0));
			col *= 1.0 - smoothstep(0.62, 0.74, grain) * 0.12 * usure * net_p;
			float ecaille = bruit2(vec2(le_long * 2.1 + h_p * 47.0, pos_monde.y * 16.0)) + (bruit2(vec2(le_long * 0.5, pos_monde.y * 0.6) + 9.0) - 0.5) * 0.5
				+ 0.10 * (1.0 - smoothstep(0.4, 1.8, pos_monde.y));
			vec3 bois = mix(vec3(0.36, 0.28, 0.21), couleur.rgb, 0.45) * mix(0.9, 1.08, grain);
			col = mix(col, bois, smoothstep(0.85, 0.90, ecaille) * usure * 0.7 * net_p);
			col *= 1.0 - smoothstep(0.70, 0.98, fract(rang_p)) * 0.20 * usure * net_p;
			col *= 1.0 - lignes(bout) * 0.35 * net_p * step(0.02, fwidth(bout) + 0.02);
		}
		col *= 1.0 - lignes(rang_p) * force_motif;
	} else if (motif == 2 && an.y < 0.6) {
		float rang_v = (le_long - phase_motif) / pas_motif;
		// Planches brutes (usure > 0) : chacune a sa teinte.
		col *= mix(1.0, mix(0.89, 1.09, hash2(vec2(floor(rang_v), 11.0))), usure);
		col *= 1.0 - lignes(rang_v) * force_motif;
	} else if (motif == 7) {
		// Bardeaux de toit : largeurs inégales, un ton par bardeau, joints courts.
		float rang = pos_monde.y / pas_motif;
		float h_r = hash2(vec2(floor(rang), 5.0));
		float bout = (an.x > an.z ? pos_monde.z : pos_monde.x) / (pas_motif * 1.35) + h_r * 9.0;
		bout += 0.32 * sin(bout * 2.7 + h_r * 40.0);
		float net_b = clamp(1.4 - fwidth(bout) * 2.2, 0.0, 1.0);
		float ton = hash2(vec2(floor(bout), floor(rang)));
		col *= mix(vec3(1.0), mix(vec3(0.78, 0.77, 0.79), vec3(1.20, 1.17, 1.10), ton), net_b * 0.9);
		col *= 1.0 - smoothstep(0.62, 1.0, fract(rang)) * 0.20 * net_b;
		col *= 1.0 - max(lignes(rang), lignes(bout)) * force_motif * net_b;
	} else if (motif == 4 && an.y < 0.6) {
		// Briques : rangs horizontaux et joints verticaux décalés d'un rang à l'autre.
		float rang = pos_monde.y / pas_motif;
		float joint = lignes(le_long / (pas_motif * 2.5) + 0.5 * mod(floor(rang), 2.0));
		// Chaque brique a son ton ; au loin les tons se fondent.
		float ton = fract(sin(dot(vec2(floor(rang), floor(le_long / (pas_motif * 2.5) + 0.5 * mod(floor(rang), 2.0))), vec2(12.9898, 78.233))) * 43758.5453);
		col *= mix(vec3(1.0), mix(vec3(0.80, 0.76, 0.76), vec3(1.16, 1.12, 1.04), ton), clamp(1.5 - fwidth(rang) * 2.0, 0.0, 1.0));
		col *= 1.0 - max(lignes(rang), joint) * force_motif;
	} else if (motif == 3) {
		// Écorce dessinée à la plume (outils/dessiner_matieres.py). On tourne autour du tronc avec l'angle de la normale.
		vec2 uv_e = vec2(atan(n.x, n.z) / 6.28318 * 3.0, -pos_monde.y / 2.4);
		float px_e = w_sol + fwidth(pos_monde.y);
		vec3 e = textureLod(matiere, uv_e, log2(max(px_e * 300.0, 1.0))).rgb;
		float pres = clamp(1.25 - px_e * 9.0, 0.0, 1.0);
		col *= mix(0.78, 1.17, e.g);
		col = mix(col, col * vec3(1.42, 1.36, 1.26), e.b * 0.55 * pres);
		col *= 1.0 - e.r * force_motif * pres;
		face_ombre = 0.22 + (0.5 - e.g) * 0.55 + e.r * 0.3;
	} else if (motif == 5) {
		// Pierres irrégulières et joints sombres (quai de la série).
		vec2 uv_p = vec2(p.x, -p.y) / pas_motif;
		vec3 e = texture(matiere, uv_p).rgb;
		vec3 teinte = mix(vec3(0.86, 0.87, 0.90), vec3(1.10, 1.06, 0.96), e.g) * mix(0.90, 1.08, fract(e.g * 7.0));
		col *= teinte * (1.0 + (e.b - 0.5) * (an.y > 0.93 ? 0.30 : 0.85));
		col = mix(col, couleur.rgb * vec3(0.50, 0.46, 0.44), (1.0 - e.r) * force_motif);
		// Au ras de l'eau : pierres mouillées, puis un liseré d'écume.
		if (pos_monde.y < 0.5) {
			float vague = bruit2(pos_monde.xz * vec2(1.7, 0.6)) * 0.16 + bruit2(pos_monde.xz * 5.0) * 0.05;
			col *= mix(vec3(0.62, 0.63, 0.68), vec3(1.0), smoothstep(0.0, 0.03, pos_monde.y - 0.18 - vague));
			col = mix(vec3(0.90, 0.95, 0.96), col, smoothstep(0.0, 0.012, pos_monde.y - 0.035 - vague * 0.45));
		}
	} else if (motif == 6) {
		// Coeur des feuillages : des feuilles peintes, pas une boule lisse.
		vec2 e = texture(matiere, p / pas_motif).rg;
		col *= mix(0.45, 2.1, e.r) * (1.0 - e.g * force_motif);
	}

	if (bord_demi_largeur > 0.0) {
		float ecart = bord_uv ? abs(UV2.x) : abs(pos_monde.x - bord_centre);
		float limite = (bord_uv ? UV2.y + 0.2 : bord_demi_largeur) - 0.15 + (fbm2(vec2(pos_monde.z * 0.9, pos_monde.x * 0.3)) - 0.5) * 0.9
			+ (bruit2(vec2(pos_monde.z * 6.0, pos_monde.x)) - 0.5) * 0.18;
		// Terre craquelée : fines crevasses brunes, interrompues, et taches plus sombres (image de gameplay).
		vec2 pc = pos_monde.xz;
		float onde = bruit2(pc * 2.3);
		float fente = abs(bruit2(pc * 1.25 + onde * 0.5) - 0.5);
		float large_px = fwidth(fente);
		float zone = bruit2(pc * 0.55 + 40.0);
		float fissure = (1.0 - smoothstep(0.006, 0.014 + large_px, fente)) * smoothstep(0.64, 0.74, zone * 0.6 + onde * 0.4) * clamp(1.4 - large_px * 22.0, 0.0, 1.0);
		col *= 1.0 - (bord_uv && UV2.y > 2.6 ? 0.06 : 0.26) * fissure;
		col *= mix(vec3(1.0), vec3(0.90, 0.85, 0.78), smoothstep(0.42, 0.72, onde * 0.45 + zone * 0.55));
		// Deux ornières brunes, qui s'effacent par endroits.
		float orniere = abs(ecart / max(bord_uv ? UV2.y : bord_demi_largeur, 0.1) - 0.42 - (zone - 0.5) * 0.25);
		col *= mix(vec3(1.0), vec3(0.84, 0.78, 0.70), (bord_uv && UV2.y > 2.6 ? 0.0 : 1.0) * (1.0 - smoothstep(0.07, 0.17, orniere)) * smoothstep(0.30, 0.55, bruit2(pc * 0.8 + 70.0)));
		// Chemins du village : les deux ornières sont creusées et continues.
		if (bord_uv && UV2.y < 2.6 && UV2.y > 1.2) {
			float creux = abs(abs(UV2.x + (bruit2(pc * 0.10 + 5.0) - 0.5) * 0.25) - UV2.y * 0.42);
			col *= mix(vec3(1.0), vec3(0.84, 0.77, 0.68), (1.0 - smoothstep(0.05, 0.20 + w_sol, creux)) * smoothstep(0.25, 0.5, bruit2(pc * 0.6 + 21.0)));
			col *= 1.0 + 0.08 * (1.0 - smoothstep(0.03, 0.08, abs(creux - 0.23)));
		}
		// Grande rue (plus de 5 m) : traces de roues continues, une sombre et son bourrelet clair de chaque côté.
		if (bord_uv && UV2.y > 2.6) {
			float derive = 0.45 * sin(pc.x * 0.071) + 0.18 * sin(pc.x * 0.19 + 1.0);
			for (int k = 0; k < 2; k++) {
				float ra = abs(pos_monde.z - 13.0 - derive * (k == 0 ? 1.0 : -0.6) + (k == 0 ? 0.35 : -0.5));
				float trace = abs(ra - 0.74) + (bruit2(pc * 3.1 + float(k) * 9.0) - 0.5) * 0.05;
				float force_t = smoothstep(0.25, 0.5, bruit2(vec2(pc.x * 0.23, float(k) * 5.0 + 1.0)));
				col *= mix(vec3(1.0), vec3(0.88, 0.83, 0.76), (1.0 - smoothstep(0.05, 0.12, trace)) * force_t);
				col *= 1.0 + 0.07 * (1.0 - smoothstep(0.02, 0.05, abs(trace - 0.13))) * force_t;
			}
		}
		// Cailloux peints : une petite pierre claire et son ombre, une case sur trois.
		if (w_sol < 0.035) {
			vec2 cs = pc * 2.6;
			vec2 ci = floor(cs);
			float hc = hash2(ci);
			if (hc > 0.78) {
				vec2 centre = vec2(0.3) + 0.4 * vec2(hash2(ci + 7.0), hash2(ci + 13.0));
				vec2 dc = (fract(cs) - centre) * vec2(1.0, 1.35);
				float rc = mix(0.035, 0.11, hash2(ci + 21.0) * hash2(ci + 2.0));
				float bc = 0.012 + w_sol;
				col *= 1.0 - 0.30 * (1.0 - smoothstep(rc, rc + bc * 2.0, length(dc - vec2(-0.025, 0.03))));
				col = mix(col, col * mix(1.03, 1.12, hc) + 0.01, 1.0 - smoothstep(rc - bc, rc + bc, length(dc)));
			}
		}
		// Bord : l'herbe rase gagne peu à peu sur la terre, par taches, au lieu d'une ligne découpée.
		float melange = (ecart - limite) * 1.1 + (onde - 0.5) * 0.55 + (bruit2(pc * 9.0) - 0.5) * 0.45 + (bruit2(pc * 23.0) - 0.5) * 0.30;
		if (melange > -0.30) {
			vec3 h = herbe_peinte(pc, couleur_bord.rgb, w_sol);
			vec3 pele = mix(col, h, 0.55);   // terre où l'herbe commence à pousser
			col = mix(col, pele, smoothstep(-0.30, -0.18, melange));
			col = mix(col, h, smoothstep(0.02, 0.12, melange));
		}
	}

	// Le bas des surfaces verticales est plus sombre (terre, herbe, humidité).
	float pied = 1.0 - smoothstep(0.0, hauteur_pied, pos_monde.y);
	col *= 1.0 - pied * assombrir_pied * (1.0 - an.y);

	// Deux couleurs : au soleil et dans une ombre portée. Tout ce qui ne dépend pas de l'ombre
	// (bruit, brume, peinture projetée) n'est calculé qu'une fois (07/12/2026 : ~2 fois moins de calcul).
	// Lumière du soleil, ombre lavande.
	float ndl = dot(n, normalize(direction_soleil)) - face_ombre;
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
