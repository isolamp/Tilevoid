extends CanvasLayer
func _ready():
	layer = -100
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.1, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
