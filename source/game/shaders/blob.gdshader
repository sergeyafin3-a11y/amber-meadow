shader_type spatial;
// Дальние деревья: простые комки с мазками.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://shaders/paint.gdshaderinc"
uniform vec4 albedo : source_color = vec4(0.5, 0.57, 0.27, 1.0);
uniform vec4 trunk : source_color = vec4(0.4, 0.3, 0.2, 1.0);
uniform float trunk_h = 2.0;
varying vec3 p;
varying vec3 on;
varying float tint;
varying float hh;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; on = NORMAL; hh = VERTEX.y; vec3 o = MODEL_MATRIX[3].xyz; tint = fract(o.x * 0.37 + o.z * 0.73); }
void fragment() {
	float b = brush3(p * 0.45, on) - 0.5;
	vec3 c = albedo.rgb * (0.84 + 0.32 * tint) * mix(vec3(1.0), vec3(1.12, 0.98, 0.8), fract(tint * 7.0) * 0.6);
	c *= 1.0 + smoothstep(-0.05, 0.05, b) * 0.22 - 0.1;
	ALBEDO = hh < trunk_h ? trunk.rgb : c;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() { DIFFUSE_LIGHT += paint_light(ALBEDO, NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR / PI, brush3(p * 0.7, on), LIGHT_IS_DIRECTIONAL); }
