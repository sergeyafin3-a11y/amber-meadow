shader_type spatial;
// Общий «живописный» материал: ткань, кожа, волосы, сбруя, мелочи.
render_mode cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"

uniform vec4 albedo : source_color = vec4(0.8, 0.7, 0.55, 1.0);
uniform vec4 albedo2 : source_color = vec4(0.95, 0.88, 0.72, 1.0); // второй цвет по маске COLOR.r (кайма, клетка)
uniform float mask_amount : hint_range(0.0, 1.0) = 0.0;
uniform float brush_scale = 1.5;
uniform float brush_amount : hint_range(0.0, 2.0) = 1.0;
uniform bool use_rest_uv = true;                    // true: UV/UV2 хранят исходную позицию (персонажи)
uniform float check_amount : hint_range(0.0, 1.0) = 0.0; // клетчатая ткань
uniform float check_size = 0.045;
uniform int print_kind = 0;                         // рисунок на ткани: 1 полоски, 2 горошек, 3 цветочки
uniform float strand_amount : hint_range(0.0, 1.0) = 0.0; // пряди: полосы вдоль волос (COLOR.r = длина пряди, COLOR.g = номер)
uniform float glow : hint_range(0.0, 1.0) = 0.0;    // доля цвета без света (блик глаза)
uniform float ao_amount : hint_range(0.0, 1.0) = 0.0;  // нарисованная тень в складках: COLOR.b
uniform float shine_amount : hint_range(0.0, 1.0) = 0.0; // мягкий блик на волосах: 1 - COLOR.a
uniform float glint : hint_range(0.0, 1.0) = 0.0;   // металл: бегущий блик
uniform float iris_amount : hint_range(0.0, 1.0) = 0.0; // цвет глаза лошади
uniform vec4 iris : source_color = vec4(0.4, 0.24, 0.12, 1.0);
uniform float iris_soft : hint_range(0.0, 1.0) = 0.0; // жеребёнок: глаз тёмный и тёплый, без резкого зрачка
uniform float sway = 0.0;                           // колыхание кончиков (COLOR.r) для волос, метры

varying vec3 obj_n;
varying vec3 rest_p;

void vertex() {
	obj_n = NORMAL;
	rest_p = use_rest_uv ? vec3(UV2.x, UV.y, UV.x) : VERTEX;
	if (sway > 0.0) {
		float t = TIME * 2.1 + rest_p.y * 5.0 + rest_p.z * 4.0;
		VERTEX += vec3(sin(t), 0.25 * sin(t * 1.7), 0.6 * cos(t * 0.8)) * sway * COLOR.r;
	}
}

void fragment() {
	vec3 on = normalize(obj_n);
	float b = brush3(rest_p * brush_scale, on);
	float fine = brush3(rest_p * brush_scale * 3.3 + 0.21, on);
	float br = ((b - 0.5) * 0.7 + (fine - 0.5) * 0.4) * brush_amount;
	vec3 base = mix(albedo.rgb, albedo2.rgb, COLOR.r * mask_amount);
	if (iris_amount > 0.0) {
		vec2 e = vec2(rest_p.z - 1.2715, rest_p.y - 1.7285) / vec2(0.0225, 0.0205); float er = length(e);
		float pupil = 1.0 - smoothstep(0.82, 1.0, length(e / vec2(0.66, 0.46)));
		vec3 ic = mix(iris.rgb * 1.25 + 0.03, iris.rgb * 0.62, smoothstep(-0.7, 0.8, e.y));
		vec3 hard = mix(ic, base, max(pupil, smoothstep(0.80, 1.0, er)));
		vec3 soft = mix(vec3(0.10, 0.055, 0.05), iris.rgb * 1.15, smoothstep(0.15, -0.95, e.y + e.x * 0.12) * (1.0 - smoothstep(0.86, 1.05, er)));
		base = mix(base, mix(hard, soft, iris_soft), iris_amount);
	}
	if (check_amount > 0.0) {
		vec2 c = fract(vec2(rest_p.x + rest_p.z * 0.35, rest_p.y + rest_p.z * 0.12) / check_size);
		vec2 bnd = smoothstep(vec2(0.46), vec2(0.50), c) * (1.0 - smoothstep(vec2(0.96), vec2(1.0), c));
		float k = (bnd.x + bnd.y) * 0.5;                     // шотландка: две полосы и густой квадрат на пересечении
		vec2 thin = smoothstep(vec2(0.18), vec2(0.21), c) * (1.0 - smoothstep(vec2(0.25), vec2(0.28), c));
		base = mix(base, mix(base, albedo2.rgb, k), check_amount);
		base = mix(base, albedo.rgb * 1.5 + 0.12, max(thin.x, thin.y) * 0.45 * check_amount);
	}
	if (print_kind == 1) {
		float w = abs(fract(rest_p.y / 0.034) - 0.5) * 2.0, aa = fwidth(rest_p.y) / 0.017;
		base = mix(base, albedo2.rgb, mix(smoothstep(0.62 - aa, 0.62 + aa, w), 0.38, smoothstep(0.5, 1.4, aa)));
	} else if (print_kind > 1) {
		float cs = print_kind == 2 ? 0.036 : 0.052;
		bool around = rest_p.y < 1.27 && abs(rest_p.x) < 0.23 + 0.12 * step(rest_p.y, 0.95);   // юбка и полы: развёртка по кругу, рукава и косынка: спереди
		vec2 q = vec2(around ? atan(rest_p.x, rest_p.z) / 6.28318 * round(1.25 / cs) : (rest_p.x * sign(rest_p.z + 0.0001)) / cs, rest_p.y / cs);
		float row = floor(q.y); q.x += mod(row, 2.0) * 0.5; vec2 c = fract(q) - 0.5; float r = length(c), aa = fwidth(rest_p.y) / cs + 0.02;
		float far = smoothstep(0.12, 0.45, aa); aa = min(aa, 0.2);   // издали рисунок сливается в средний цвет
		if (print_kind == 2) { base = mix(base, albedo2.rgb, mix(1.0 - smoothstep(0.22 - aa, 0.22 + aa, r), 0.15, far)); }
		else {
			float an = atan(c.y, c.x) + mod(floor(q.x) + row, 3.0);
			float pet = 0.20 + 0.10 * cos(an * 5.0);
			base = mix(base, albedo2.rgb, mix(1.0 - smoothstep(pet - aa, pet + aa, r), 0.14, far));
			base = mix(base, vec3(0.80, 0.42, 0.06), (1.0 - smoothstep(0.075 - aa, 0.075 + aa, r)) * (1.0 - far));
		}
	}
	vec3 dark = base * vec3(0.60, 0.55, 0.62);
	vec3 lite = mix(base * 1.14, vec3(1.0, 0.9, 0.74), 0.10);
	float pale = dot(base, vec3(0.3, 0.6, 0.1));                 // на светлой ткани тёмный мазок смотрится грязью
	vec3 col = mix(base, dark, smoothstep(-0.04, -0.34, br) * mix(0.55, 0.16, smoothstep(0.10, 0.62, pale)));
	col = mix(col, lite, smoothstep(0.05, 0.24, br) * 0.6);
	if (strand_amount > 0.0) {
		float s = COLOR.g - 0.5;
		col *= 1.0 + s * 0.35 * strand_amount;
		float ln = sin(COLOR.g * 58.0 + (b - 0.5) * 1.6);      // тонкие линии прядей
		float keep = 1.0 - smoothstep(0.10, 0.35, fwidth(COLOR.g) * 9.0); // вдали гаснут
		col *= 1.0 - (smoothstep(0.55, 0.98, ln) * 0.13 - smoothstep(-0.6, -1.0, ln) * 0.10) * strand_amount * keep;
	}
	col *= mix(vec3(1.0), vec3(0.50, 0.42, 0.50), COLOR.b * ao_amount);
	col = mix(col, col * 1.45 + mix(vec3(0.05, 0.09, 0.14), vec3(0.05, 0.04, 0.03), smoothstep(0.12, 0.32, pale)), smoothstep(0.15, 0.75, 1.0 - COLOR.a + br * 0.5) * shine_amount);
	vec3 em = col * glow;
	if (glint > 0.0) {
		float g = dot(normalize(NORMAL), normalize(VIEW + vec3(0.15, 0.55, 0.0)));
		float spot = smoothstep(0.80, 0.93, g);
		float run = pow(max(sin(rest_p.x * 9.0 + rest_p.z * 7.0 + rest_p.y * 12.0 - TIME * 2.3), 0.0), 24.0);   // пробегает раз в пару секунд
		em += vec3(1.0, 0.97, 0.88) * (spot * 0.30 + run * 0.85) * glint;
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	EMISSION = em;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float b = brush3(rest_p * brush_scale * 1.6, normalize(obj_n));
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, mix(0.5, b, brush_amount), LIGHT_IS_DIRECTIONAL);
}
