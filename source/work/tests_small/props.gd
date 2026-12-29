extends RefCounted
func run(t):
	var m = t.main; var G = m.get_node("/root/Game"); await t.wait(1); await t.talk([1]); await t.wait(1); await t.talk([1]); await t.calm()
	var o := Vector2(104, -36); m.player.place(o + Vector2(-8, -8)); var ks = OS.get_environment("KS").split(","); var i := 0
	for k in ks:
		var n = SagaThings.make(k, m); m.world.add_child(n); var p := o + Vector2(0, i * 0.0); n.position = m.valley._v(p); if n.has_meta("fly"): m.saga._fly(n, .35)
		if k == "table": for f in ["cloth", "cups", "flags", "lamp"]: m.saga._lay(n, f, 1.0)
		var d := 7.5 if k == "table" else 3.0 if k in ["kite", "branch", "track", "ribbon_ok", "nest", "lamp_ok", "sign"] else 1.9; m.view = {"eye": n.position + Vector3(.35, .55, 1) * d, "at": n.position + Vector3(0, .5 if d < 5 else .8, 0), "fov": 45}; await t.wait(1.2); await t.shot("/tmp/n/p_%s.png" % k); n.queue_free(); i += 1
