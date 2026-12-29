shader_type spatial;
// Предметы и постройки: доски с волокном, мазки, тонкий тёмный контур по краям граней, светлая потёртая кромка.
// COLOR.rgb*2 тон и запечённая тень, COLOR.a номер доски. UV метры вдоль/поперёк волокна,
// UV2 размер грани (контур по краям) | x<0: UV.x = расстояние до края (торцы) | 0,0 без контура
render_mode cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"
#include "res://shaders/cut.gdshaderinc"

uniform sampler2D strokes : hint_default_white, repeat_enable, filter_linear_mipmap; // R мазки, G волокно, B солома
uniform vec4 albedo : source_color = vec4(0.8, 0.7, 0.55, 1.0);
uniform vec4 ink : source_color = vec4(0.17, 0.10, 0.09, 1.0);
uniform bool sq = false;                            // слитая поверхность (merge.py): COLOR.rgb = корень цвета
uniform float cheer = 0.0;                          // зрители подпрыгивают: у каждого свой COLOR.a
uniform float grain : hint_range(0.0, 1.0) = 0.0;
uniform float straw : hint_range(0.0, 1.0) = 0.0;
uniform float ink_w = 0.011;                       // полуширина контура, м
uniform float ink_a : hint_range(0.0, 1.0) = 0.85;
uniform float rim_ink : hint_range(0.0, 1.0) = 0.0; // контур по силуэту для круглых форм
uniform float wear : hint_range(0.0, 1.0) = 0.5;
uniform float wash = 1.0;                          // сила акварельных пятен
uniform float glow : hint_range(0.0, 3.0) = 0.0;
uniform float glass : hint_range(0.0, 1.0) = 0.0;   // окно: днём голубоватое стекло, вечером тёплый свет

uniform float patches : hint_range(0.0, 1.0) = 0.0; // пятна зверей: граница по COLOR.a = 0.5
uniform vec3 patch_tint = vec3(0.42, 0.22, 0.13);
uniform bool rest_uv = false;                      // звери со скелетом: UV=(z,y), UV2.x=x исходной позы

varying vec3 obj_n;
varying vec3 rest_p;
varying float inst;
varying float wy;

vec3 stroke3(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(3.0)); w /= (w.x + w.y + w.z);
	return texture(strokes, p.zy).rgb * w.x + texture(strokes, p.xz).rgb * w.y + texture(strokes, p.xy).rgb * w.z;
}

void vertex() {
	obj_n = NORMAL; rest_p = rest_uv ? vec3(UV2.x, UV.y, UV.x) : VERTEX;
	inst = fract(dot(MODEL_MATRIX[3].xz, vec2(0.137, 0.271)));
	if (cheer > 0.0) { float t = TIME * 5.0 + COLOR.a * 40.0 + inst * 9.0; VERTEX.y += max(sin(t), 0.0) * 0.13 * cheer * step(0.45, fract(COLOR.a * 7.3 + inst + floor(TIME * 0.35) * 0.37)); VERTEX.x += sin(t * 0.5) * 0.03 * cheer * VERTEX.y; }
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; CUT_VERTEX
}

void fragment() {
	if (cut_hide(VERTEX, wy, 1.15, FRAGCOORD.xy)) discard;
	vec3 on = normalize(obj_n);
	vec3 t3 = stroke3(rest_p * 0.42 + inst * 7.0, on);
	vec3 big = stroke3(rest_p * 0.13 + inst * 3.0, on);
	float seed = COLOR.a * 13.7 + inst * 5.0;
	bool cap = !rest_uv && UV2.x < -0.5; bool lined = !rest_uv && UV2.x > 0.001;
	vec2 gu = cap ? vec2(UV.y, UV.x) : UV;
	vec3 base = albedo.rgb * (sq ? COLOR.rgb * COLOR.rgb : COLOR.rgb * 2.0);
	if (patches > 0.0) base *= mix(vec3(1.0), patch_tint, smoothstep(0.485, 0.515, COLOR.a + (t3.r - 0.5) * 0.10) * patches);
	if (glass > 0.0) {
		vec3 day = mix(vec3(0.16, 0.24, 0.30), vec3(0.42, 0.55, 0.60), smoothstep(0.45, 0.62, t3.r) * 0.6 + 0.3 * COLOR.r);
		base = mix(day, base, smoothstep(0.1, 0.9, glow));
	}
	// акварельные пятна: широкие мазки с мягкой сменой оттенка
	float b = ((t3.r - 0.5) * 0.75 + (big.r - 0.5) * 0.6) * wash;
	vec3 cool = base * vec3(0.66, 0.66, 0.74); vec3 warm = mix(base * vec3(1.26, 1.2, 1.08), vec3(1.0, 0.9, 0.66), 0.05);
	vec3 col = mix(base, cool, smoothstep(0.0, -0.26, b) * 0.62);
	col = mix(col, warm, smoothstep(0.02, 0.26, b) * 0.6);
	if (grain > 0.0 && (cap || lined)) {
		float g = texture(strokes, vec2(gu.x * 0.16 + seed, gu.y * 0.9 + seed * 1.7)).g - 0.5;
		float g2 = texture(strokes, vec2(gu.x * 0.4 + seed * 2.3, gu.y * 2.3 + seed)).g - 0.5;
		float gg = g * 0.9 + g2 * 0.5;
		col *= 1.0 + gg * 0.62 * grain;
		col = mix(col, ink.rgb, smoothstep(0.24, 0.36, -gg) * 0.26 * grain);
	}
	if (straw > 0.0) {
		float s = (cap ? texture(strokes, vec2(gu.x, gu.y * 1.2)).b : (lined ? texture(strokes, gu * vec2(0.55, 0.8) + seed).b : t3.b)) - 0.5;
		col *= 1.0 + s * 1.15 * straw;
		if (cap) { float r = UV.x * 9.0 + (t3.r - 0.5) * 2.2; col *= 1.0 - smoothstep(0.62, 0.95, abs(fract(r) - 0.5) * 2.0) * 0.38 * straw; }
	}
	// контур
	if (cap || lined) {
		vec2 px2 = fwidth(UV); float px = max(px2.x, px2.y);
		vec2 e = min(UV, UV2 - UV);
		float wob = (texture(strokes, vec2((UV.x + UV.y) * 0.8, seed)).r - 0.5) * 0.02;
		float d = cap ? UV.x : min(e.x, e.y);
		float size = cap ? 0.3 : min(UV2.x, UV2.y);
		float w = min(ink_w + wob * 0.6, size * 0.16);
		float ln = 1.0 - smoothstep(w, w + max(px * 1.3, 0.006), d);
		ln *= clamp(size / (px * 5.0) - 0.15, 0.0, 1.0);
		float hl = (1.0 - smoothstep(w + 0.012, w + 0.055, d + (t3.r - 0.5) * 0.06)) * (1.0 - ln) * wear * smoothstep(0.42, 0.6, t3.r);
		col = mix(col, mix(col * 1.35, vec3(1.0, 0.9, 0.68), 0.16), hl * 0.75);
		col = mix(col, ink.rgb * (0.55 + col), ln * ink_a);
	}
	if (rim_ink > 0.0) {
		float nv = dot(normalize(NORMAL), VIEW) + (t3.r - 0.5) * 0.16;
		col = mix(col, ink.rgb * (0.55 + col), (1.0 - smoothstep(0.10, 0.24, nv)) * rim_ink);
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	EMISSION = col * glow * (glass > 0.0 ? smoothstep(0.1, 0.9, glow) : 1.0);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}

void light() {
	float b = stroke3(rest_p * 0.5 + inst * 7.0, normalize(obj_n)).r;
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, b, LIGHT_IS_DIRECTIONAL);
}
