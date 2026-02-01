extends ColorRect

func _ready():
	print("🎨 背景初始化")
	color = Color(0.02, 0.03, 0.1, 1.0)
	size = Vector2(5000, 5000)
	position = Vector2(-2500, -2500)
	z_index = -100
