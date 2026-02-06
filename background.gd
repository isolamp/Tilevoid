extends CanvasLayer

func _ready():
	layer = -100
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.1, 1.0)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.offset_right = 0
	bg.offset_bottom = 0
	add_child(bg)
