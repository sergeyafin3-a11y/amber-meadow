shader_type spatial;
// Небесный купол с нарисованными облаками, дальними горами и звёздами.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D clouds_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D brush_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.27, 0.50, 0.78);
uniform vec3 low : source_color = vec3(0.85, 0.88, 0.82);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 cloud_dark : source_color = vec3(0.62, 0.67, 0.80);
uniform vec3 hills : source_color = vec3(0.55, 0.62, 0.72);
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);
uniform float night = 0.0;
uniform vec3 show_dir = vec3(0.0, 0.3, -1.0); // большое нарисованное солнце, когда героиня отдыхает
uniform float show_sun = 0.0;
varying vec3 dir;
float hh(float x) { return fract(sin(x * 91.7) * 4375.85); }
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	float az = atan(d.x, -d.z) / TAU; // 0 север
	float el = asin(clamp(d.y, -1.0, 1.0)) / (PI * 0.5);
	float br = texture(brush_tex, vec2(az * 6.0, el * 5.0)).r - 0.5;
	float fine = texture(brush_tex, vec2(az * 22.0, el * 30.0)).r - 0.5;
	vec3 col = mix(low, top, smoothstep(-0.02, 0.42, el + br * 0.07 + fine * 0.02));
	float sd = max(dot(d, normalize(sun_dir)), 0.0);
	col += sun_col * (pow(sd, 6.0) * 0.22 + pow(sd, 60.0) * 0.35) * (1.0 - night * 0.7);
	col = mix(col, vec3(1.0, 0.98, 0.9), smoothstep(0.9992, 0.9995, sd) * night);
	if (night > 0.01) {
		vec2 g = vec2(az * 150.0, el * 60.0); vec2 c = fract(g) - 0.5; vec2 id = floor(g);
		float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5);
		col += vec3(0.9, 0.92, 1.0) * step(0.93, h) * smoothstep(0.16, 0.02, length(c + vec2(h - 0.96, 0.2 - fract(h * 91.0) * 0.4) * 4.0 * vec2(1.0, 0.3))) * night * smoothstep(0.05, 0.3, el);
	}
	if (show_sun > 0.001) {
		vec3 s = normalize(show_dir); vec3 rt = normalize(cross(vec3(0.0, 1.0, 0.0), s)); vec3 uv3 = cross(s, rt); float dz = dot(d, s);
		vec2 q = vec2(-dot(d, rt), dot(d, uv3)) / max(dz, 0.05); float r0 = length(q); float px = max(fwidth(r0), 0.0004); float on = show_sun * step(0.2, dz);
		float low_s = smoothstep(0.26, 0.10, s.y);
		vec3 gold = mix(vec3(1.0, 0.89, 0.55), vec3(1.0, 0.66, 0.36), low_s);
		col = mix(col, gold, (exp(-r0 * r0 * 26.0) * 0.55 + exp(-r0 * 4.2) * 0.25) * on);
		float n = 14.0; float x = (atan(q.y, q.x) + TIME * 0.045) / TAU * n; float id = mod(floor(x + 0.5), n); float f = (x - floor(x + 0.5)) * TAU / n * r0;
		float len = (mod(id, 2.0) < 0.5 ? 0.046 : 0.026) * (0.85 + 0.3 * hh(id)); float al = (r0 - 0.062) / len;
		float w = 0.0075 * (1.0 - al * 0.62) * smoothstep(-0.05, 0.12, al) * smoothstep(1.05, 0.85, al) + (texture(brush_tex, q * 9.0 + id).r - 0.5) * 0.0025;
		float ray = smoothstep(px, -px, abs(f + sin(al * 3.0 + id) * 0.0016) - w) * step(0.0, al) * step(al, 1.05);
		col = mix(col, mix(gold, vec3(1.0, 0.95, 0.72), 0.35), ray * 0.9 * on);
		float edge = r0 + (texture(brush_tex, q * 5.0 + 0.4).r - 0.5) * 0.004;
		vec3 disc = mix(gold * vec3(1.0, 0.97, 0.9), vec3(1.0, 0.97, 0.80), smoothstep(0.055, 0.0, length(q + vec2(0.016, -0.018))) * 0.7);
		col = mix(col, disc, smoothstep(0.050 + px, 0.050 - px, edge) * on);
		col = mix(col, vec3(0.78, 0.44, 0.24), smoothstep(px * 1.4 + 0.0012, 0.0, abs(edge - 0.050)) * 0.5 * on);
	}
	vec4 c = textureLod(clouds_tex, vec2(az * 2.0 + 0.06 + TIME * 0.0006, 1.0 - clamp((el + 0.01) / 0.30, 0.0, 1.0)), 0.0);
	float inr = step(0.0, el + 0.01) * step(el, 0.285);
	vec3 cc = mix(cloud_dark, cloud_lit, smoothstep(0.22, 0.85, c.r + fine * 0.12));
	col = mix(col, cc, c.g * inr * 0.96);
	// дальние хребты
	float m1 = 0.035 + 0.05 * (texture(brush_tex, vec2(az * 3.0, 0.31)).r - 0.3) + fine * 0.004;
	float m2 = 0.015 + 0.05 * (texture(brush_tex, vec2(az * 5.0, 0.77)).r - 0.3) + fine * 0.004;
	col = mix(col, mix(hills, low, 0.45), smoothstep(m1 + 0.002, m1 - 0.002, el));
	col = mix(col, hills * (1.0 + br * 0.2), smoothstep(m2 + 0.002, m2 - 0.002, el));
	ALBEDO = col;
}
