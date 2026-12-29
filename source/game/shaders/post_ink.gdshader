shader_type spatial;
// Один проход по глубине: тонкий карандашный контур у предметов и воздушная дымка вдали.
// (Встроенный туман в Compatibility складывается дважды с проходом солнца и пересвечивает, поэтому дымка здесь.)
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.17, 0.10, 0.08);
uniform float amount = 0.62;
uniform vec3 fog_col : source_color = vec3(0.9, 0.9, 0.85);
uniform float fog_a = 40.0;
uniform float fog_b = 400.0;
uniform float wash = 0.0; // ночная синева: охра под луной иначе остаётся жёлтой
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float lin(vec2 uv, vec4 k) { float d = texture(depth_tex, uv).r * 2.0 - 1.0; return -(k.x * d + k.y) / (k.z * d + k.w); }
void fragment() {
	vec4 k = vec4(INV_PROJECTION_MATRIX[2].z, INV_PROJECTION_MATRIX[3].z, INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w);
	vec2 px = 1.0 / VIEWPORT_SIZE * max(1.0, VIEWPORT_SIZE.y / 900.0); vec2 x = vec2(px.x, 0.0), y = vec2(0.0, px.y);
	float c = lin(SCREEN_UV, k);
	float line = 0.0;
	if (amount > 0.0) {
		float l = lin(SCREEN_UV - x, k), r = lin(SCREEN_UV + x, k), u = lin(SCREEN_UV - y, k), d = lin(SCREEN_UV + y, k);
		float e = max(l + r - 2.0 * c, u + d - 2.0 * c); // линия ложится на ближний предмет
		float lim = 0.42 + c * 0.012;
		line = smoothstep(lim, lim * 2.0, e);
		// травинки тоньше линии не обводим
		line *= 1.0 - step(lim, min(lin(SCREEN_UV - x * 5.0, k), lin(SCREEN_UV + x * 5.0, k)) - c);
		line *= amount * (1.0 - smoothstep(25.0, 60.0, c));
	}
	float fog = c > 385.0 ? 0.0 : pow(clamp((c - fog_a) / (fog_b - fog_a), 0.0, 1.0), 0.8) * 0.85;
	if (c < 385.0) fog = max(fog, wash);
	ALPHA = 1.0 - (1.0 - line) * (1.0 - fog);
	ALBEDO = mix(ink, fog_col, fog / max(fog + line * (1.0 - fog), 0.0001));
}
