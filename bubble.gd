extends Control

@onready var input = %Input
@onready var panel = %Panel
@onready var triangle = $Visuals/WhiteFill

var triangle_border: Polygon2D = null

func _ready():
	var empty = StyleBoxEmpty.new()
	input.add_theme_stylebox_override("normal", empty)
	input.add_theme_stylebox_override("read_only", empty)
	input.add_theme_stylebox_override("focus", empty)
	
	input.editable = false
	input.add_theme_color_override("font_readonly_color", Color.BLACK)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_border_width_all(2)
	style.border_color = Color.BLACK
	style.anti_aliasing = false
	panel.add_theme_stylebox_override("panel", style)

func set_text(t: String):
	if not is_inside_tree(): await ready
	input.text = t
	var font = input.get_theme_font("font")
	var f_size = input.get_theme_font_size("font_size")
	var text_size = font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, 350, f_size)
	
	# --- 抬升逻辑 ---
	# base_y 决定了气泡尖尖距离角色中心的高度
	var base_y = -100 
	
	panel.size = text_size + Vector2(40, 25)
	# 面板位置：x 居中，y 在尖尖上方
	panel.position = Vector2(-panel.size.x / 2, base_y - panel.size.y)
	
	_draw_triangle_with_border(base_y)

func _draw_triangle_with_border(target_y: float):
	# 如果黑边三角不存在，创建一个
	if triangle_border == null:
		triangle_border = Polygon2D.new()
		add_child(triangle_border)
	
	# 绘制黑边（大一点）
	triangle_border.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(0, 17)])
	triangle_border.color = Color.BLACK
	triangle_border.position = Vector2(0, target_y - 1)
	
	# 绘制白心
	triangle.position = Vector2(0, target_y)
	triangle.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 15)])
	triangle.color = Color.WHITE
	triangle.z_index = 1
