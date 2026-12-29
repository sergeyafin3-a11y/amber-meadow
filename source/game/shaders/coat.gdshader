shader_type spatial;
// Шерсть лошади. Маски в цвете вершин: R «точки» (ноги, морда, уши), G носочки (1 у копыта .. 0 у колена),
// B проточина (1 по центру морды), A нарисованная светотень мышц (0.5 = нейтрально).
// UV=(z,y), UV2.x=x: исходная позиция в метрах, рисунок не «плывёт» при движении.
render_mode cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"

uniform vec4 coat_color : source_color = vec4(0.55, 0.26, 0.13, 1.0);
uniform vec4 points_color : source_color = vec4(0.13, 0.09, 0.09, 1.0);
uniform vec4 white_color : source_color = vec4(0.95, 0.90, 0.80, 1.0);
uniform float points_amount : hint_range(0.0, 1.0) = 1.0;
uniform float sock_amount : hint_range(0.0, 1.0) = 0.0;      // высота белых носочков
uniform vec4 sock_legs = vec4(1.0);                          // какие ноги: ПЛ, ПП, ЗЛ, ЗП (0..1)
uniform float blaze_amount : hint_range(0.0, 1.0) = 0.0;     // ширина проточины
uniform float dapple_amount : hint_range(0.0, 1.0) = 0.0;    // яблоки
uniform float patch_amount : hint_range(0.0, 1.0) = 0.0;     // пегие пятна
uniform float patch_seed = 0.0;
uniform float spot_amount : hint_range(0.0, 1.0) = 0.0;     // тёмные крапины «Далматинца»
uniform float cream_amount : hint_range(0.0, 1.0) = 0.0;     // жеребёнок: светлая мордочка, живот и ножки изнутри
uniform float dirt : hint_range(0.0, 1.0) = 0.0;             // пыль и засохшие брызги, сходят под щёткой
uniform float brush_scale = 1.1;
uniform float brush_amount : hint_range(0.0, 2.0) = 1.0;
uniform vec3 nostril_pos = vec3(0.046, 1.535, 1.470);
uniform vec3 eye_pos = vec3(0.107, 1.733, 1.272);

varying vec3 obj_n;

void vertex() { obj_n = NORMAL; }

float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h31(i + vec3(0.0, 1.0, 0.0)), h31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h31(i + vec3(0.0, 0.0, 1.0)), h31(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h31(i + vec3(0.0, 1.0, 1.0)), h31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
float dots(vec3 p) { // мягкие «яблоки»: расстояние до ближайшей точки
	vec3 i = floor(p); vec3 f = fract(p); float d = 1.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z)); vec3 c = i + g;
		vec3 o = vec3(h31(c), h31(c + 17.3), h31(c + 41.7)) * 0.7 + 0.15;
		d = min(d, length(g + o - f));
	}
	return d;
}

// крапины: в каждой клетке своя, разного размера и с неровным краем. s: клеток на метр, r: наибольший радиус в долях клетки, keep: доля занятых клеток
float specks(vec3 p, float s, float r, float keep, float seed) {
	vec3 q = p * s + seed * 5.17; vec3 i = floor(q); vec3 f = fract(q); float d = -1.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z)); vec3 c = i + g; float k = h31(c + 7.9);
		if (k > keep) continue;
		vec3 o = vec3(h31(c), h31(c + 17.3), h31(c + 41.7)) * 0.6 + 0.2; vec3 v = g + o - f;
		v *= mix(vec3(0.8), vec3(1.3), vec3(h31(c + 3.1), h31(c + 23.7), h31(c + 57.1)));
		d = max(d, r * (0.45 + 0.55 * h31(c + 71.3)) - length(v));
	}
	return d;
}

void fragment() {
	vec3 p = vec3(UV2.x, UV.y, UV.x);
	vec3 on = normalize(obj_n);
	float b = brush3(p * brush_scale, on);
	float fine = brush3(p * brush_scale * 3.1 + 0.37, on);
	float br = ((b - 0.5) * 0.75 + (fine - 0.5) * 0.35) * brush_amount;

	// форма: тёплый свет широкими мазками, холодная густая тень снизу и в складках
	float big = brush3(p * vec3(0.40, 0.52, 0.30) + 0.13, on);
	float up = on.y * 0.5 + 0.5;
	float form = (COLOR.a - 0.5) * 0.75;
	float tone = form + br * 0.30;
	vec3 coat = coat_color.rgb;
	float lum = dot(coat, vec3(0.30, 0.59, 0.11));
	// (Compatibility считает в экранных значениях цвета, пороги и множители подобраны под них)
	float rich = 1.0 - smoothstep(0.335, 0.40, lum);                // тёмные масти глубже и не рыжат
	float mx = max(coat.r, max(coat.g, coat.b)); float sat = (mx - min(coat.r, min(coat.g, coat.b))) / max(mx, 0.001);
	float bay = rich * smoothstep(0.30, 0.60, sat);                 // гнедая: тёмно-красный каштан, как на открытке
	coat *= mix(vec3(1.0), vec3(0.84, 0.72, 0.90), bay);
	vec3 dark = mix(coat * vec3(0.70, 0.64, 0.74), vec3(0.17, 0.12, 0.17), 0.10 + 0.34 * rich);
	vec3 lite = mix(coat * 1.12, vec3(1.0, 0.90, 0.76), 0.12);
	lite = mix(lite, mix(coat * 1.3, vec3(0.42, 0.42, 0.52), 0.45), rich);          // вороной: синеватый отлив
	lite = mix(lite, mix(coat * 1.25, vec3(0.70, 0.45, 0.37), 0.50), bay);          // гнедой: розовато-бурый
	float sh = form + br * 0.09 + (up - 0.42) * 0.42;
	vec3 col = mix(coat, dark, smoothstep(0.04, -0.16, sh) * 0.72);
	float hl = form * 0.8 + (big - 0.5) * 0.62 * brush_amount + (fine - 0.5) * 0.08 + (up - 0.74) * 0.34;
	col = mix(col, lite, smoothstep(-0.02, 0.07, hl) * 0.50);
	col = mix(col, lite * 1.08, smoothstep(0.085, 0.125, hl) * 0.60);

	// яблоки: светлые пятна на боках и крупе
	if (dapple_amount > 0.001) {
		float area = smoothstep(0.85, 1.15, p.y) * (1.0 - smoothstep(0.55, 0.95, p.z)) * (1.0 - COLOR.r);
		float d = 1.0 - smoothstep(0.26, 0.50, dots(p * 8.5) + br * 0.12);
		col = mix(col, col * vec3(0.74, 0.74, 0.79), (1.0 - d) * area * dapple_amount); // тёмная сетка
		col = mix(col, mix(coat, white_color.rgb, 0.45), d * area * dapple_amount);     // светлые яблоки
	}
	// тёмные «точки»
	float haunch = smoothstep(-0.30, -0.75, p.z) * (1.0 - smoothstep(0.75, 1.25, p.y));       // тёмное поднимается по задним ногам
	float pt = smoothstep(0.18, 0.72, COLOR.r + haunch * 0.30 + br * 0.45) * points_amount;
	vec3 pcol = points_color.rgb * (1.0 + br * 0.9) + vec3(0.05, 0.07, 0.11) * smoothstep(0.0, 0.08, hl);   // прохладный отсвет на тёмном
	col = mix(col, pcol, pt);
	if (cream_amount > 0.0) {
		float muz = smoothstep(1.34, 1.46, p.z + br * 0.05) * smoothstep(1.2, 1.3, p.y);
		float bel = (1.0 - smoothstep(0.88, 1.06, p.y + br * 0.10)) * smoothstep(0.55, 0.80, p.y) * smoothstep(0.35, -0.55, on.y);
		float low = (1.0 - smoothstep(0.35, 0.80, p.y + br * 0.12)) * 0.55;
		float ring = (1.0 - smoothstep(0.045, 0.085, length(vec3(abs(p.x), p.y, p.z) - eye_pos))) * 0.35;
		col = mix(col, mix(coat * 1.05, vec3(1.0, 0.90, 0.76), 0.62) * (0.96 + tone * 0.5), max(max(muz * 0.75, bel * 0.8), max(low, ring)) * cream_amount);
	}
	// ноздря
	vec3 q = vec3(abs(p.x), p.y, p.z) - nostril_pos;
	col *= 1.0 - 0.75 * (1.0 - smoothstep(0.55, 1.0, length(q / vec3(0.022, 0.018, 0.013))));

	// белое
	float white = 0.0;
	if (patch_amount > 0.001) {
		float n = vnoise(p * vec3(2.2, 2.6, 2.6) + patch_seed * 7.31 + 3.7) * 0.72 + vnoise(p * 6.3 + patch_seed) * 0.28;
		n += (p.y - 1.05) * 0.10;
		white = max(white, smoothstep(0.0, 0.025, n - (1.0 - patch_amount * 0.62 - 0.17) + br * 0.05) * (1.0 - smoothstep(1.02, 1.12, p.z)));
	}
	if (spot_amount > 0.001) { // далматинец: светлая шерсть, тёмные крапины до самых копыт, на морде мельче и реже
		float wob = (vnoise(p * 26.0) - 0.5) * 0.16 + br * 0.05; float face = smoothstep(1.12, 1.30, p.z) * smoothstep(1.35, 1.5, p.y); float low = 1.0 - smoothstep(0.55, 0.85, p.y);
		float d1 = specks(p, 6.4, 0.52, 0.62, patch_seed) + wob; float d2 = specks(p + 3.7, 12.5, 0.50, 0.42, patch_seed + 1.3) + wob;
		float w1 = fwidth(d1) + 0.02; float w2 = fwidth(d2) + 0.03;
		float sp = max(smoothstep(0.0, w1, d1) * (1.0 - face) * (1.0 - low), smoothstep(0.0, w2, d2));
		col = mix(col, mix(vec3(0.17, 0.15, 0.19), vec3(0.30, 0.28, 0.35), smoothstep(-0.02, 0.09, hl)) * (1.0 + br * 0.5), sp * spot_amount);
	}
	float leg = p.z > 0.0 ? (p.x > 0.0 ? sock_legs.x : sock_legs.y) : (p.x > 0.0 ? sock_legs.z : sock_legs.w);
	white = max(white, smoothstep(0.0, 0.05, COLOR.g - (1.0 - sock_amount * leg) + br * 0.22) * step(0.01, sock_amount * leg));
	float bw = COLOR.b * (1.0 - 0.35 * smoothstep(1.28, 1.40, p.z));
	white = max(white, smoothstep(0.0, 0.05, bw - (1.0 - blaze_amount * 0.62) + br * 0.16) * step(0.01, blaze_amount));
	col = mix(col, white_color.rgb * (0.97 + tone * 0.45 + br * 0.15), white);

	if (dirt > 0.004) { // снизу вверх: копыта и ноги, брюхо, разводы на боках и крупе, крапинки на шее и щеке
		float m1 = vnoise(p * vec3(3.4, 2.6, 3.4) + patch_seed * 3.1 + 11.0) * 0.62 + vnoise(p * 9.5 + 2.0) * 0.38;
		float mb = m1 + br * 0.10;
		float legs = smoothstep(1.02, 0.18, p.y + (mb - 0.5) * 0.75);
		float body = (1.0 - smoothstep(1.10, 1.70, p.y)) * 0.56 + 0.20 * smoothstep(-0.30, -0.85, p.z);
		float field = max(legs * 0.95, body) + (mb - 0.5) * 1.05;
		float th = mix(1.10, 0.52, pow(dirt, 0.33));
		float mud = smoothstep(th, th + 0.07, field); float dustm = smoothstep(th - 0.34, th + 0.05, field);
		vec3 wp = p + (vec3(vnoise(p * 17.0), vnoise(p * 17.0 + 5.0), vnoise(p * 17.0 + 9.0)) - 0.5) * 0.09; // края брызг рваные
		float low = 1.0 - smoothstep(0.85, 1.65, p.y + (m1 - 0.5) * 0.9);
		float sp1 = smoothstep(0.0, 0.05, specks(wp, 5.6, 0.46, 0.14 + 0.46 * dirt * low, patch_seed + 4.0) + br * 0.06) * low;
		float sp2 = smoothstep(0.0, 0.08, specks(wp + 1.9, 17.0, 0.40, (0.06 + 0.40 * dirt) * mix(0.35, 1.0, low), patch_seed + 2.0));
		float splash = max(sp1, sp2) * smoothstep(0.08, 0.42, dirt);
		float cl = dot(col, vec3(0.30, 0.59, 0.11));
		vec3 dry = mix(vec3(0.76, 0.61, 0.43), vec3(0.41, 0.28, 0.18), smoothstep(0.37, 0.49, lum)); // на тёмной шерсти светлая корочка, на светлой тёмная
		dry *= 0.93 + tone * 0.9 + (fine - 0.5) * 0.25;
		col = mix(col, mix(vec3(cl), dry, 0.8), dustm * 0.42 * smoothstep(0.0, 0.3, dirt));
		col = mix(col, dry, max(mud * 0.90, splash * 0.88));
		col *= 1.0 - 0.22 * mud * (1.0 - smoothstep(th + 0.05, th + 0.13, field)); // край корочки темнее
	}

	// веко и ресничная линия вокруг глаза
	vec3 e = vec3(abs(p.x), p.y, p.z) - eye_pos;
	float er = length(e);
	col *= 1.0 - (0.45 - 0.22 * cream_amount) * (1.0 - smoothstep(0.030, 0.052, er + (e.y < 0.0 ? 0.006 : -0.006)));

	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	vec3 p = vec3(UV2.x, UV.y, UV.x);
	float b = brush3(p * brush_scale * 1.7, normalize(obj_n));
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, mix(0.5, b, brush_amount), LIGHT_IS_DIRECTIONAL);
}
