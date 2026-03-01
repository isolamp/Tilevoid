extends Control

@onready var input = %Input
@onready var panel = %Panel
@onready var triangle = $Visuals/WhiteFill

var triangle_border: Polygon2D = null

func _ready():
	# 样式初始化
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_border_width_all(2)
	style.border_color = Color.BLACK
	style.anti_aliasing = false
	panel.add_theme_stylebox_override("panel", style)
	
	input.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if input is Label:
		input.add_theme_color_override("font_color", Color.BLACK)

func set_text(t: String):
	if not is_inside_tree(): await ready
	
	# 同步 Global 配置
	var font = Global.chat_font
	var f_size = Global.font_size
	if font:
		input.add_theme_font_override("font", font)
	input.add_theme_font_size_override("font_size", f_size)
	
	input.text = t
	
	# 1. 精准测量文字区域
	var text_size = font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, 350, f_size)
	
	# 2. 回归你最原始的边距逻辑：文字宽高 + Vector2(40, 25)
	var final_panel_size = text_size + Vector2(40, 25)
	
	# 3. 强制设置 Panel 大小（现在 Panel 不是 Container 了，它会听话的）
	panel.size = final_panel_size
	
	# 4. 抬升位置计算
	var base_y = -100 
	panel.position = Vector2(-panel.size.x / 2, base_y - panel.size.y)
	
	_draw_triangle_with_border(base_y)

func _draw_triangle_with_border(target_y: float):
	if triangle_border == null:
		triangle_border = Polygon2D.new()
		triangle_border.antialiased = false
		add_child(triangle_border)
	
	triangle_border.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(0, 17)])
	triangle_border.color = Color.BLACK
	triangle_border.position = Vector2(0, target_y - 1)
	
	triangle.position = Vector2(0, target_y)
	triangle.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 15)])
	triangle.color = Color.WHITE
	triangle.antialiased = false
	triangle.z_index = 1
