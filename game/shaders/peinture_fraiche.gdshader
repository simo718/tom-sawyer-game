// Badigeon qui descend sur un piquet pendant qu'on le peint (Tom, Ben) : calque posé par-dessus le bois (material_overlay),
// blanc au-dessus d'une limite irrégulière avec des coulures. cour_polly.gd fait descendre « limite », puis retire le calque.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;

global uniform vec3 direction_soleil;

uniform vec4 blanc : source_color = vec4(0.95, 0.94, 0.88, 1.0);
uniform vec4 blanc_ombre : source_color = vec4(0.76, 0.77, 0.81, 1.0);
uniform vec4 bord : source_color = vec4(0.56, 0.55, 0.56, 1.0);
// Hauteur (m, dans le monde) au-dessus de laquelle c'est peint.
uniform float limite = 2.0;

varying vec3 pos_monde;
varying vec3 normale_monde;

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float x = pos_monde.x + pos_monde.z;
	// Traces de poils, larges ondulations et coulures étroites.
	float irregulier = sin(x * 31.0) * 0.030 + sin(x * 83.0 + 1.3) * 0.016 + sin(x * 211.0) * 0.007;
	irregulier -= pow(max(sin(x * 47.0 + 2.0), 0.0), 7.0) * 0.12;
	float h = pos_monde.y - limite - irregulier;
	if (h < 0.0) {
		discard;
	}
	vec3 c = dot(normale_monde, direction_soleil) > 0.05 ? blanc.rgb : blanc_ombre.rgb;
	ALBEDO = h < 0.012 ? bord.rgb : c;
}
