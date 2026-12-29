shader_type spatial;
// Земля: цвет карты берётся в центре каждого мазка, поэтому любые границы сложены из мазков кисти.
render_mode world_vertex_coords, cull_back, ambient_light_disabled, specular_disabled;
#include "res://shaders/ground.gdshaderinc"
uniform sampler2D stroke_tex : repeat_enable, filter_linear_mipmap; // RG смещение к центру мазка, B яркость, A щетина
uniform sampler2D straw_tex : repeat_enable, filter_linear_mipmap;  // R соломины, G тень под ними, B трава, A земля
varying vec3 wp;
varying vec3 wn;
varying float sun_open;

void vertex() {
	float h = ground_h(VERTEX.xz);
	VERTEX.y = h - COLOR.r * 4.0;
	wp = VERTEX; wn = ground_n(VERTEX.xz);
	NORMAL = wn;
	sun_open = clouds_over(VERTEX.xz, TIME);
}

void fragment() {
	vec2 p = wp.xz; vec3 n = normalize(wn);
	vec2 px = dFdx(p), py = dFdy(p);
	float big = texture(brush_tex, p / 41.0).r;
	// на склонах мазки идут наискось, на ровном лежат как трава на ветру
	float sl = smoothstep(0.10, 0.22, 1.0 - n.y + (big - 0.5) * 0.12);
	mat2 r1 = mat2(vec2(0.62, 0.78), vec2(-0.78, 0.62));
	vec4 st = texture(stroke_tex, p / 5.0);
	vec4 sb = texture(stroke_tex, (r1 * p) / 6.3 + 0.37);
	vec2 off = mix((st.rg - 0.5) * 1.6, ((sb.rg - 0.5) * 2.016) * r1, step(0.5, sl));
	st = mix(st, sb, step(0.5, sl));
	vec2 uv = ground_uv(p + off), dx = px / G_SIZE, dy = py / G_SIZE;
	vec3 base = textureGrad(color_tex, uv, dx, dy).rgb;
	vec4 ctl = textureGrad(ctl_tex, uv, dx, dy);
	vec2 trk = track_at(p + off * 0.7);
	base = mix(base, vec3(0.775, 0.595, 0.42), smoothstep(0.3, 0.6, trk.r));
	base = mix(base, vec3(0.43, 0.30, 0.20), smoothstep(0.3, 0.7, trk.g));
	ctl.rg = mix(ctl.rg, vec2(0.0, 1.0), smoothstep(0.3, 0.6, trk.r));
	// мазок: своя яркость и чуть свой оттенок
	float v = st.b - 0.5;
	base *= 1.0 + v * 0.30;
	base = mix(base, base * vec3(1.02, 1.0, 0.86), clamp(-v * 1.6, 0.0, 1.0));
	base *= 1.0 + (st.a - 0.5) * 0.35;
	// мелкий рисунок, две раскладки, чтобы не видно было повтора
	mat2 r2 = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
	vec4 s1 = texture(straw_tex, p / 4.0), s2 = texture(straw_tex, (r2 * p) / 4.9 + 0.31);
	vec4 s = mix(s1, s2, smoothstep(0.44, 0.56, texture(brush_tex, p / 17.0 + 0.4).r));
	float cover = smoothstep(0.30, 0.62, texture(brush_tex, p * vec2(0.5, 1.0) / 13.0).r + 0.06); // где солома гуще
	vec3 deep = base * vec3(0.62, 0.57, 0.50);
	vec3 strand = mix(base * vec3(0.92, 0.89, 0.76), base * 1.16 + vec3(0.09, 0.08, 0.01), smoothstep(0.25, 0.85, s.r));
	vec3 straw = mix(mix(base * 0.95, deep, 0.55 * cover + 0.18), strand, smoothstep(0.06, 0.2, s.r) * mix(0.5, 1.0, cover));
	straw *= 1.0 - 0.22 * s.g;
	vec3 grass = mix(base * vec3(0.86, 0.88, 0.84), mix(base * 0.98, base * vec3(1.18, 1.2, 0.98) + vec3(0.02, 0.03, 0.0), smoothstep(0.3, 0.85, s.b)), smoothstep(0.1, 0.25, s.b));
	vec3 dirt = base * (1.0 + (s.a - 0.5) * 0.62);
	vec3 col = mix(grass, straw, smoothstep(0.35, 0.65, ctl.r + (s.g - 0.3) * 0.25));
	col = mix(col, dirt, smoothstep(0.35, 0.7, ctl.g));
	// скала: слоистые мазки и вертикальные трещины
	vec2 rp = vec2(p.x + p.y * 0.8, wp.y);
	vec4 rs = texture(stroke_tex, vec2(rp.x, rp.y * 1.7) / 9.0);
	float cr = texture(brush_tex, vec2(rp.x / 7.0, rp.y / 60.0)).r;
	float band = texture(brush_tex, vec2(rp.x / 160.0, rp.y / 11.0)).r;
	vec3 rock = mix(vec3(0.44, 0.15, 0.07), vec3(0.80, 0.42, 0.22), smoothstep(0.3, 0.7, band * 0.6 + rs.b * 0.4));
	rock *= mix(0.62, 1.1, smoothstep(0.33, 0.5, cr)) * (1.0 + (rs.a - 0.5) * 0.5);
	float steep = 1.0 - n.y + (rs.b - 0.5) * 0.10;
	col = mix(col, rock, max(smoothstep(0.30, 0.38, steep) * smoothstep(-90.0, -97.0, p.y), smoothstep(0.35, 0.6, ctl.b) * smoothstep(0.12, 0.2, steep)));
	col = mix(col, col * vec3(0.62, 0.6, 0.62), ctl.a);
	ALBEDO = clamp(col, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}

void light() {
	float b = texture(brush_tex, wp.xz * vec2(0.7, 1.3)).r;
	float at = LIGHT_IS_DIRECTIONAL ? ATTENUATION * sun_open : ATTENUATION;
	// в тени охра уходит в синеву, как в живописи
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += vec3(0.0, 0.014, 0.05) * (1.0 - at) / max(ALBEDO, vec3(0.05)) * LIGHT_COLOR.r / PI;
	DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, at, LIGHT_COLOR / PI, b, LIGHT_IS_DIRECTIONAL);
}
