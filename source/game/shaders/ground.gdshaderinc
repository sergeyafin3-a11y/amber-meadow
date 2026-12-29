// Общее для земли, травы и мелочей: область карты, высота, тени облаков.
#include "res://shaders/paint.gdshaderinc"
const vec2 G_ORG = vec2(-440.0, -240.0);
const vec2 G_SIZE = vec2(680.0, 440.0);
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ctl_tex : filter_linear_mipmap, repeat_disable; // солома, голая земля, скала, влажно
uniform sampler2D track_tex : filter_linear, repeat_disable; // трасса на время скачек: R земля, G грязь
uniform vec4 track_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float track_k = 0.0;
vec2 track_at(vec2 p) {
	if (track_k < 0.5) return vec2(0.0);
	vec2 u = (p - track_rect.xy) / track_rect.zw;
	if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return vec2(0.0);
	return textureLod(track_tex, u, 0.0).rg;
}
uniform float cloud_shadow = 0.45;
float ground_h(vec2 p) { return textureLod(height_tex, (p - G_ORG + 0.5) / (G_SIZE + 1.0), 0.0).r; }
vec3 ground_n(vec2 p) {
	return normalize(vec3(ground_h(p - vec2(1.0, 0.0)) - ground_h(p + vec2(1.0, 0.0)), 2.0, ground_h(p - vec2(0.0, 1.0)) - ground_h(p + vec2(0.0, 1.0))));
}
vec2 ground_uv(vec2 p) { return (p - G_ORG) / G_SIZE; }
float clouds_over(vec2 p, float t) { // 1 солнце, меньше: тень облака
	float a = textureLod(brush_tex, p / 170.0 + vec2(t * 0.006, t * 0.0022), 1.0).r * 0.7 + textureLod(brush_tex, p / 60.0 + vec2(t * 0.011, -t * 0.002), 2.0).r * 0.3;
	return 1.0 - cloud_shadow * smoothstep(0.54, 0.72, a);
}
