shader_type spatial;
// Вода: длинные мазки вдоль течения, пена у берега. UV.x вдоль (метры), UV.y от -1 до 1 поперёк, UV2.x ширина в метрах.
render_mode world_vertex_coords, cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D stroke_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.17, 0.38, 0.43);
uniform vec3 mid : source_color = vec3(0.38, 0.60, 0.58);
uniform vec3 sky_col : source_color = vec3(0.72, 0.84, 0.88);
uniform float flow = 0.7;
uniform float puddle = 0.0; // лужа на трассе: глубина от края, а не от дна
varying vec3 wp;
void vertex() { wp = VERTEX; NORMAL = vec3(0.0, 1.0, 0.0); }
void fragment() {
	float m = max(0.0, (wp.y - texture(height_tex, (wp.xz - G_ORG + 0.5) / (G_SIZE + 1.0)).r) * 2.4); if (puddle > 0.0) m = (1.0 - UV.y) * puddle; // глубина вместо расстояния до берега
	vec2 q = flow < 0.1 ? wp.xz : vec2(UV.x, UV.y * UV2.x);
	float t = TIME * flow;
	float wob = texture(brush_tex, q / 9.0 + vec2(-t * 0.05, 0.0)).r - 0.5;
	vec4 a = texture(stroke_tex, vec2(q.x - t * 0.9, q.y + wob * 0.8) / vec2(13.0, 6.0));
	vec4 b = texture(stroke_tex, vec2(q.x - t * 1.5, q.y * 1.1 + 2.0 - wob * 0.6) / vec2(10.0, 4.4));
	float body = smoothstep(0.4, 3.4, m + wob * 1.6 + (a.b - 0.5) * 1.4);
	vec3 col = mix(mid, deep, body);
	col = mix(col, sky_col, smoothstep(0.58, 0.74, a.b * 0.6 + b.b * 0.4 + wob * 0.5) * 0.42);
	col *= 0.93 + 0.14 * a.a;
	float glint = step(0.88, b.b) * step(0.55, a.b) * smoothstep(1.4, 2.4, m);
	col = mix(col, vec3(1.0, 0.97, 0.88), glint * 0.6);
	float edge = m + (b.b - 0.5) * 0.45 + wob * 0.9 + 0.10 * sin(TIME * 1.1 + UV.x * 0.8);
	float foam = smoothstep(0.40, 0.28, edge) + smoothstep(0.1, 0.0, abs(edge - 1.1)) * step(0.45, a.b) * 0.7;
	col = mix(col, vec3(0.95, 0.95, 0.88), clamp(foam, 0.0, 1.0) * 0.8);
	ALBEDO = col; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float at = LIGHT_IS_DIRECTIONAL ? ATTENUATION * mix(1.0, clouds_over(wp.xz, TIME), 0.6) : ATTENUATION;
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, at, LIGHT_COLOR / PI, 0.5, LIGHT_IS_DIRECTIONAL);
}
