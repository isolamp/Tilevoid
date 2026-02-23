extends CanvasLayer

var edge_glow_top: TextureRect
var edge_glow_bottom: TextureRect
var time_passed: float = 0.0

func _ready():
	layer = -100
	
	# 1. 基础底色
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.1, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# 2. 创建环境光
	edge_glow_top = _create_glow(true)
	edge_glow_bottom = _create_glow(false)

func _create_glow(is_top: bool) -> TextureRect:
	var tex_rect = TextureRect.new()
	add_child(tex_rect)
	
	# 设置布局
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.custom_minimum_size.y = 300.0
	
	if is_top:
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	else:
		tex_rect.anchor_top = 1.0
		tex_rect.anchor_bottom = 1.0
		tex_rect.anchor_left = 0.0
		tex_rect.anchor_right = 1.0
		tex_rect.offset_top = -300.0
		tex_rect.offset_bottom = 0.0

	# 创建渐变纹理
	var grad = GradientTexture2D.new()
	grad.fill_from = Vector2(0.5, 0.0 if is_top else 1.0)
	grad.fill_to = Vector2(0.5, 1.0 if is_top else 0.0)
	
	var g_res = Gradient.new()
	# 使用你确认过的 0.04 极低透明度
	g_res.set_color(0, Color(1, 1, 1, 0.04))
	g_res.set_color(1, Color(1, 1, 1, 0.0))
	g_res.offsets = PackedFloat32Array([0.0, 0.9])
	
	grad.gradient = g_res
	tex_rect.texture = grad
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	
	return tex_rect

func _process(delta):
	time_passed += delta
	
	# 使用认可的慢速呼吸算法：频率 1.2
	var glow_pulse = (sin(time_passed * 1.2) * 0.5 + 0.5) * 1.0 + (randf() * 0.02)
	
	if edge_glow_top:
		edge_glow_top.modulate.a = glow_pulse
	if edge_glow_bottom:
		edge_glow_bottom.modulate.a = glow_pulse
