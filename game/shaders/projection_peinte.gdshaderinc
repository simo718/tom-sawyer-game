// Projection peinte (voir scripts/projection_peinte.gd).
// La peinture du décor (image de gameplay sans personnages ni interface) est projetée
// depuis la caméra de départ, comme une diapositive sur le décor 3D : vu de là,
// l'écran montre exactement la peinture. Quand la caméra bouge, la peinture reste
// collée aux objets, et hors du champ de la diapositive on retrouve le décor calculé.

global uniform sampler2D proj_image : filter_linear_mipmap;
global uniform vec3 proj_origine;
global uniform vec3 proj_droite;
global uniform vec3 proj_haut;
global uniform vec3 proj_avant;
// tan(demi-angle vertical) et largeur / hauteur de l'image.
global uniform float proj_tan;
global uniform float proj_aspect;
// 0 = coupée, 1 = active.
global uniform float proj_active;
// La peinture ne couvre que le lointain (fleuve, autre rive, ciel) : là, elle ne se déforme
// presque pas quand on bouge. Devant proj_debut (mètres, en profondeur depuis la caméra de
// départ), c'est le vrai décor 3D ; fondu sur proj_fondu mètres.
global uniform float proj_debut;
global uniform float proj_fondu;

// Couleur de la peinture en p (rgb) et force (a : 0 hors de la diapositive).
vec4 projection_peinte(vec3 p) {
	if (proj_active < 0.5) {
		return vec4(0.0);
	}
	vec3 d = p - proj_origine;
	float z = dot(d, proj_avant);
	if (z < 0.05) {
		return vec4(0.0);
	}
	vec2 uv = vec2(dot(d, proj_droite) / (z * proj_tan * proj_aspect), dot(d, proj_haut) / (z * proj_tan));
	uv = vec2(0.5 + uv.x * 0.5, 0.5 - uv.y * 0.5);
	// Pas de fondu : depuis la caméra de départ, le bord de la diapositive est le bord de l'écran.
	// Si la fenêtre est un peu plus large ou plus haute que la peinture (barre de titre...),
	// on prolonge son bord sur 3 % plutôt que de montrer un liseré de l'ancien décor.
	if (any(lessThan(uv, vec2(-0.03))) || any(greaterThan(uv, vec2(1.03)))) {
		return vec4(0.0);
	}
	float force = smoothstep(proj_debut, proj_debut + max(proj_fondu, 0.01), z);
	if (force <= 0.0) {
		return vec4(0.0);
	}
	return vec4(texture(proj_image, clamp(uv, vec2(0.0005), vec2(0.9995))).rgb, force);
}
