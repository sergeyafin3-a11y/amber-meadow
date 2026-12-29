shader_type spatial;
// Тонкий тёмный контур «вывернутой оболочкой»: ставится в next_pass рисованного материала (Look.outline(px)).
// Толщина почти постоянна на экране (в точках при высоте кадра 720), но не толще max_width метров.
render_mode cull_front, unshaded, shadows_disabled, ambient_light_disabled, specular_disabled, fog_disabled;
uniform vec4 line_color : source_color = vec4(0.17, 0.095, 0.085, 1.0);
uniform float width_px = 1.3;
uniform float max_width = 0.011;   // метры
uniform float fade_start = 34.0;   // дальше контур тает, чтобы даль не темнела
uniform float fade_end = 70.0;
uniform float sway = 0.0;          // как в paint.gdshader, чтобы контур шёл за волосами
void vertex() {
	if (sway > 0.0) {
		vec3 rest_p = vec3(UV2.x, UV.y, UV.x);
		float t = TIME * 2.1 + rest_p.y * 5.0 + rest_p.z * 4.0;
		VERTEX += vec3(sin(t), 0.25 * sin(t * 1.7), 0.6 * cos(t * 0.8)) * sway * COLOR.r;
	}
	float dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float per_px = 2.0 * dist / (max(abs(PROJECTION_MATRIX[1][1]), 0.01) * 720.0);
	float w = min(width_px * per_px, max_width) * (1.0 - smoothstep(fade_start, fade_end, dist));
	VERTEX = IN_SHADOW_PASS ? vec3(0.0) : VERTEX + normalize(NORMAL) * w;
}
void fragment() { ALBEDO = line_color.rgb; }
