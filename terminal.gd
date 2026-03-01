extends Control

signal text_updated(new_text)

@onready var canvas = $Canvas
@onready var page_container = %PageContainer

var _pages_data: Array[String] = [""]
var _current_page_index: int = 0
var _is_input_mode: bool = false
var pixel_font = load("res://fonts/unifont.ttf")

var _info_label: Label
var _editor: TextEdit

func _ready():
	canvas.visible = false
	_setup_ui_structure()
	_refresh_display()
	get_window().size_changed.connect(_on_window_resized)

func _setup_ui_structure():
	for child in page_container.get_children(): child.queue_free()

	# 1. 还原：纯黑背景（无透明度）
	var page = ColorRect.new()
	page.name = "MainPage"
	page.color = Color.BLACK
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page_container.add_child(page)

	# 2. 还原：垂直布局
	var v_box = VBoxContainer.new()
	v_box.name = "Layout"
	v_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	v_box.add_theme_constant_override("separation", 0)
	page.add_child(v_box)

	# 3. 还原：页码标签样式
	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pixel_font: _info_label.add_theme_font_override("font", pixel_font)
	_info_label.add_theme_font_size_override("font_size", 24)
	v_box.add_child(_info_label)

	# 4. 还原：编辑器样式（纯黑背景，无边距偏移）
	_editor = TextEdit.new()
	_editor.name = "Editor"
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	if pixel_font:
		_editor.add_theme_font_override("font", pixel_font)
		_editor.add_theme_constant_override("line_spacing", 8)
		_editor.add_theme_font_size_override("font_size", 32)
	_editor.add_theme_color_override("font_color", Color.WHITE)
	_editor.add_theme_color_override("caret_color", Color.WHITE)
	_editor.context_menu_enabled = false
	_editor.scroll_past_end_of_file = true
	_editor.caret_blink = true

	var edit_style = StyleBoxFlat.new()
	edit_style.bg_color = Color.BLACK
	edit_style.content_margin_left = 20
	edit_style.content_margin_right = 20
	_editor.add_theme_stylebox_override("normal", edit_style)
	_editor.add_theme_stylebox_override("focus", edit_style)
	v_box.add_child(_editor)

	# 5. 还原：菜单面板（纯黑）
	var menu_panel = PanelContainer.new()
	var menu_bg = StyleBoxFlat.new()
	menu_bg.bg_color = Color.BLACK
	menu_panel.add_theme_stylebox_override("panel", menu_bg)
	v_box.add_child(menu_panel)

	# 6. 还原：MarginContainer 原始参数 (30, 30, 20, 40)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 40)
	menu_panel.add_child(margin)

	# 7. 还原：GridContainer 原始参数 (60, 20)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 20)
	margin.add_child(grid)

	# 8. 还原：按钮原始样式（纯黑背景 + 白边框触发效果）
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color.BLACK
	btn_style.draw_center = true
	btn_style.set_border_width_all(0)

	var btn_pressed = btn_style.duplicate()
	btn_pressed.set_border_width_all(2)
	btn_pressed.border_color = Color.WHITE

	var btns_data = ["SELECT", "COPY", "PASTE", "CLEAR", "←", "→"]
	for b_name in btns_data:
		var b = Button.new()
		b.text = b_name
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 80) # 还原高度 80
		if pixel_font: b.add_theme_font_override("font", pixel_font)
		b.add_theme_font_size_override("font_size", 32)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", btn_style)
		b.add_theme_stylebox_override("hover", btn_style)
		b.add_theme_stylebox_override("pressed", btn_pressed)
		b.add_theme_stylebox_override("focus", btn_style)
		
		match b_name:
			"SELECT": b.pressed.connect(func(): _editor.select_all())
			"COPY": b.pressed.connect(func(): DisplayServer.clipboard_set(_editor.get_selected_text()))
			"PASTE": b.pressed.connect(func(): _editor.insert_text_at_caret(DisplayServer.clipboard_get()))
			"CLEAR": b.pressed.connect(func(): _editor.text = ""; _pages_data[_current_page_index] = "")
			"←": b.pressed.connect(_prev_page)
			"→": b.pressed.connect(_next_page)
		grid.add_child(b)

func _prev_page():
	if _current_page_index > 0:
		_pages_data[_current_page_index] = _editor.text
		_current_page_index -= 1
		_refresh_display()

func _next_page():
	_pages_data[_current_page_index] = _editor.text
	_current_page_index += 1
	if _current_page_index >= _pages_data.size():
		_pages_data.append("")
	_refresh_display()

func _refresh_display():
	_info_label.text = "--- TERMINAL PAGE " + str(_current_page_index + 1) + " ---"
	_editor.text = _pages_data[_current_page_index]
	text_updated.emit(_editor.text)

func enter_input_mode():
	_is_input_mode = true
	canvas.show()
	_adjust_layout_for_keyboard()
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(_editor): _editor.grab_focus()
	)

func exit_input_mode():
	_is_input_mode = false
	_pages_data[_current_page_index] = _editor.text
	canvas.hide()
	DisplayServer.virtual_keyboard_hide()

func set_text(t: String):
	if is_instance_valid(_editor): _editor.text = t
	_pages_data[_current_page_index] = t

func _on_window_resized():
	if _is_input_mode: _adjust_layout_for_keyboard()

func _adjust_layout_for_keyboard():
	if not canvas.visible or page_container.get_child_count() == 0: return
	var page = page_container.get_child(0)
	var layout = page.get_node_or_null("Layout")
	if layout:
		var diff = get_viewport_rect().size.y - get_viewport().get_visible_rect().size.y
		layout.offset_bottom = -diff
