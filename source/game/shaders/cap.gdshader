shader_type spatial;
// Мягкая шапочка для лошади. Сетка повторяет голову, а край, кайму, стежки и вышитые ромашки шейдер рисует
// по исходной позиции (UV=(z,y), UV2.x=x), поэтому край ровный и глаза, ноздри и рот всегда открыты. COLOR.r: ухо.
render_mode cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"
uniform vec4 albedo : source_color = vec4(0.45, 0.34, 0.58, 1.0);
uniform vec4 trim_color : source_color = vec4(0.97, 0.91, 0.78, 1.0);
uniform vec4 bloom_color : source_color = vec4(0.91, 0.70, 0.29, 1.0);
varying vec3 obj_n;
void vertex() { obj_n = NORMAL; }
float daisy(vec2 q, float r, out float mid) { float a = atan(q.y, q.x); float l = length(q); mid = 1.0 - smoothstep(r * 0.30, r * 0.30 + 0.0015, l); return 1.0 - smoothstep(0.0, 0.0018, l - r * (0.62 + 0.38 * abs(cos(a * 3.0)))); }
void fragment() {
	vec3 p = vec3(UV2.x, UV.y, UV.x); float ax = abs(p.x); vec3 h = p - vec3(0.0, 1.86, 1.045);
	float t = dot(h, vec3(0.0, -0.8, 0.6)); float u = dot(h, vec3(0.0, 0.6, 0.8)); float side = smoothstep(0.075, 0.105, ax);
	float k = min(ax / 0.105, 1.0); float along = ax * 1.9 + (1.0 - smoothstep(1.76, 1.86, p.y)) * 0.0;
	float front = 0.115 + 0.150 * cos(k * 1.5708) - t;                                   // мысок на лбу, к вискам край поднимается над глазами
	front = (front + 0.0055 * abs(sin(along * 3.14159 / 0.024)) - 0.003) * mix(0.72, 1.0, side);
	float low = p.y - 1.782; low = mix(low, 0.06, smoothstep(0.25, 0.6, COLOR.r));
	float back = p.z - 1.062; back = mix(back, 0.06, smoothstep(0.25, 0.6, COLOR.r));
	float d = min(min(front, low), back);
	if (d < 0.0) discard;
	vec3 n = normalize(obj_n); float b = brush3(p * 1.6, n) - 0.5; float f = brush3(p * 5.0 + 0.3, n) - 0.5;
	vec3 cloth = albedo.rgb * (1.0 + b * 0.30 + f * 0.22 + (n.y - 0.2) * 0.12);
	float knit = sin((p.y * 0.8 + p.z * 0.6) * 520.0) * sin((p.z * 0.8 - p.y * 0.6 + ax * 0.4) * 520.0); cloth *= 1.0 + knit * 0.045;
	float edge = 1.0 - smoothstep(0.0095, 0.0110, d);
	vec3 col = mix(cloth, trim_color.rgb * (1.0 + f * 0.25), edge);
	col *= 1.0 - 0.30 * smoothstep(0.0100, 0.0112, d) * (1.0 - smoothstep(0.0112, 0.0150, d));      // тень под каймой
	col *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.0016, d));                                          // тонкая линия по краю
	float st = (1.0 - smoothstep(0.0010, 0.0020, abs(d - 0.0185))) * step(0.42, fract(along / 0.0125)) * (1.0 - side * 0.0); col = mix(col, trim_color.rgb, st * 0.9 * step(COLOR.r, 0.2));
	// вышивка: ромашка на лбу и маленькие рядом
	float m1; float m4; float m5; float fw = smoothstep(0.55, 0.85, dot(n, vec3(0.0, 0.6, 0.8)));
	float a1 = daisy(vec2(p.x, t - 0.175), 0.027, m1) * fw; float a4 = daisy(vec2(p.x, t - 0.110), 0.014, m4) * fw; float a5 = daisy(vec2(ax - 0.040, t - 0.120), 0.013, m5) * smoothstep(0.35, 0.6, dot(n, vec3(0.0, 0.6, 0.8)));
	float petal = max(max(a1, a4), a5); float mid = max(max(m1 * a1, m4 * a4), m5 * a5);
	col = mix(col, mix(trim_color.rgb, vec3(1.0, 0.98, 0.93), 0.6) * (1.0 + f * 0.2), petal); col = mix(col, bloom_color.rgb, mid);
	ALBEDO = clamp(col, 0.0, 1.0); ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float b = brush3(vec3(UV2.x, UV.y, UV.x) * 1.9, normalize(obj_n));
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, b, LIGHT_IS_DIRECTIONAL);
}
