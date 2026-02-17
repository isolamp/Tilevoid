extends ColorRect

var label_white: Label
var label_red: Label
var label_cyan: Label
var glitch_timer: float = 0.0
var grain_container: Control
var is_restarting: bool = false

func _ready():
	color = Color(0.05, 0.05, 0.05)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# 关键修复：确保 ColorRect 接收点击，同时不让子插件挡住
	mouse_filter = Control.MOUSE_FILTER_STOP
	
	grain_container = Control.new()
	grain_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grain_container.mouse_filter = Control.MOUSE_FILTER_IGNORE # 禁掉，防止挡住点击
	grain_container.modulate.a = 0.15
	add_child(grain_container)
	
	_setup_labels()
	
	# 改为 6 秒自动重启
	get_tree().create_timer(6.0).timeout.connect(_perform_restart)

func _setup_labels():
	label_red = _create_glitch_label(Color(1, 0, 0, 0.7))
	label_cyan = _create_glitch_label(Color(0, 1, 1, 0.7))
	label_white = _create_glitch_label(Color.WHITE)
	
	# 确保 Label 不拦截鼠标点击
	for l in [label_red, label_cyan, label_white]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _create_glitch_label(txt_color: Color) -> Label:
	var l = Label.new()
	l.text = "GAME OVER"
	var font_res = load("res://fonts/unifont.ttf")
	if font_res: l.add_theme_font_override("font", font_res)
	l.add_theme_font_size_override("font_size", 140)
	l.add_theme_color_override("font_color", txt_color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(l)
	return l

func _process(delta):
	size = get_viewport_rect().size
	var target_pos = (size - label_white.get_combined_minimum_size()) / 2.0
	label_white.global_position = target_pos
	
	glitch_timer += delta
	_update_crt_vibration(target_pos)
	_spawn_vertical_grain()
	
	if glitch_timer > randf_range(0.03, 0.07):
		glitch_timer = 0
		_spawn_vertical_bleed()
		if randf() > 0.9: _violent_v_shake()

func _update_crt_vibration(base_pos: Vector2):
	var time = Time.get_ticks_msec() / 1000.0
	var v_jitter = sin(time * 50.0) * 1.5
	var chromatic = sin(time * 20.0) * 8.0
	label_red.global_position = base_pos + Vector2(chromatic, v_jitter)
	label_cyan.global_position = base_pos + Vector2(-chromatic, -v_jitter)

func _spawn_vertical_grain():
	for i in range(2):
		var grain = ColorRect.new()
		grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grain.color = Color.WHITE if randf() > 0.5 else Color.GRAY
		grain.size = Vector2(randf_range(1, 3), randf_range(5, 40))
		grain.position = Vector2(randf() * size.x, randf() * size.y)
		grain_container.add_child(grain)
		get_tree().create_timer(0.03).timeout.connect(grain.queue_free)

func _spawn_vertical_bleed():
	var bleed = ColorRect.new()
	bleed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bleed.color = Color(randf(), randf(), randf(), randf_range(0.1, 0.4))
	bleed.size = Vector2(randf_range(1, 10), size.y)
	bleed.position = Vector2(randf() * size.x, 0)
	add_child(bleed)
	move_child(bleed, 1) # 放在黑背景上面
	
	var t = create_tween()
	t.tween_property(bleed, "modulate:a", 0.0, randf_range(0.05, 0.2))
	t.finished.connect(bleed.queue_free)

func _violent_v_shake():
	var t = create_tween()
	var offset = randf_range(50, 150)
	t.tween_property(label_white, "position:y", label_white.position.y + offset, 0.02)
	t.tween_property(label_white, "position:y", label_white.position.y - offset * 1.2, 0.02)
	t.tween_property(label_white, "position:y", (size.y - label_white.size.y) / 2.0, 0.02)

func _perform_restart():
	if is_restarting: return
	is_restarting = true
	if is_inside_tree():
		Global.is_restarting = true
		get_tree().change_scene_to_file("res://main_scene.tscn")

# 核心修复：直接使用这个虚函数处理全屏点击
func _gui_input(event):
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			_perform_restart()
