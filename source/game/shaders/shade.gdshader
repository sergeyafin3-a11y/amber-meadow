shader_type spatial;
// Видно только солнцу: в обычной камере (перспектива) сетка схлопнута, в карте теней (прямая проекция) стоит как есть.
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex() { if (PROJECTION_MATRIX[3][3] < 0.5) VERTEX = vec3(0.0); }
void fragment() { ALBEDO = vec3(0.0); }
