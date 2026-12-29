class_name Shade extends MeshInstance3D
# Невидимые шея и плечи, которые видны только в тени. Чтобы они не затеняли самого человека, стоят чуть дальше него по лучу солнца: на земле тень та же.
var base := Vector3.ZERO
func _process(_dt: float) -> void: global_position = get_parent().global_transform * base + Look.sun_dir * .42
