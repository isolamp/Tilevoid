extends Control

signal text_updated(new_text)

@onready var canvas = $Canvas
@onready var page_container = %PageContainer

var _pages: Array[Control] = []
var _current_page_index: int = 0
var _is_input_mode: bool = false
var _touch_start_pos: Vector2

# 预加载字体
var pixel_font = load("res://fonts/unifont.ttf")

func _ready():
	canvas.visible = false
	_add_new_page()
	get_window().size_changed.connect(_on_window_resized)

func _on_window_resized():
	if _is_input_mode:
		_adjust_layout_for_keyboard()

func set_text(t: String):
	var edit = _get_current_editor()
	if edit:
		if edit.text.strip_edges() != "" and edit.text != t:
			_add_new_page(t)
			_go_to_page(_pages.size() - 1)
		else:
			edit.text = t

func _get_current_editor() -> TextEdit:
	if _current_page_index < _pages.size():
		return _pages[_current_page_index].find_child("Editor")
	return null

func _add_new_page(initial_text: String = ""):
	var page = ColorRect.new()
	page.color = Color.BLACK
	page.set_anchors_preset(Control.PRESET_FULL_RECT)

	var v_box = VBoxContainer.new()
	v_box.name = "Layout"
	v_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	v_box.add_theme_constant_override("separation", 0)

	var info = Label.new()
	info.name = "Info"
	info.text = "--- TERMINAL PAGE " + str(_pages.size() + 1) + " ---"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pixel_font: info.add_theme_font_override("font", pixel_font)
	info.add_theme_font_size_override("font_size", 24)
	v_box.add_child(info)

	var edit = TextEdit.new()
	edit.name = "Editor"
	edit.text = initial_text
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	
	if pixel_font: 
		edit.add_theme_font_override("font", pixel_font)
		edit.add_theme_constant_override("line_spacing", 8)
	
	edit.add_theme_font_size_override("font_size", 32)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("caret_color", Color.WHITE)
	edit.context_menu_enabled = false
	edit.scroll_past_end_of_file = true
	edit.caret_blink = true

	var edit_style = StyleBoxFlat.new()
	edit_style.bg_color = Color.BLACK
	edit_style.content_margin_left = 20
	edit_style.content_margin_right = 20
	edit.add_theme_stylebox_override("normal", edit_style)
	edit.add_theme_stylebox_override("focus", edit_style)
	v_box.add_child(edit)

	# --- 底部菜单栏：在按钮下层加纯黑矩形 ---
	var menu_panel = PanelContainer.new()
	var menu_bg = StyleBoxFlat.new()
	menu_bg.bg_color = Color.BLACK  # 按钮区域的纯黑背景
	menu_panel.add_theme_stylebox_override("panel", menu_bg)
	v_box.add_child(menu_panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 40) 
	menu_panel.add_child(margin)

	var grid = GridContainer.new()
	grid.columns = 3 
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 20)
	margin.add_child(grid)

	var btns_data = ["SELECT", "COPY", "PASTE", "CLEAR", "EXIT"]
	var callbacks = {
		"SELECT": func(): edit.select_all(),
		"COPY": func(): DisplayServer.clipboard_set(edit.get_selected_text()),
		"PASTE": func(): edit.insert_text_at_caret(DisplayServer.clipboard_get()),
		"CLEAR": func(): edit.text = "",
		"EXIT": exit_input_mode
	}

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color.BLACK
	btn_style.draw_center = true
	btn_style.set_border_width_all(0)

	var btn_pressed = btn_style.duplicate()
	btn_pressed.set_border_width_all(2)
	btn_pressed.border_color = Color.WHITE

	for b_name in btns_data:
		var b = Button.new()
		b.text = b_name
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 80) 
		
		if pixel_font: b.add_theme_font_override("font", pixel_font)
		b.add_theme_font_size_override("font_size", 32) 
		b.add_theme_color_override("font_color", Color.WHITE)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER

		b.add_theme_stylebox_override("normal", btn_style)
		b.add_theme_stylebox_override("hover", btn_style)
		b.add_theme_stylebox_override("pressed", btn_pressed)
		b.add_theme_stylebox_override("focus", btn_style)
		
		b.pressed.connect(callbacks[b_name])
		grid.add_child(b)

	# 补全 3x3 网格的占位符（虽然目前是 5 个按钮，加一个占位符对齐）
	var placeholder = Control.new()
	grid.add_child(placeholder)

	page.add_child(v_box)
	page_container.add_child(page)
	_pages.append(page)
	return page

func _adjust_layout_for_keyboard():
	if not canvas.visible: return
	var v_size = get_viewport_rect().size
	var visible_rect = get_viewport().get_visible_rect()
	var diff = v_size.y - visible_rect.size.y
	for page in _pages:
		if is_instance_valid(page):
			var layout = page.get_node("Layout")
			layout.offset_bottom = -diff

func enter_input_mode():
	_is_input_mode = true
	canvas.show()
	_adjust_layout_for_keyboard()
	get_tree().create_timer(0.1).timeout.connect(func():
		var edit = _get_current_editor()
		if edit: edit.grab_focus()
		_adjust_layout_for_keyboard()
	)

func exit_input_mode():
	_is_input_mode = false
	canvas.hide()
	DisplayServer.virtual_keyboard_hide()

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed: _touch_start_pos = event.position
		else: _handle_swipe(event.position - _touch_start_pos)

func _handle_swipe(vec: Vector2):
	if abs(vec.x) < 80: return
	if vec.x < -80: _execute_current_and_next()
	elif vec.x > 80: _go_to_page(_current_page_index - 1)

func _execute_current_and_next():
	var edit = _get_current_editor()
	if not edit: return
	var code = edit.text.strip_edges()
	if code != "":
		_run_script(code)
		text_updated.emit(code)
	if _current_page_index == _pages.size() - 1:
		_add_new_page()
	_go_to_page(_current_page_index + 1)

func _go_to_page(idx: int):
	idx = clampi(idx, 0, _pages.size() - 1)
	_current_page_index = idx
	var target_x = -idx * get_viewport_rect().size.x
	create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).tween_property(page_container, "position:x", target_x, 0.3)

func _run_script(code: String):
	var script = GDScript.new()
	script.source_code = "func run():\n" + code.indent("\t")
	if script.reload() == OK:
		var obj = RefCounted.new()
		obj.set_script(script)
		if obj.has_method("run"): obj.run()

func _input(event):
	if _is_input_mode and event.is_action_pressed("ui_cancel"):
		exit_input_mode()
