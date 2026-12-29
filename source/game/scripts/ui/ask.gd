extends UIScreen
func build(a: Variant) -> void:
	var p := UIKit.box("Paper"); p.custom_minimum_size.x = 540; add_child(p); var v := UIKit.v(10); p.add_child(v)
	if a.i != "": var i := UIKit.icon(a.i, 84); v.add_child(i)
	v.add_child(UIKit.lab(a.t, 30, UIKit.INK, "head", true, 1)); v.add_child(UIKit.stitch())
	var l := UIKit.lab(a.h, 22, UIKit.INK, "text", true, 1); l.custom_minimum_size.x = 460; v.add_child(l); v.add_child(UIKit.gap(0, 4))
	var hb := UIKit.h(16); hb.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(hb)
	for i in a.o.size():
		var b := UIKit.btn(a.o[i], func(): close(i), "RedButton" if i == 0 else "Button"); hb.add_child(b)
		if i == (0 if a.o.size() > 2 else a.o.size() - 1): first = b
	await get_tree().process_frame
	UIKit.at(p, PRESET_CENTER); UIKit.pop(p)
func auto(i: int) -> void: close(i)
