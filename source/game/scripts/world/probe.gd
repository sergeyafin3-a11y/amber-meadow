extends Node
# Замер: что сколько стоит в кадре. eval main.world.probe()
func run(w) -> void:
	var f := func():
		for i in 3: await RenderingServer.frame_post_draw
		return [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	var base: Array = await f.call(); print("## всё ", base)
	var g := {}
	for c in w.scatter.get_children():
		var n: String = c.get_meta("n", "windmill"); n = "деревья" if n in w.scatter.BLOB else "дома" if w.scatter.FAR.get(n, 70) == 0 else "мелочь"; if not g.has(n): g[n] = []
		g[n].append(c)
	g["трава"] = [w.turf]; g["звери"] = [w.fauna]; g["лошади и люди"] = w.main.get_children().filter(func(c): return c is Node3D and c != w)
	for n in g:
		var on: Array = g[n].filter(func(c): return c.visible)
		for c in on: c.visible = false
		var r: Array = await f.call()
		for c in on: c.visible = true
		if base[1] - r[1] > 5 or base[0] - r[0] > 8000: print("## ", n, " треуг ", base[0] - r[0], " вызовов ", base[1] - r[1])
	w.sun.shadow_enabled = false; print("## без теней ", await f.call()); w.sun.shadow_enabled = true; print("## конец"); queue_free()
