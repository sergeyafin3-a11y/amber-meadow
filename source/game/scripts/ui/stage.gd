class_name UIStage extends TextureRect
# Живая сценка внутри интерфейса: герой, лошадь или портрет. Тянешь мышью, она поворачивается.
var vp := SubViewport.new()
var pivot := Node3D.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var model: Node3D
var ap: AnimationPlayer
var yaw := 0.0
var spin := true
var res := 1.0
var _view := [Vector3(0, .9, 0), 5.0, 0.0]
var _look := Vector3(0, .9, 0)
var _dist := 5.0
var _drag := false
var _vel := 0.0
var _back := 0.0
var _oneshot := 0.0
func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE; stretch_mode = TextureRect.STRETCH_SCALE
	vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.size = Vector2i(64, 64); vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp); vp.add_child(pivot); vp.add_child(cam); vp.add_child(sun); cam.fov = 26; cam.near = .1
	sun.rotation_degrees = Vector3(-38, 34, 0); sun.light_color = Color(1, .93, .8); sun.light_energy = 1.25
	texture = vp.get_texture()
func _ready() -> void: resized.connect(_fit); _fit()
func _fit() -> void:
	var k := clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 2.0) * res
	vp.size = Vector2i((size * k).max(Vector2(8, 8)))
func view(look: Vector3, dist: float, pitch := 4.0, now := false) -> void:
	_view = [look, dist, pitch]
	if now: _look = look; _dist = dist
func put(m: Node3D, y := 0.0) -> void:
	if model: pivot.remove_child(model); model.queue_free()
	model = m; pivot.add_child(m); yaw = y; ap = Look.anim(m); play("idle"); _oneshot = 0
func play(c: String, sec := 0.0, spd := 1.0) -> void:
	if ap and ap.has_animation(c): ap.play(c, .2); ap.speed_scale = spd; _oneshot = sec
func hero(me: Dictionary, y := .25) -> void: put(Hero.build(me), yaw if model else y)
func horse(look: Dictionary, y := .9, foal := false) -> void:
	if model and model.has_meta("horse"): Look.horse(model, look); return
	var m: Node3D = load("res://art/models/%s.glb" % ("foal" if foal else "horse")).instantiate(); m.scale = Vector3.ONE * (.74 if foal else 1.0); Look.dress(m); Look.horse(m, look); m.set_meta("horse", true); put(m, y); view(Vector3(0, 1.0, 0), 7.4, 6, true)
func portrait(who: String) -> void: # голова жителя крупно, точно такой же, как в мире: в шляпе и в своей одежде
	var m: Node3D = load("res://art/models/%s.glb" % who).instantiate(); Look.dress(m); Npc.size(m, who); put(m, -.32); spin = false
	head_view(m, 1.95 if who in ["tihon", "maya", "asya", "gordey"] else 1.7)
func head_view(m: Node3D, dist: float, now := true) -> void:
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var b := sk.find_bone("Head"); var y := 1.45
	if b >= 0: y = (sk.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_rest(b)).origin.y * sk.get_parent().scale.y * m.scale.y
	view(Vector3(0, y + .10, 0), dist, 2, now)
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if _oneshot > 0: _oneshot -= dt; if _oneshot <= 0: play("idle")
	if not _drag: yaw += _vel * dt; _vel = lerpf(_vel, 0, 1 - exp(-4 * dt))
	pivot.rotation.y = yaw
	var k := 1 - exp(-6 * dt); _look = _look.lerp(_view[0], k); _dist = lerpf(_dist, _view[1], k)
	var p := deg_to_rad(_view[2]); cam.look_at_from_position(_look + Vector3(0, sin(p), cos(p)) * _dist, _look)
func _gui_input(e: InputEvent) -> void:
	if not spin: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _drag = e.pressed; accept_event()
	elif e is InputEventMouseMotion and _drag: yaw += e.relative.x * .011; _vel = e.velocity.x * .004; accept_event()
func turn(to := .35) -> void: # полный оборот и снова лицом к нам
	_vel = 0; yaw = wrapf(yaw - to, -PI, PI) + to - TAU; create_tween().tween_property(self, "yaw", to, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
