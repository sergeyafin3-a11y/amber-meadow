// Просвет вокруг героя: всё высокое между камерой и героем растворяется мелким зерном. CUT_VERTEX в vertex(), cut_hide() в fragment().
global uniform vec3 player_pos;
global uniform float cut_low; // выше этого над землёй растворять можно; когда камера подъехала к делу, порог выше
varying flat vec4 cut_p;   // герой в пространстве камеры, w = 1 если просвет нужен (игровая камера сверху, не тень)
varying flat float cut_y;
// внутри vertex(): переменные varying можно менять только там, поэтому макрос
#define CUT_VERTEX cut_p = vec4((VIEW_MATRIX * vec4(player_pos + vec3(0.0, 1.0, 0.0), 1.0)).xyz, (!IN_SHADOW_PASS && INV_VIEW_MATRIX[2].y > 0.4) ? 1.0 : 0.0); cut_y = player_pos.y;
bool cut_hide(vec3 v, float wy, float low, vec2 frag) {
	if (cut_p.w < 0.5 || wy < cut_y + cut_low) return false;
	float t = dot(v, cut_p.xyz) / dot(cut_p.xyz, cut_p.xyz);
	float k = smoothstep(4.5, 7.5, -v.z);                                    // вплотную к камере
	if (wy > cut_y + low && t > 0.02 && t < 1.0 - 1.0 / length(cut_p.xyz)) {
		vec3 d = v / t - cut_p.xyz; k = min(k, smoothstep(1.2, 2.0, length(d * vec3(0.85, 0.75, 0.85))));
	}
	return k < 0.99 && k < fract(52.9829189 * fract(dot(floor(frag), vec2(0.06711056, 0.00583715)))) + 0.01;
}
