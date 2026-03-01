extends CanvasLayer

func _ready():
	layer = -100
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.1, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# 连接视口大小改变信号，确保背景始终覆盖全屏
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func _on_viewport_size_changed():
	# 重新设置背景尺寸以适应新的视口大小
	for child in get_children():
		if child is ColorRect:
			child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
