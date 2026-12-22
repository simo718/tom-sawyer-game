// Ciel d'été comme sur l'image de gameplay : bleu franc, plus pâle à l'horizon,
// avec de gros nuages ronds et blancs (cumulus), bord net et dessous gris-bleu.
shader_type sky;

#include "res://shaders/bruit.gdshaderinc"
#include "res://shaders/projection_peinte.gdshaderinc"

uniform vec4 couleur_zenith : source_color = vec4(0.24, 0.55, 0.91, 1.0);
uniform vec4 couleur_horizon : source_color = vec4(0.74, 0.88, 0.97, 1.0);
uniform vec4 couleur_nuage : source_color = vec4(1.0, 1.0, 0.98, 1.0);
uniform vec4 ombre_nuage : source_color = vec4(0.72, 0.78, 0.90, 1.0);
// Quantité de nuages (0 = ciel vide, 1 = couvert).
uniform float couverture : hint_range(0.0, 1.0) = 0.12;

// Ciel peint (image Gemini, panorama 21:9, horizon en bas). Quand elle est donnée,
// elle remplace les nuages calculés : des copies en miroir (chacune `largeur_image` degrés)
// font le tour complet, centrées sur la direction du fleuve (-Z), de l'horizon jusqu'à
// `hauteur_image` degrés. 90 x 38 garde les proportions de l'image (21:9).
// Le nombre de copies (360 / largeur) doit être pair pour que le miroir se raccorde.
uniform bool utiliser_image = false;
uniform sampler2D image_ciel : source_color, filter_linear_mipmap, repeat_disable;
uniform float largeur_image = 60.0;   // 90 x 38 jusqu'au 22/12/2026 : nuages deux fois trop gros
uniform float hauteur_image = 27.0;
uniform float decalage_image = 0.0; // tourne le panorama (degrés)

// Forme des nuages : grosses boules (bruit grossier) + bord bouillonnant (bruit fin).
float forme(vec2 uv) {
	float gros = fbm2(uv * 0.35 + vec2(3.1, 7.7));
	float fin = bruit2(uv * 3.2 + vec2(11.0, 1.0));
	return gros + (fin - 0.5) * 0.12;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	vec3 col = mix(couleur_horizon.rgb, couleur_zenith.rgb, pow(h, 0.45));
	if (utiliser_image) {
		float az = degrees(atan(d.x, -d.z)) + decalage_image; // 0 = vers le fleuve
		float s = (az + largeur_image * 0.5) / largeur_image;
		float u = 1.0 - abs(mod(s, 2.0) - 1.0); // répétition en miroir : pas de couture
		float elev = degrees(asin(clamp(d.y, 0.0, 1.0)));
		float v = clamp(1.0 - elev / hauteur_image, 0.004, 0.996);
		vec3 img = texture(image_ciel, vec2(u, v)).rgb;
		// Au-dessus de l'image : le bleu du haut de l'image, fondu doucement.
		vec3 haut = textureLod(image_ciel, vec2(0.5, 0.004), 8.0).rgb;
		col = mix(img, haut, smoothstep(hauteur_image - 6.0, hauteur_image, elev));
		col = mix(col, vec3(0.62, 0.86, 1.0), 0.30);  // bleu plus clair et plus doux (mesuré sur l'image)
	} else if (d.y > 0.0) {
		// Projection sur un « plafond » de nuages.
		vec2 uv = d.xz / (d.y + 0.08) * vec2(1.0, 1.6);
		float n = forme(uv);
		float seuil = 1.0 - couverture;
		float masque = smoothstep(seuil, seuil + 0.025, n);
		// Plus on s'enfonce dans le nuage, plus il est blanc ; le dessous
		// (côté horizon) reste dans l'ombre gris-bleu.
		float dedans = smoothstep(seuil, seuil + 0.2, forme(uv + vec2(0.0, 0.25)));
		vec3 c = mix(ombre_nuage.rgb, couleur_nuage.rgb, clamp(dedans * 1.3, 0.0, 1.0));
		// Liseré lumineux au bord, comme peint.
		c = mix(c, couleur_nuage.rgb, (1.0 - smoothstep(seuil, seuil + 0.06, n)) * 0.6);
		masque *= smoothstep(0.0, 0.12, d.y);
		col = mix(col, c, masque);
	}
	// Peinture projetée : vue de loin, depuis l'endroit de la caméra de départ.
	vec4 pp = projection_peinte(proj_origine + d * 5000.0);
	COLOR = mix(col, pp.rgb, pp.a);
}
