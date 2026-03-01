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
	_load_from_json()
	get_window().size_changed.connect(_on_window_resized)

func _load_from_json():
	if FileAccess.file_exists("res://lines.json"):
		var file = FileAccess.open("res://lines.json", FileAccess.READ)
		var json = JSON.parse_string(file.get_as_text())
		if json and json.has("pages"):
			_pages_data.clear()
			for p in json.get("pages"): _pages_data.append(str(p))
	
	if _pages_data.size() == 0: _pages_data.append("")
	elif _pages_data[-1].strip_edges() != "": _pages_data.append("")
	_refresh_display()

func _setup_ui_structure():
	for child in page_container.get_children(): child.queue_free()
	var page = ColorRect.new()
	page.color = Color.BLACK
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page_container.add_child(page)

	var v_box = VBoxContainer.new()
	v_box.name = "Layout"
	v_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	v_box.add_theme_constant_override("separation", 0)
	page.add_child(v_box)

	# 顶部信息栏
	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pixel_font: _info_label.add_theme_font_override("font", pixel_font)
	_info_label.add_theme_font_size_override("font_size", 24)
	v_box.add_child(_info_label)

	# 编辑器区域 - 彻底去除边框
	_editor = TextEdit.new()
	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	if pixel_font:
		_editor.add_theme_font_override("font", pixel_font)
		_editor.add_theme_font_size_override("font_size", 32)
	_editor.add_theme_color_override("font_color", Color.WHITE)
	_editor.add_theme_color_override("caret_color", Color.WHITE)
	_editor.caret_blink = true
	
	# 强制使用完全透明/黑色的背景，不设边框
	var empty_style = StyleBoxFlat.new()
	empty_style.bg_color = Color.BLACK
	empty_style.content_margin_left = 20
	empty_style.content_margin_right = 20
	_editor.add_theme_stylebox_override("normal", empty_style)
	_editor.add_theme_stylebox_override("focus", empty_style)
	_editor.add_theme_stylebox_override("read_only", empty_style)
	v_box.add_child(_editor)

	# 底部按钮面板
	var menu_panel = PanelContainer.new()
	var menu_bg = StyleBoxFlat.new()
	menu_bg.bg_color = Color.BLACK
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
	grid.add_theme_constant_override("h_separation", 60)
	grid.add_theme_constant_override("v_separation", 20)
	margin.add_child(grid)

	# 按钮样式：黑底、灰边
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color.BLACK
	btn_style.set_border_width_all(2)
	btn_style.border_color = Color.DARK_GRAY

	var btns = ["SELECT", "COPY", "PASTE", "CLEAR", "←", "→"]
	for b_name in btns:
		var b = Button.new()
		b.text = b_name
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pixel_font: b.add_theme_font_override("font", pixel_font)
		b.add_theme_font_size_override("font_size", 32)
		b.add_theme_stylebox_override("normal", btn_style)
		b.add_theme_stylebox_override("hover", btn_style)
		b.add_theme_stylebox_override("pressed", btn_style)
		
		match b_name:
			"SELECT": b.pressed.connect(func(): _editor.select_all())
			"COPY": b.pressed.connect(func(): DisplayServer.clipboard_set(_editor.get_selected_text()))
			"PASTE": b.pressed.connect(func(): _editor.insert_text_at_caret(DisplayServer.clipboard_get()))
			"CLEAR": b.pressed.connect(func(): _editor.text = "")
			"←": b.pressed.connect(_prev_page)
			"→": b.pressed.connect(_next_page)
		grid.add_child(b)

func _prev_page():
	_pages_data[_current_page_index] = _editor.text
	if _current_page_index > 0:
		_current_page_index -= 1
		_refresh_display()

func _next_page():
	_pages_data[_current_page_index] = _editor.text
	_current_page_index += 1
	if _current_page_index >= _pages_data.size(): _pages_data.append("")
	_refresh_display()

func _refresh_display():
	_info_label.text = "--- TERMINAL PAGE " + str(_current_page_index + 1) + " ---"
	_editor.text = _pages_data[_current_page_index]

func enter_input_mode():
	_is_input_mode = true
	canvas.show()
	_current_page_index = _pages_data.size() - 1
	_refresh_display()
	_adjust_layout_for_keyboard()
	get_tree().create_timer(0.1).timeout.connect(func(): _editor.grab_focus())

func exit_input_mode():
	_is_input_mode = false
	_pages_data[_current_page_index] = _editor.text
	canvas.hide()
	_save_to_json()
	var all_text = ""
	for p in _pages_data: 
		if p.strip_edges() != "": all_text += p + "\n"
	text_updated.emit(all_text)

func _save_to_json():
	var data = {"name": "Player", "pages": _pages_data}
	var file = FileAccess.open("res://lines.json", FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(data, "\t"))

func _on_window_resized(): _adjust_layout_for_keyboard()

func _adjust_layout_for_keyboard():
	if not canvas.visible: return
	var layout = page_container.get_child(0).get_node("Layout")
	var diff = get_viewport_rect().size.y - get_viewport().get_visible_rect().size.y
	layout.offset_bottom = -diff
