// Filtre « pellicule 1980 » appliqué à toute l'image.
// La série a été tournée sur film : couleurs un peu adoucies et chaudes,
// noirs légèrement délavés, grain très fin, bords un peu plus sombres.
// Il lisse aussi les traits en escalier (technique « FXAA », bien moins chère
// que l'anticrénelage MSAA sur le Mac du projet).
shader_type canvas_item;

uniform sampler2D ecran : hint_screen_texture, filter_linear;
// 1 = couleurs d'origine, moins = plus doux.
uniform float saturation : hint_range(0.0, 1.5) = 1.08;
// Teinte générale (légèrement chaude).
uniform vec3 teinte = vec3(1.01, 1.0, 0.99);
// Noirs délavés (0 = noirs francs).
uniform float noirs_delaves : hint_range(0.0, 0.2) = 0.015;
uniform float grain : hint_range(0.0, 0.1) = 0.012;
uniform float vignette : hint_range(0.0, 1.0) = 0.15;
uniform bool lissage = true;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Lissage des bords (FXAA simplifié) : on floute un peu, mais seulement le long des bords.
vec3 lisser(vec2 uv, vec2 px) {
	vec3 m = texture(ecran, uv).rgb;
	vec3 no = texture(ecran, uv + vec2(-1.0, -1.0) * px).rgb;
	vec3 ne = texture(ecran, uv + vec2(1.0, -1.0) * px).rgb;
	vec3 so = texture(ecran, uv + vec2(-1.0, 1.0) * px).rgb;
	vec3 se = texture(ecran, uv + vec2(1.0, 1.0) * px).rgb;
	float lm = luma(m);
	float lno = luma(no);
	float lne = luma(ne);
	float lso = luma(so);
	float lse = luma(se);
	float lmin = min(lm, min(min(lno, lne), min(lso, lse)));
	float lmax = max(lm, max(max(lno, lne), max(lso, lse)));
	if (lmax - lmin < max(0.04, lmax * 0.1)) {
		return m;
	}
	vec2 dir = vec2(-((lno + lne) - (lso + lse)), (lno + lso) - (lne + lse));
	float reduc = max((lno + lne + lso + lse) * 0.03125, 0.0078125);
	float inv = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduc);
	dir = clamp(dir * inv, vec2(-8.0), vec2(8.0)) * px;
	vec3 a = 0.5 * (texture(ecran, uv + dir * (1.0 / 3.0 - 0.5)).rgb + texture(ecran, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
	vec3 b = a * 0.5 + 0.25 * (texture(ecran, uv - dir * 0.5).rgb + texture(ecran, uv + dir * 0.5).rgb);
	float lb = luma(b);
	return (lb < lmin || lb > lmax) ? a : b;
}

void fragment() {
	vec3 c = lissage ? lisser(SCREEN_UV, SCREEN_PIXEL_SIZE) : texture(ecran, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation) * teinte;
	c = noirs_delaves + c * (1.0 - noirs_delaves);
	vec2 px = floor(SCREEN_UV / SCREEN_PIXEL_SIZE * 0.5);
	float g = fract(sin(dot(px + floor(TIME * 24.0) * 17.0, vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grain;
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - dot(d, d) * vignette;
	COLOR = vec4(c, 1.0);
}
