// Personnage « hybride » (bible DA, P2). La couleur ne vient PAS d'une texture : chaque pièce du modèle porte un
// indice de ZONE (UV2.x = zone + 0,5) et le shader lit la palette (clair / ombre). Changer la palette = changer les tableaux.
// Deux tons nets avec de vraies lumières (comme temoin_da.gdshader). Surface 0 du modèle.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 clair[16] : source_color;
uniform vec4 ombre[16] : source_color;
uniform float seuil : hint_range(-1.0, 1.0) = 0.08;
uniform float douceur : hint_range(0.0, 0.2) = 0.015;
// liseré de lumière sur le bord opposé au soleil (style jeu d'animation)
uniform float liseret : hint_range(0.0, 1.0) = 0.0;

varying float zone;

void vertex() {
	zone = UV2.x;
}

void fragment() {
	ALBEDO = vec3(1.0);
}

void light() {
	int z = clamp(int(floor(zone)), 0, 15);
	float ndl = dot(NORMAL, LIGHT);
	float vu = smoothstep(seuil - douceur, seuil + douceur, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += mix(ombre[z].rgb, clair[z].rgb, vu) * LIGHT_COLOR / PI;
}
