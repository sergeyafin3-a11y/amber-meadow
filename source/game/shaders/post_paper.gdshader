shader_type canvas_item;
// Бумага и мягкая виньетка: умножение, экран не читается, почти бесплатно.
render_mode blend_mul, unshaded;
uniform sampler2D brush_tex : repeat_enable, filter_linear_mipmap;
uniform float grain = 0.05;
uniform float vignette = 0.22;
uniform vec3 tint = vec3(1.0, 0.985, 0.95);
void fragment() {
	vec2 p = FRAGCOORD.xy;
	float g = texture(brush_tex, p / 230.0).r * 0.5 + fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453) * 0.5 - 0.5;
	vec2 q = (UV - vec2(0.5, 0.47)) * vec2(1.05, 1.1);
	float v = smoothstep(0.32, 0.86, length(q));
	COLOR = vec4(tint * (1.0 + g * grain) * mix(vec3(1.0), vec3(0.80, 0.74, 0.78), v * vignette / 0.22 * 0.75), 1.0);
}
