// Ombre portée d'un personnage animé, en forme de son corps (image de gameplay : Tom, Huck et le chien
// projettent leur silhouette sur le chemin).
// Une copie du maillage, aplatie sur le sol le long des rayons du soleil, dessinée en tache translucide.
// Le pochoir (stencil) empêche qu'une zone soit noircie deux fois là où le corps se recouvre.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;

global uniform vec3 direction_soleil;
// Hauteur du sol sous le personnage (mise à jour par le script à chaque image).
uniform float sol_y = 0.0;
uniform vec4 couleur : source_color = vec4(0.30, 0.24, 0.30, 1.0);
uniform float opacite : hint_range(0.0, 1.0) = 0.38;

void vertex() {
	vec3 l = normalize(direction_soleil);
	float h = max(VERTEX.y - sol_y, 0.0);
	VERTEX = VERTEX - l * (h / max(l.y, 0.2));
	VERTEX.y = sol_y + 0.03;
}

void fragment() {
	ALBEDO = couleur.rgb;
	ALPHA = opacite;
}
