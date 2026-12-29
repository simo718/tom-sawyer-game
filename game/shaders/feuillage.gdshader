// Végétation dessinée comme sur l'image de gameplay.
// Chaque « carte » est un petit carré plat toujours tourné vers la caméra,
// sur lequel on dessine (sans image, par calcul) :
//   forme 0 : un paquet de feuilles (petites feuilles pointues lues dans une image, dessous dans l'ombre) ;
//   forme 1 : une touffe d'herbe haute (brins pointus, reste debout) ;
//   forme 2 : une petite fleur à cinq pétales ;
//   forme 3 : un gros nuage (cumulus) peint dans le ciel.
// Données rangées sur les sommets :
//   VERTEX = centre de la carte (pied de la touffe pour l'herbe),
//   UV2 = coin (-1 ou 1), COLOR.r = graine (hasard), COLOR.g = nuance, COLOR.b = taille / 4.
shader_type spatial;
render_mode cull_disabled;
// PAS de stencil_mode ici : Godot ne trie plus la profondeur d'avance pour ces matériaux (29 -> 62 ms par image, 22/12/2026).

#include "res://shaders/bruit.gdshaderinc"
#include "res://shaders/ombre_portee.gdshaderinc"
#include "res://shaders/ombre_reelle.gdshaderinc"
#include "res://shaders/projection_peinte.gdshaderinc"
// Faux = cet objet ne reçoit pas la peinture projetée (personnages, poils du chien).
uniform bool recevoir_projection = true;

global uniform vec3 direction_soleil;
global uniform vec4 couleur_soleil;
global uniform vec4 couleur_lointain;

uniform int forme = 0;
uniform vec4 couleur_lumiere : source_color = vec4(0.47, 0.69, 0.28, 1.0);
uniform vec4 couleur_ombre : source_color = vec4(0.19, 0.38, 0.21, 1.0);
uniform vec4 couleur_reflet : source_color = vec4(0.76, 0.86, 0.42, 1.0);
uniform vec4 couleur_trait : source_color = vec4(0.09, 0.20, 0.11, 1.0);
uniform vec4 couleur_coeur : source_color = vec4(0.98, 0.78, 0.22, 1.0);
// Hauteur d'une touffe d'herbe par rapport à sa largeur.
uniform float elancement = 0.9;
// Multiplie la taille rangée sur les sommets (les nuages font des dizaines de mètres).
uniform float echelle_taille = 1.0;
uniform float force_brume : hint_range(0.0, 1.0) = 0.55;
uniform float brume_debut = 25.0;
uniform float brume_fin = 160.0;
// Le trait s'efface au loin (sinon les arbres lointains deviennent tout noirs).
uniform float trait_fin_distance = 45.0;

// Paquets de feuilles (forme 0) dessinés d'avance par outils/dessiner_feuilles.py.
// rangee_feuilles : 0 = petites feuilles (arbres), 1 = moyennes (buissons), 2 = grandes (plantes basses).
uniform sampler2D feuilles_forme : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D feuilles_encre : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int rangee_feuilles = 0;

varying vec3 pos_monde;
varying vec3 normale_monde;
varying vec2 coin;
varying float graine;
varying float nuance;

void vertex() {
	graine = COLOR.r;
	nuance = COLOR.g;
	float taille = COLOR.b * 4.0 * echelle_taille;
	coin = UV2;
	// Une carte collée à la caméra rétrécit jusqu'à disparaître : un buisson ne cache plus Tom (avant : trame de points).
	if (forme != 3) {
		taille *= smoothstep(1.1, 2.3, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD));
	}
	normale_monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (forme == 1) {
		// Touffe d'herbe : tourne seulement autour de l'axe vertical, le pied reste au sol.
		vec3 pied = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 droite = INV_VIEW_MATRIX[0].xyz;
		droite = normalize(vec3(droite.x, 0.0, droite.z) + vec3(0.0001));
		vec3 p = pied + droite * coin.x * taille * 0.5 + vec3(0.0, (coin.y * 0.5 + 0.5) * taille * elancement, 0.0);
		pos_monde = p;
		// On déplace VERTEX (et pas POSITION) : la passe d'ombre du soleil le voit alors bien.
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	} else {
		// Paquet de feuilles ou fleur : toujours face à la caméra.
		// (Écrire POSITION directement faussait la passe d'ombre : tout le décor passait à l'ombre.)
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz
			+ (INV_VIEW_MATRIX[0].xyz * coin.x + INV_VIEW_MATRIX[1].xyz * coin.y) * taille;
		pos_monde = p;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	}
}

vec3 brume(vec3 col, float d) {
	return mix(col, couleur_lointain.rgb, smoothstep(brume_debut, brume_fin, d) * force_brume);
}

float effacer_trait(float d) {
	return 1.0 - smoothstep(trait_fin_distance * 0.5, trait_fin_distance, d);
}

void fragment() {
	vec3 col;
	float dist = length(pos_monde - CAMERA_POSITION_WORLD);
	vec3 soleil = normalize(direction_soleil);
	vec4 pp = recevoir_projection ? projection_peinte(pos_monde) : vec4(0.0);

	// --- Paquet de feuilles (forme 0) : de vraies petites feuilles pointues, qui se recouvrent.
	// Calculé une seule fois ; la boucle plus bas n'en tire que les deux couleurs (soleil / ombre portée).
	float f_ndl = 0.0;      // lumière reçue par la feuille
	float f_encre = 0.0;    // trait d'encre
	float f_fond = 0.0;     // creux sombre entre les feuilles
	float f_nerf = 0.0;     // bord et nervure des feuilles
	float f_hasard = 0.5;   // nuance propre à la feuille
	if (forme == 0) {
		// Le dessin est déjà fait (outils/dessiner_feuilles.py) : 4 paquets différents, retournés une fois sur deux.
		float tirage = floor(graine * 7.999);
		float miroir = tirage >= 4.0 ? -1.0 : 1.0;
		vec2 uv = vec2(mod(tirage, 4.0) + coin.x * miroir * 0.5 + 0.5, float(rangee_feuilles) + 0.5 - coin.y * 0.5) / vec2(4.0, 3.0);
		vec4 forme_f = texture(feuilles_forme, uv);
		if (forme_f.a < 0.5) {
			discard;
		}
		vec3 traits = texture(feuilles_encre, uv).rgb;
		vec2 centre_f = (forme_f.rg * 2.0 - 1.0) * vec2(miroir, 1.0);
		float hasard = forme_f.b;
		// Le détail des feuilles s'efface quand elles deviennent plus petites que quelques pixels.
		float px = fwidth(coin.x) * (4.5 - float(rangee_feuilles));
		float detail = 1.0 - smoothstep(0.12, 0.40, px);
		f_fond = traits.b * detail;
		f_hasard = mix(0.5, hasard, detail);
		vec3 n = normalize(normale_monde + (INV_VIEW_MATRIX[0].xyz * centre_f.x + INV_VIEW_MATRIX[1].xyz * centre_f.y) * 0.8);
		f_ndl = dot(n, soleil) + (nuance - 0.5) * 0.3 + (hasard - 0.5) * 0.55 * detail
			- 0.45 * smoothstep(0.05, -0.75, centre_f.y);
		f_nerf = traits.g * detail;
		// Trait d'encre : franc sur la silhouette de l'arbre, léger à l'intérieur (sinon « choux-fleurs »).
		vec3 regard = normalize(CAMERA_POSITION_WORLD - pos_monde);
		float silhouette = 1.0 - smoothstep(0.05, 0.6, dot(normalize(normale_monde), regard));
		f_encre = traits.r * mix(0.22, 0.9, silhouette) * effacer_trait(dist);
	}

	for (int k = 0; k < 2; k++) {
		float ombre_k = float(k);
		if (forme == 1) {
			// --- Touffe d'herbe : une dizaine de brins fins de hauteurs différentes ---
			float v = coin.y * 0.5 + 0.5;  // 0 = pied, 1 = haut
			// La touffe s'ouvre en éventail : les brins partent du pied et se courbent vers l'extérieur.
			// Chaque touffe a son allure : peu de brins larges ou beaucoup de fins, haute ou rase, penchée d'un côté.
			float g1 = fract(graine * 7.13);
			float g2 = fract(graine * 23.7);
			float g3 = fract(graine * 61.3);
			float ouverture = mix(0.30, 0.62, g2);
			float cx = coin.x - (g3 - 0.5) * 0.75 * v * v;
			float eventail = ouverture + (1.0 - ouverture) * v * v;
			float x = cx / eventail * mix(2.6, 6.0, g1 * g1) + graine * 17.0;
			float id = floor(x);
			float f = fract(x);
			float haut = mix(0.22, 1.0, hash2(vec2(id, 7.0))) * mix(0.62, 1.0, g2) * (1.0 - 0.75 * cx * cx) * step(abs(cx), eventail);
			float bord = haut * (1.0 - pow(abs(f * 2.0 - 1.0), 1.8));
			float dedans = bord - v;
			if (dedans < 0.0) {
				discard;
			}
			float l = 1.0 - max(ombre_portee(pos_monde + vec3(0.0, 0.05, 0.0), 0.08), ombre_k);
			col = mix(couleur_ombre.rgb, couleur_lumiere.rgb, smoothstep(0.0, 0.6, v) * mix(0.45, 1.0, l));
			col = mix(col, couleur_reflet.rgb, smoothstep(0.55, 0.95, v / max(haut, 0.01)) * l * 0.7);
			col *= 1.0 + (nuance - 0.5) * 0.2;
			float w = fwidth(v) * 1.3;
			float trait = (1.0 - smoothstep(w * 0.5, w, dedans)) * step(0.12, v) * effacer_trait(dist);
			col = mix(col, couleur_trait.rgb, trait * 0.85);
		} else if (forme == 3) {
			// --- Cumulus : une grappe de boules, dessous presque plat ---
			vec2 p = coin;
			float s = graine * 50.0;
			float dedans = -1.0;
			float haut_boule = 0.0;
			for (int i = 0; i < 7; i++) {
				float fi = float(i);
				float k = fi / 6.0;
				// Tout reste dans la carte (|p| < 0.95), sinon le nuage serait coupé net.
				vec2 c = vec2(-0.5 + 1.0 * k + (hash2(vec2(fi, s)) - 0.5) * 0.08,
					-0.2 + 0.32 * sin(3.14159 * k) * mix(0.6, 1.0, hash2(vec2(s, fi))));
				float r = mix(0.17, 0.28, hash2(vec2(fi + 3.0, s))) * mix(0.75, 1.15, sin(3.14159 * k));
				float d = r - length(p - c);
				if (d > dedans) {
					haut_boule = (p.y - c.y) / r;  // -1 (bas de la boule) à 1 (haut)
				}
				// Union « douce » : les boules se fondent les unes dans les autres (nuage moelleux).
				float k_lisse = 0.08;
				float h = clamp(0.5 + 0.5 * (d - dedans) / k_lisse, 0.0, 1.0);
				dedans = mix(dedans, d, h) + k_lisse * h * (1.0 - h);
			}
			dedans = min(dedans, p.y + 0.32);  // dessous plat
			if (dedans < 0.0) {
				discard;
			}
			// Chaque boule : haut blanc éclairé, bas gris-bleu ; le dessous du nuage plus sombre.
			float lumiere = smoothstep(-0.85, -0.2, haut_boule) * smoothstep(-0.31, -0.16, p.y);
			col = mix(couleur_ombre.rgb, couleur_lumiere.rgb, lumiere);
			col = mix(col, couleur_reflet.rgb, smoothstep(0.3, 0.9, haut_boule) * 0.6);
		} else if (forme == 2) {
			// --- Fleur : cinq pétales et un coeur jaune ---
			vec2 p = coin;
			float r = length(p);
			float a = atan(p.y, p.x) + graine * 6.28;
			float rayon = 0.55 + 0.4 * abs(cos(a * 2.5));
			if (r > rayon) {
				discard;
			}
			col = couleur_lumiere.rgb * (1.0 + (nuance - 0.5) * 0.15);
			col = mix(col, couleur_coeur.rgb, 1.0 - smoothstep(0.22, 0.3, r));
			col *= mix(0.75, 1.0, 1.0 - max(ombre_portee(pos_monde + vec3(0.0, 0.05, 0.0), 0.05), ombre_k));
			float w = fwidth(r) * 1.2;
			col = mix(col, couleur_trait.rgb, (1.0 - smoothstep(w * 0.5, w, rayon - r)) * 0.7 * effacer_trait(dist));
		} else {
			// --- Paquet de feuilles (préparé avant la boucle) ---
			float l = smoothstep(-0.06, 0.06, f_ndl);
			l *= 1.0 - max(ombre_portee(pos_monde + normale_monde * 0.35, 0.35), ombre_k);
			col = mix(couleur_ombre.rgb, couleur_lumiere.rgb, l);
			col *= 1.0 + (nuance - 0.5) * 0.16;
			// Dans l'ombre aussi, deux verts : les feuilles du dessus restent un peu plus claires.
			col *= 1.0 + (1.0 - l) * (0.28 * smoothstep(0.1, 0.5, f_ndl) + (f_hasard - 0.5) * 0.55);
			col = mix(col, couleur_reflet.rgb, smoothstep(0.55, 0.75, f_ndl) * l * 0.7);
			col = mix(col, couleur_ombre.rgb * 0.72, f_fond);
			col = mix(col, couleur_trait.rgb, max(f_encre, f_nerf * 0.30));
		}
		col = brume(col, dist) * couleur_soleil.rgb;
		GARDER_COULEUR(k, mix(col, pp.rgb, pp.a))
	}
	ALBEDO = vec3(1.0);
}
