shader_type spatial;
// Глаз целиком: белок, радужка, зрачок, блики, ресницы, складка века. Координаты лоскута в COLOR: r вбок (наружу), g вверх, b сторона лица.
render_mode cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"
uniform vec4 iris_color : source_color = vec4(0.35, 0.22, 0.13, 1.0);
uniform vec4 lash_color : source_color = vec4(0.14, 0.075, 0.065, 1.0);
uniform vec4 skin_color : source_color = vec4(0.93, 0.75, 0.62, 1.0);
uniform float lash_amount = 1.0;     // 1 пышнее, 0.4 короче
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float auto_blink = 1.0;       // сам моргает раз в несколько секунд; 0 выключает
uniform float blink_seed = 0.0;
uniform vec2 gaze = vec2(0.0);       // куда смотрит, -1..1
float lid() {
	float t = TIME + blink_seed * 7.0; float n = floor(t / 3.6); float f = t - n * 3.6;
	float at = 0.4 + 2.4 * fract(sin(n * 12.9898 + blink_seed) * 43758.5);
	float k = max(1.0 - abs(f - at) / 0.10, 0.0);
	if (fract(n * 0.25) < 0.1) { k = max(k, 1.0 - abs(f - at - 0.28) / 0.10); }   // иногда дважды
	return max(blink, smoothstep(0.0, 0.7, k) * auto_blink);
}
void fragment() {
	float shut = lid();
	vec2 p = (COLOR.rg * 2.0 - 1.0) * vec2(1.42, 1.3); p.y += 0.12;
	float side = COLOR.b * 2.0 - 1.0;
	float x = p.x; float ax = min(abs(x), 1.0);
	float bend = 0.10 * x;                                      // внешний угол чуть выше
	float up = 0.82 * pow(max(1.0 - pow(ax, 2.5), 0.0), 0.72) + bend;
	float lo = -0.82 * pow(max(1.0 - pow(ax, 2.7), 0.0), 0.70) + bend;
	float closed = -0.50 * (1.0 - ax * ax) + bend;
	up = mix(up, closed, shut); lo = mix(lo, closed - 0.01, shut);
	float aa = fwidth(p.y) * 0.75;
	bool eye = abs(x) < 1.0 && p.y < up && p.y > lo;
	// ресницы: толще к внешнему краю, с хвостиком
	float th = (0.11 + 0.13 * smoothstep(-0.9, 0.75, x)) * mix(0.8, 1.12, lash_amount) + shut * 0.03;
	float wing = smoothstep(0.72, 1.05, x) * (1.0 - smoothstep(1.10, 1.30, x));
	float ox = min(abs(x - 0.02) / (1.12), 1.0);                // внешний край ресниц: та же дуга, но шире
	float upo = mix(0.82 * pow(max(1.0 - pow(ox, 2.5), 0.0), 0.72) + bend + th, closed + th, shut);
	float lash = step(abs(x - 0.02), 1.12) * step(p.y, upo) * step(bend - 0.05 - 0.45 * shut, p.y) * (eye ? step(up - 0.03, p.y) : 1.0) * (abs(x) < 1.0 ? step(up - 0.03, p.y) : 1.0);
	float wy = bend + 0.02 + (x - 0.9) * 0.75;                  // хвостик
	lash = max(lash, step(0.97, x) * step(x, 1.0 + 0.27 * lash_amount) * step(abs(p.y - wy), (1.28 - x) * 0.30));
	float low = step(-0.35, x) * step(x, 0.98) * step(abs(p.y - lo + 0.02), 0.028 + 0.02 * smoothstep(0.2, 0.9, x)) * (1.0 - step(0.5, shut));
	float cy = 0.82 * pow(max(1.0 - pow(min(abs(x) * 0.93, 1.0), 2.5), 0.0), 0.72) + bend + 0.36;
	float crease = step(-0.62, x) * step(x, 0.86) * step(abs(p.y - cy), 0.042) * (1.0 - shut * 0.7);
	vec3 col; float em = 0.30;
	if (lash > 0.5) { col = lash_color.rgb; em = 0.0; }
	else if (eye) {
		col = mix(vec3(0.985, 0.955, 0.915), vec3(0.70, 0.66, 0.74), smoothstep(up - 0.42, up - 0.05, p.y) * 0.75);
		vec2 c = vec2(-0.05 + gaze.x * side * 0.22, 0.02 + gaze.y * 0.18);
		vec2 q = (p - c) / vec2(0.70, 0.90); float r = length(q);
		float w = fwidth(r);
		vec3 ic = iris_color.rgb;
		vec3 deep = ic * vec3(0.36, 0.33, 0.40);
		vec3 lit = mix(ic * 1.75 + 0.05, vec3(1.0, 0.88, 0.62), 0.22);
		vec3 iris = mix(lit, ic, smoothstep(-0.75, 0.05, q.y)); iris = mix(iris, deep, smoothstep(-0.05, 0.75, q.y));
		iris = mix(iris, deep * 0.75, smoothstep(0.80, 0.95, r));
		iris = mix(lash_color.rgb * 0.45, iris, smoothstep(0.40 - w, 0.46 + w, length(q * vec2(1.0, 0.95))));
		col = mix(iris, col, smoothstep(1.0 - w, 1.0 + w, r));
		// блики с одной стороны для обоих глаз
		vec2 h1 = (p - c - vec2(-0.21 * side, 0.33)) / vec2(0.185, 0.215); vec2 h2 = (p - c - vec2(0.24 * side, -0.38)) / vec2(0.10, 0.115);
		float hl = max(1.0 - smoothstep(0.85, 1.05, length(h1)), (1.0 - smoothstep(0.8, 1.1, length(h2))) * 0.85);
		col = mix(col, vec3(1.0, 0.99, 0.96), hl); em = 0.30 + hl * 0.35;
	}
	else if (low > 0.5) { col = mix(skin_color.rgb, lash_color.rgb, 0.62); em = 0.0; }
	else if (crease > 0.5) { col = mix(skin_color.rgb, lash_color.rgb, 0.42); em = 0.0; }
	else { discard; }
	ALBEDO = col; EMISSION = col * em; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, 0.5, LIGHT_IS_DIRECTIONAL) * (LIGHT_IS_DIRECTIONAL ? 0.85 : 1.0);
}
