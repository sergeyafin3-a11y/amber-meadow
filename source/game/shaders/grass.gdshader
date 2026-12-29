shader_type spatial;
// Трава, колосья, цветы. Плитки ездят за камерой, а густота, высота и цвет берутся с карты по месту.
render_mode world_vertex_coords, cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D veg_tex : filter_linear, repeat_disable; // короткая, высокая, цветы, пшеница
uniform int layer = 0;
uniform vec2 focus = vec2(0.0);
uniform float reach = 34.0;
uniform float base_n = 1.0; // какая доля травинок остаётся вдали; лишние плавно уходят в землю, а не пропадают плиткой
uniform vec3 mow = vec3(0.0); // прудик: x, z, радиус без травы
global uniform vec3 player_pos;
global uniform float wind;
varying vec3 v_col;
varying vec3 v_n;
varying float sun_open;
varying float v_b;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 r = root.xz;
	vec4 veg = textureLod(veg_tex, ground_uv(r), 0.0);
	float dens = layer == 0 ? veg.r : (layer == 1 ? veg.g : (layer == 2 ? veg.b : veg.a));
	dens *= 1.0 - smoothstep(0.15, 0.4, track_at(r).r);
	dens *= mow.z > 0.0 ? smoothstep(mow.z - 0.1, mow.z + 0.5, distance(r, mow.xy)) : 1.0;
	float id = hash(floor(r * 23.0) + 7.0), id2 = hash(floor(r * 31.0) - 3.0);
	float show = step(id, dens) * (1.0 - smoothstep(reach - 7.0, reach, distance(r, focus) + id2 * 3.0));
	vec3 d = VERTEX - root; d.y = VERTEX.y;
	float k = COLOR.r;
	float away_f = distance(r, focus); show *= 1.0 - step(base_n, root.y * 100.0) * smoothstep(4.0, 9.0, away_f);
	float grow = show * mix(0.72, 1.25, id2) * mix(0.75, 1.1, dens);
	d *= grow; d.xz *= mix(1.0, 1.35, smoothstep(5.0, 12.0, away_f)); // вдали реже, зато шире
	if (layer == 2) d *= mix(1.0, 1.5, smoothstep(16.0, 36.0, distance(root, CAMERA_POSITION_WORLD))); // дальние цветы не мельче точки экрана, иначе рябят
	// ветер волнами
	float gust = textureLod(brush_tex, r / 38.0 - vec2(TIME * 0.045, TIME * 0.012), 2.0).r;
	float sway = (gust - 0.42) * 2.4 + 0.35 * sin(TIME * 2.3 + r.x * 1.7 + r.y * 1.1 + COLOR.g * 5.0);
	d.xz += vec2(1.0, 0.25) * sway * wind * k * k * (layer == 0 ? 0.05 : 0.13) * (layer == 2 ? 1.0 - 0.7 * smoothstep(14.0, 30.0, distance(root, CAMERA_POSITION_WORLD)) : 1.0);
	vec2 away = r - player_pos.xz; float pd = length(away);
	float push = (1.0 - smoothstep(0.35, 1.15, pd)) * step(abs(player_pos.y - ground_h(r)), 1.2);
	d.xz += (away / max(pd, 0.05)) * push * k * 0.38; d.y *= 1.0 - push * 0.5;
	VERTEX = vec3(r.x, ground_h(r), r.y) + d;
	v_n = normalize(mix(ground_n(r), vec3(0.0, 1.0, 0.0), 0.3));
	vec3 base = textureLod(color_tex, ground_uv(r), 0.0).rgb;
	float straw = textureLod(ctl_tex, ground_uv(r), 0.0).r;
	vec3 tip = mix(base * vec3(1.16, 1.24, 0.92) + vec3(0.02, 0.035, 0.0), base * 1.13 + vec3(0.11, 0.075, 0.01), straw);
	vec3 low = base * mix(0.84, 0.76, straw);
	if (layer == 1) { tip = mix(tip, vec3(0.93, 0.74, 0.36), (0.35 + 0.35 * id2) * mix(0.45, 1.0, straw)); low = mix(low, base * vec3(0.72, 0.62, 0.46), 0.6); }
	if (layer == 3) { tip = mix(vec3(0.95, 0.74, 0.33), vec3(0.88, 0.62, 0.25), id2); low = vec3(0.62, 0.44, 0.18); }
	v_col = mix(low, tip, k) * (0.86 + 0.28 * COLOR.g) * (1.0 + (gust - 0.5) * 0.5 * k);
	if (COLOR.b > 0.5 && layer == 2) {
		float t = hash(floor(r / 5.0) + 11.0) * 0.75 + id * 0.25;
		vec3 pet = t < 0.27 ? vec3(0.98, 0.95, 0.87) : (t < 0.45 ? vec3(0.95, 0.76, 0.22) : (t < 0.62 ? vec3(0.44, 0.50, 0.82) : (t < 0.8 ? vec3(0.86, 0.33, 0.22) : vec3(0.83, 0.55, 0.72))));
		v_col = COLOR.b > 0.9 ? pet * (0.82 + 0.25 * COLOR.g) : (t < 0.27 ? vec3(0.93, 0.68, 0.18) : pet * 0.5);
	}
	v_b = COLOR.g; sun_open = clouds_over(r, TIME);
}

void fragment() {
	ALBEDO = clamp(v_col, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(v_n, 0.0)).xyz);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}

void light() {
	float at = LIGHT_IS_DIRECTIONAL ? ATTENUATION * sun_open : ATTENUATION;
	// в тени охра уходит в синеву, как в живописи
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += vec3(0.0, 0.014, 0.05) * (1.0 - at) / max(ALBEDO, vec3(0.05)) * LIGHT_COLOR.r / PI;
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, at, LIGHT_COLOR / PI, 0.3 + 0.4 * v_b, LIGHT_IS_DIRECTIONAL);
}
