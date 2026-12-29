// Общий «живописный» свет: мягкая граница света и тени, тёплый свет, прохладная тень.
global uniform vec4 shadow_tint;   // цвет тени (день/вечер меняет Game)
global uniform float rim_power;    // сила контрового света
uniform sampler2D brush_tex : source_color, repeat_enable, filter_linear_mipmap; // серый шум мазков, ~0.5 в среднем

// Мазки по трём осям; p в метрах, n нормаль
float brush3(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(3.0)); w /= (w.x + w.y + w.z);
	return texture(brush_tex, p.zy).r * w.x + texture(brush_tex, p.xz).r * w.y + texture(brush_tex, p.xy).r * w.z;
}

vec3 paint_light(vec3 albedo, vec3 n, vec3 l, vec3 v, float atten, vec3 light_col, float brush, bool directional) {
	float ndl = dot(n, l) * 0.5 + 0.5;
	float e = (brush - 0.5) * 0.16;
	if (directional) {
		float lit = smoothstep(0.44, 0.62, ndl + e) * smoothstep(0.15, 0.75, atten + e);
		float hi = smoothstep(0.80, 0.98, ndl + e) * atten;
		vec3 c = mix(shadow_tint.rgb * 0.55, light_col, lit) + light_col * hi * 0.12;
		float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0) * lit * rim_power;
		return c + light_col * rim;
	}
	return light_col * smoothstep(0.35, 0.8, ndl + e) * atten;
}
