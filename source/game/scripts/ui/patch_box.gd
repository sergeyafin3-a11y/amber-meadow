class_name PatchBox extends StyleBox
# 9-патч с текстурой двойного разрешения: края чёткие на больших экранах, середина повторяется без швов.
var tex: Texture2D
var mx := 80.0
var my := 80.0
var k := .5
var grow := 4.0
var mod := Color.WHITE
var tile := true
func _draw(ci: RID, r: Rect2) -> void:
	r = r.grow(grow); if r.size.x < 2 or r.size.y < 2: return
	var kk := minf(k, minf(r.size.x / (2 * mx + 2), r.size.y / (2 * my + 2)))
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0, Vector2(kk, kk), 0, r.position))
	var m := RenderingServer.NINE_PATCH_TILE_FIT if tile else RenderingServer.NINE_PATCH_STRETCH
	RenderingServer.canvas_item_add_nine_patch(ci, Rect2(Vector2.ZERO, r.size / kk), Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(), Vector2(mx, my), Vector2(mx, my), m, m, true, mod)
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)
func _get_draw_rect(r: Rect2) -> Rect2: return r.grow(grow + 2)
static func make(name: String, x: float, y: float, pad := Vector4(16, 10, 16, 10), g := 4.0, m := Color.WHITE) -> PatchBox:
	var b := PatchBox.new(); b.tex = load("res://art/ui/%s.png" % name); b.mx = x; b.my = y; b.grow = g; b.mod = m
	b.content_margin_left = pad.x; b.content_margin_top = pad.y; b.content_margin_right = pad.z; b.content_margin_bottom = pad.w
	return b
