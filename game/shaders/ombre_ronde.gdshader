// Ombre portée « en tache » sous les personnages et les arbres.
// Les vraies ombres ne marchent pas sur le Mac du projet ; et dans la série,
// les ombres au sol sont justement des taches plates à bord net.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 couleur : source_color = vec4(0.30, 0.24, 0.30, 1.0);
uniform float opacite : hint_range(0.0, 1.0) = 0.4;
// Netteté du bord (0 = flou, 1 = très net).
uniform float nettete : hint_range(0.0, 1.0) = 0.9;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALPHA = (1.0 - smoothstep(nettete * 0.95, 1.0, d)) * opacite;
	ALBEDO = couleur.rgb;
}
