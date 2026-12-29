shader_type spatial;
// Листва, хвоя, трава, колосья, цветы. Карточки с пучками листьев, нормали смотрят наружу от кроны.
// COLOR.rgb*2 тон, COLOR.a сила ветра. UV2.x=1 цельный лист без текстуры, UV2.y=1 низкое растение: гнётся от игрока.
render_mode cull_disabled, ambient_light_disabled, specular_disabled, depth_draw_opaque;
#include "res://shaders/paint.gdshaderinc"
#include "res://shaders/cut.gdshaderinc"
global uniform float wind;

uniform sampler2D leaf_tex : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform sampler2D strokes : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec4 albedo : source_color = vec4(0.45, 0.55, 0.25, 1.0);
uniform vec4 ink : source_color = vec4(0.13, 0.12, 0.10, 1.0);
uniform float sway = 0.10;        // размах ветра, м
uniform float shake = 0.0;        // тряска (дерево толкнули)
uniform bool sq = false;            // слитая поверхность: COLOR.rgb = корень цвета
uniform float vary = 0.10;        // разброс тона между экземплярами

varying vec3 wn;
varying vec3 wp;
varying vec3 tint;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h1 = fract(sin(dot(floor(o.xz * 8.0), vec2(12.99, 78.23))) * 43758.5);
	float h2 = fract(h1 * 17.31);
	tint = vec3(1.0 + (h1 - 0.5) * vary * 1.6, 1.0 + (h1 - 0.5) * vary + (h2 - 0.5) * vary, 1.0 + (h2 - 0.5) * vary * 2.0);
	float a = COLOR.a; float t = TIME;
	float gust = 0.55 + 0.45 * sin(t * 0.6 + dot(w.xz, vec2(0.09, 0.06)));
	vec2 d = vec2(sin(t * 1.7 + w.x * 0.8 + w.z * 0.5 + w.y * 0.5), cos(t * 1.3 + w.z * 0.9 + w.x * 0.4));
	d = (d * 0.6 + vec2(0.7, 0.25)) * gust * sway * wind * a;
	d += vec2(sin(t * 31.0 + w.y * 3.0), cos(t * 27.0 + w.y * 2.0)) * shake * a;
	if (UV2.y > 0.0) {
		float near = step(abs(player_pos.y - o.y), 2.5); float h = max(w.y - o.y, 0.0);
		if (UV2.y < 0.55) { // подсолнух: стебель целиком клонится от корня, форма цветка не меняется
			vec2 q = o.xz - player_pos.xz; float r = length(q);
			float lean = (1.0 - smoothstep(0.2, 1.0, r)) * smoothstep(0.0, 0.12, r) * 0.42 * near;
			vec2 u = q / max(r, 0.05); float s = sin(lean), c = cos(lean); float al = dot(w.xz - o.xz, u);
			w.xz += u * (al * (c - 1.0) + h * s); w.y += h * (c - 1.0) - al * s;
		} else { // куст травы или цветов: край уступает дорогу и чуть приминается
			vec2 q = w.xz - player_pos.xz; float r = length(q);
			float k = (1.0 - smoothstep(0.0, 1.3, r)) * UV2.y * a * near;
			d += q / max(r, 0.25) * k * 0.24; w.y -= k * 0.35 * min(h, 1.0);
		}
	}
	w.xz += d;
	wn = normalize((MODEL_NORMAL_MATRIX * NORMAL));
	wp = w; CUT_VERTEX
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	if (cut_hide(VERTEX, wp.y, 0.7, FRAGCOORD.xy)) discard;
	vec4 tx = vec4(vec3(0.60), 1.0);
	if (UV2.x < 0.5) {
		tx = texture(leaf_tex, UV);
		vec2 dx = dFdx(UV) * 1024.0; vec2 dy = dFdy(UV) * 1024.0;
		float mip = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
		float k = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)); // карточка ребром к камере исчезает
		if (tx.a * (1.0 + mip * 0.28) < mix(1.05, 0.5, smoothstep(0.08, 0.32, k))) discard;
	}
	vec3 base = albedo.rgb * (sq ? COLOR.rgb * COLOR.rgb : COLOR.rgb * 2.0) * tint;
	float b = texture(strokes, wp.xz * 0.21 + wp.y * 0.17).r - 0.5;
	float t = tx.r * 1.65;                       // 0.6 ~ нейтрально
	vec3 col = base * mix(vec3(t), vec3(t * t, t, t * mix(t, 1.0, 0.6)), 0.35);
	col = mix(col, col * vec3(1.16, 1.10, 0.86), smoothstep(0.0, 0.25, b) * 0.7);
	col = mix(col, col * vec3(0.76, 0.84, 0.94), smoothstep(0.0, -0.25, b) * 0.7);
	ALBEDO = clamp(col, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn), 0.0)).xyz);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}

void light() {
	float b = texture(strokes, wp.xz * 0.45 + wp.y * 0.38).r;
	float at = mix(1.0, ATTENUATION, 0.72);
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, at, LIGHT_COLOR / PI, b * 1.6 - 0.3, LIGHT_IS_DIRECTIONAL);
	// просвет сквозь листья на солнечной кромке
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(0.22, 0.2, 0.05) * pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * ATTENUATION;
}
