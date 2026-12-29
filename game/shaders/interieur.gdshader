// L'intérieur de la maison de Tom, peint comme un décor de l'animé (29/12/2026).
// Rien n'est éclairé par Godot (unshaded) : toute la lumière est peinte ici.
//  - matières dessinées en coordonnées du monde : planches, papiers peints, lames, carreaux, bois, tissus, briques ;
//  - coins et bas des murs assombris (pièces), ombres de contact sous les meubles (boîtes) ;
//  - taches de soleil des fenêtres, avec leur croisillon, et halos chauds des lampes.
// Le trait d'encre d'écran du jeu (trait_ecran.gdshader) donne les contours.
shader_type spatial;
render_mode unshaded, shadows_disabled;

global uniform sampler2D bruit_image;

uniform vec3 couleur : source_color = vec3(0.6, 0.6, 0.6);
uniform vec3 couleur2 : source_color = vec3(0.3, 0.3, 0.3);
// 0 uni, 1 planches verticales, 2 rayures, 3 lames de plancher, 4 carreaux, 5 papier à feuilles,
// 6 ciel peint (fenêtre), 7 bois, 8 briques, 9 tissu à plis, 10 tapis
uniform int motif = 0;
uniform float pas = 0.2;
// 0 : décor (reçoit les ombres de contact) ; 1 : meuble ou objet (ombrage en volume).
uniform int genre = 0;
uniform float brillance : hint_range(0.0, 1.0) = 0.0;
uniform vec3 origine = vec3(600.0, 0.0, 0.0);

// Pièces (boîtes locales) : pour assombrir les coins.
uniform vec4 salles_min[16];
uniform vec4 salles_max[16];
uniform int nb_salles = 0;
// Meubles posés au sol : ombres de contact.
uniform vec4 boites_min[96];
uniform vec4 boites_max[96];
uniform int nb_boites = 0;
// Fenêtres : centre (w = demi-largeur), normale vers l'intérieur (w = force du soleil), et la pièce éclairée.
uniform vec4 fen_c[24];
uniform vec4 fen_n[24];
uniform vec4 fen_salle_min[24];
uniform vec4 fen_salle_max[24];
uniform int nb_fen = 0;
// Lampes : position (w = portée), couleur (w = force).
uniform vec4 lampes[8];
uniform vec4 lampes_c[8];
uniform int nb_lampes = 0;

// Pièces montrées : boîte locale au sol (min.w libre, max.w = clarté : 1 la pièce de Tom, moins pour les voisines).
// Ce qui n'est dans aucune n'est pas dessiné. nb_zones = 0 : toute la maison (vues de contrôle).
uniform vec4 zone_min[12];
uniform vec4 zone_max[12];
uniform int nb_zones = 0;

varying vec3 vp;
varying vec3 vn;

void vertex() {
	vp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	vn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float bruit(vec2 uv) {
	return texture(bruit_image, uv).r;
}

float hasard(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

// Ligne fine à bord adouci, épaisseur e (mètres), centrée sur d = 0.
float ligne(float d, float e) {
	float l = max(fwidth(d), 0.001);
	return 1.0 - smoothstep(e - l, e + l, abs(d));
}

float ellipse(vec2 q, vec2 c, float angle, vec2 r) {
	vec2 d = q - c;
	float cs = cos(angle), sn = sin(angle);
	d = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
	return 1.0 - smoothstep(0.85, 1.15, length(d / r));
}

void fragment() {
	vec3 p = vp;
	vec3 n = normalize(vn);
	if (!FRONT_FACING) {
		n = -n;
	}
	// Rien à moins de 1,2 m de la caméra.
	if (distance(p + origine, CAMERA_POSITION_WORLD) < 1.2) {
		discard;
	}
	float montre = 1.0;
	if (nb_zones > 0) {
		montre = 0.0;
		vec3 q = p + n * 0.03;
		for (int i = 0; i < nb_zones; i++) {
			if (all(greaterThan(q.xz, zone_min[i].xz - 0.012)) && all(lessThan(q.xz, zone_max[i].xz + 0.012))) {
				montre = max(montre, zone_max[i].w);
			}
		}
		if (montre == 0.0) {
			discard;
		}
	}
	vec3 a = abs(n);
	bool dessus = a.y > max(a.x, a.z);
	vec2 uv = dessus ? p.xz : (a.x > a.z ? vec2(p.z, p.y) : vec2(p.x, p.y));
	vec3 col = couleur;
	float peint = 1.0;  // variations de la gouache (multiplie la couleur)

	if (motif == 1) {  // planches verticales
		float w = pas;
		float x = uv.x + (bruit(vec2(uv.y * 0.35, uv.x * 0.1)) - 0.5) * 0.012;
		float i = floor(x / w);
		float h = hasard(vec2(i, 3.0));
		peint *= 0.90 + 0.2 * h;
		peint *= 0.9 + 0.2 * bruit(vec2(uv.x * 2.6 + h, uv.y * 0.22));
		float d = (fract(x / w)) * w;
		float joint = max(ligne(d, 0.006), ligne(d - w, 0.006));
		col = mix(col, col * 0.6, joint);
		col = mix(col, col * 1.35 + 0.01, ligne(d - 0.018, 0.005) * 0.6);
	} else if (motif == 2) {  // papier à rayures
		float x = uv.x + (bruit(uv * 0.6) - 0.5) * 0.006;
		float t = fract(x / pas);
		float large = smoothstep(0.02, 0.05, t) - smoothstep(0.28, 0.31, t);
		col = mix(col, couleur2, large);
		float fil = ligne((t - 0.55) * pas, 0.005) + ligne((t - 0.88) * pas, 0.005);
		col = mix(col, couleur2 * 0.9, clamp(fil, 0.0, 1.0));
		col = mix(col, col * 1.25, ligne((t - 0.215) * pas, 0.004) * 0.6);
		peint *= 0.93 + 0.14 * bruit(vec2(uv.x * 1.4, uv.y * 0.5));
	} else if (motif == 3) {  // lames de plancher, le long de z
		float w = pas;
		float x = p.x + (bruit(vec2(p.z * 0.2, p.x * 0.1)) - 0.5) * 0.01;
		float i = floor(x / w);
		float dec = hasard(vec2(i, 1.0)) * 1.7;
		float s = floor((p.z + dec) / 1.7);
		float h = hasard(vec2(i, s));
		peint *= 0.95 + 0.10 * h;
		peint *= 0.95 + 0.10 * bruit(vec2(p.x * 3.2 + h, p.z * 0.28));
		float d = fract(x / w) * w;
		col = mix(col, col * 0.6, max(ligne(d, 0.004), ligne(d - w, 0.004)));
		float bout = fract((p.z + dec) / 1.7) * 1.7;
		col = mix(col, col * 0.6, ligne(bout, 0.004));
		col = mix(col, col * 1.3, ligne(d - 0.016, 0.004) * 0.5);
	} else if (motif == 4) {  // carreaux (nappe, rideaux)
		vec2 t = fract((uv + vec2(bruit(uv), bruit(uv.yx)) * 0.006) / pas);
		float lx = step(t.x, 0.22);
		float ly = step(t.y, 0.22);
		col = mix(col, couleur2, (lx + ly) * 0.42);
		float fil = max(ligne((t.x - 0.62) * pas, 0.003), ligne((t.y - 0.62) * pas, 0.003));
		col = mix(col, couleur2 * 1.15, fil * 0.8);
		peint *= 0.93 + 0.14 * bruit(uv * 1.3);
	} else if (motif == 5) {  // papier à feuilles
		vec2 c = vec2(pas, pas * 1.25);
		float colonne = floor(uv.x / c.x);
		vec2 q = vec2(uv.x, uv.y + mod(colonne, 2.0) * c.y * 0.5);
		q = (fract(q / c) - 0.5) * c;
		float m = ellipse(q, vec2(-0.022, 0.004), 0.75, vec2(0.022, 0.009));
		m = max(m, ellipse(q, vec2(0.022, 0.004), -0.75, vec2(0.022, 0.009)));
		m = max(m, ellipse(q, vec2(0.0, 0.028), 1.5708, vec2(0.022, 0.009)));
		m = max(m, ligne(q.x, 0.003) * step(-0.035, q.y) * step(q.y, 0.012));
		m = max(m, ellipse(q, vec2(0.0, -0.06), 0.0, vec2(0.008)));
		col = mix(col, couleur2, m * 0.9);
		float t = fract(uv.x / c.x);
		col = mix(col, couleur2, ligne((t - 0.02) * c.x, 0.003) * 0.55);
		peint *= 0.94 + 0.12 * bruit(vec2(uv.x * 0.9, uv.y * 0.4));
	} else if (motif == 6) {  // ciel peint derrière la fenêtre
		float h = p.y - pas;  // pas = hauteur de l'horizon
		float x = (a.x > a.z ? p.z : p.x);
		// Lavis clair : ciel crème vers bleu pâle, deux masses rondes et floues de feuillage.
		vec3 ciel = mix(pow(vec3(250.0, 242.0, 206.0) / 255.0, vec3(2.2)), pow(vec3(190.0, 222.0, 236.0) / 255.0, vec3(2.2)), smoothstep(0.1, 1.2, h));
		vec2 bords = vec2(0.14, 0.30);  // devant, derrière
		for (int k = 0; k < 2; k++) {
			float l = k == 0 ? 0.42 : 0.56;
			float dec = 0.5 * float(k);
			for (float v = -1.0; v <= 1.0; v += 1.0) {
				float i0 = floor(x / l + dec) + v;
				float cx = (i0 + 0.5 - dec) * l;
				float r = l * (0.62 + 0.2 * hasard(vec2(i0, 5.0 + float(k))));
				float base = (k == 0 ? -0.04 : 0.12) + 0.14 * hasard(vec2(i0, 11.0 + float(k)));
				bords[k] = max(bords[k], base + sqrt(max(r * r - (x - cx) * (x - cx), 0.0)));
			}
		}
		ciel = mix(ciel, pow(vec3(204.0, 222.0, 150.0) / 255.0, vec3(2.2)), 1.0 - smoothstep(bords.y - 0.045, bords.y + 0.045, h));
		float feuillage = 1.0 - smoothstep(bords.x - 0.045, bords.x + 0.045, h);
		vec3 vert = pow(vec3(170.0, 204.0, 110.0) / 255.0, vec3(2.2));
		ALBEDO = mix(ciel, vert, feuillage);
		col = ALBEDO;
	} else if (motif == 7) {  // bois verni
		vec2 q = dessus ? vec2(uv.x * 0.45, uv.y * 4.0) : vec2(uv.x * 4.0, uv.y * 0.45);
		float g = bruit(q) * 0.7 + bruit(q * 2.3 + 0.17) * 0.3;
		peint *= 0.80 + 0.40 * g;
		col = mix(col, col * 0.62, ligne(fract(g * 7.0) - 0.5, 0.08) * 0.55);
	} else if (motif == 8) {  // briques
		float rang = floor(uv.y / 0.085);
		float x = uv.x + mod(rang, 2.0) * 0.11;
		float h = hasard(vec2(floor(x / 0.22), rang));
		peint *= 0.8 + 0.4 * h;
		float joint = max(ligne(fract(uv.y / 0.085) * 0.085, 0.008), ligne(fract(x / 0.22) * 0.22, 0.008));
		col = mix(col, couleur2, joint);
		peint *= 0.88 + 0.24 * bruit(uv * 3.0);
	} else if (motif == 9) {  // tissu, plis peints
		float g = bruit(uv * 0.9);
		float pli = sin((uv.x * 1.0 + uv.y * 0.35) * 17.0 + g * 9.0);
		peint *= 1.0 + 0.09 * smoothstep(0.2, 1.0, pli) - 0.11 * smoothstep(0.55, 1.0, -pli);
		peint *= 0.92 + 0.16 * bruit(uv * 2.1);
	} else if (motif == 10) {  // tapis tissé
		peint *= 0.85 + 0.3 * bruit(uv * 4.0);
		float l = max(ligne(fract(uv.x / 0.09) - 0.5, 0.08), ligne(fract(uv.y / 0.09) - 0.5, 0.08));
		col = mix(col, couleur2, l * 0.22);
	} else {
		peint *= 0.98 + 0.04 * bruit(uv * 0.55);
	}

	// Gouache : grandes taches et grain fin.
	if (motif != 6) {
		peint *= 0.95 + 0.10 * bruit(uv * 0.19 + vec2(p.y * 0.07, 0.4));
		col *= peint;
	}

	// ----- Lumière peinte -----
	if (motif != 6) {
		vec3 ombre = vec3(0.40, 0.31, 0.50);
		// Pièces : coins, pieds de murs, hauts de murs.
		float ao = 0.0;
		bool dans = false;
		for (int i = 0; i < nb_salles; i++) {
			vec3 mn = salles_min[i].xyz;
			vec3 mx = salles_max[i].xyz;
			vec3 q = p + n * 0.02;
			if (all(greaterThan(q, mn - 0.09)) && all(lessThan(q, mx + 0.09))) {
				float fx = smoothstep(-0.05, 0.55, min(p.x - mn.x, mx.x - p.x));
				float fz = smoothstep(-0.05, 0.55, min(p.z - mn.z, mx.z - p.z));
				float fy = smoothstep(-0.05, 0.75, p.y - mn.y);
				float fh = smoothstep(-0.10, 0.5, mx.y - p.y);
				float f;
				if (dessus) {
					f = mix(0.55, 1.0, fx) * mix(0.55, 1.0, fz);
				} else if (a.x > a.z) {
					f = mix(0.60, 1.0, fz) * mix(0.62, 1.0, fy) * mix(0.82, 1.0, fh);
				} else {
					f = mix(0.60, 1.0, fx) * mix(0.62, 1.0, fy) * mix(0.82, 1.0, fh);
				}
				ao = dans ? max(ao, f) : f;
				dans = true;
			}
		}
		if (!dans) {
			ao = 0.9;
		}
		float obscur = 1.0 - ao;

		if (genre == 0) {
			// Ombres de contact sous et autour des meubles.
			for (int i = 0; i < nb_boites; i++) {
				vec3 mn = boites_min[i].xyz;
				vec3 mx = boites_max[i].xyz;
				if (dessus && n.y > 0.0) {
					if (p.y < mx.y - 0.1 && p.y > mn.y - 0.25) {
						vec2 d = max(vec2(0.0), max(mn.xz - p.xz, p.xz - mx.xz));
						float o = 1.0 - smoothstep(0.0, 0.34, length(d));
						obscur = max(obscur, o * 0.66);
					}
				} else {
					vec3 d = max(vec3(0.0), max(mn - p, p - mx));
					float o = 1.0 - smoothstep(0.0, 0.3, length(d));
					obscur = max(obscur, o * 0.42);
				}
			}
			if (!dessus) {
				col *= a.x > a.z ? 0.86 : 1.0;
			}
		} else {
			// Meubles : volume en deux tons doux, plus sombres au ras du sol.
			vec3 L = normalize(vec3(0.35, 0.78, 0.52));
			float k = smoothstep(-0.12, 0.62, dot(n, L));
			col = mix(col * vec3(0.46, 0.38, 0.55), col * 1.05, k);
			col += brillance * vec3(0.5) * pow(max(dot(n, normalize(L + vec3(0.0, 0.55, 0.55))), 0.0), 14.0);
			obscur *= 0.7;
		}
		col = mix(col, col * ombre, clamp(obscur, 0.0, 1.0));

		// Fenêtres : clarté autour, et tache de soleil au sol avec son croisillon.
		float clarte = 0.0;
		float soleil = 0.0;
		for (int i = 0; i < nb_fen; i++) {
			vec3 q = p + n * 0.03;
			if (any(lessThan(q, fen_salle_min[i].xyz - 0.1)) || any(greaterThan(q, fen_salle_max[i].xyz + 0.1))) {
				continue;
			}
			vec3 c = fen_c[i].xyz;
			vec3 fn = fen_n[i].xyz;
			vec3 v = c + fn * 0.25 - p;
			float dist = length(v);
			float face = max(dot(n, v / dist), 0.0) * 0.8 + 0.2;
			float devant = smoothstep(0.02, 0.45, dot(p - c, fn));
			clarte += face * devant * (1.0 - smoothstep(0.2, 2.7, dist)) * 0.55;
			if (fen_n[i].w > 0.0) {
				vec3 lat = vec3(fn.z, 0.0, -fn.x);
				vec3 rayon = normalize(fn * 0.95 + lat * 0.32 + vec3(0.0, -1.0, 0.0));
				float t = dot(p - c, fn) / dot(rayon, fn);
				if (t > 0.0 && n.y > 0.6 && genre == 0 || t > 0.0 && genre == 1 && dot(n, -rayon) > 0.3) {
					vec3 h = p - rayon * t;
					float x = dot(h - c, lat);
					float y = h.y - c.y;
					float w = fen_c[i].w;
					float m = (1.0 - smoothstep(w - 0.05, w + 0.02, abs(x))) * (1.0 - smoothstep(0.66, 0.76, abs(y)));
					m *= 1.0 - max(1.0 - smoothstep(0.02, 0.05, abs(x)), 1.0 - smoothstep(0.02, 0.05, abs(y)));
					m *= 0.85 + 0.15 * bruit(p.xz * 0.8);
					soleil = max(soleil, m * fen_n[i].w);
				}
			}
		}
		col *= 1.0 + vec3(0.40, 0.42, 0.40) * min(clarte, 1.0);
		col += soleil * (col * vec3(0.9, 0.72, 0.42) + vec3(0.075, 0.055, 0.025)) * (1.0 - obscur * 0.7);
		for (int i = 0; i < nb_lampes; i++) {
			vec3 v = lampes[i].xyz - p;
			float d = length(v) / lampes[i].w;
			float f = exp(-d * d * 2.2) * (0.55 + 0.45 * max(dot(n, normalize(v)), 0.0));
			col += f * lampes_c[i].w * lampes_c[i].rgb * (col * 1.2 + 0.02);
		}
	}
	ALBEDO = col * montre;
}
