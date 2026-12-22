// Visage dessiné (bible DA, P2) : planche d'expressions 3 x 2, alpha découpé, éclairé comme la peau (deux tons).
// Surface 1 du modèle. `expression` = 0 neutre, 1 sourire, 2 rire, 3 surpris, 4 boudeur, 5 rusé.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D planche : source_color, filter_linear_mipmap, repeat_disable;
uniform int expression = 0;
uniform vec3 ton_ombre = vec3(0.89, 0.77, 0.85);   // ombre_peau / clair_peau
uniform float seuil : hint_range(-1.0, 1.0) = 0.08;
uniform float douceur : hint_range(0.0, 0.2) = 0.015;

void fragment() {
	vec2 cellule = vec2(float(expression % 3), float(expression / 3));
	vec2 uv = (cellule + clamp(UV, 0.0, 1.0)) / vec2(3.0, 2.0);
	vec4 t = texture(planche, uv);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float vu = smoothstep(seuil - douceur, seuil + douceur, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += mix(ton_ombre, vec3(1.0), vu) * LIGHT_COLOR / PI;
}
