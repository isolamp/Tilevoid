extends Control

signal text_updated(new_text)

@onready var canvas = $Canvas
@onready var page_container = %PageContainer

var _pages: Array[Control] = []
var _current_page_index: int = 0
var _is_input_mode: bool = false
var _touch_start_pos: Vector2

func _ready():
	# 开局隐藏，点击激活
	canvas.visible = false
	_add_new_page()
	# 核心：利用 Godot 窗口自动调整功能，确保布局容器始终贴合键盘上缘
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
	# 关键：页面高度必须是动态的，不能死固定在 viewport 大小
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var v_box = VBoxContainer.new()
	v_box.name = "Layout"
	# 核心布局：死死锁住底部
	v_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	v_box.add_theme_constant_override("separation", 0)
	
	var info = Label.new()
	info.name = "Info"
	info.text = "--- Terminal Page " + str(_pages.size() + 1) + " ---"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_box.add_child(info)
	
	var edit = TextEdit.new()
	edit.name = "Editor"
	edit.text = initial_text
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	if "chat_font" in Global: edit.add_theme_font_override("font", Global.chat_font)
	edit.add_theme_font_size_override("font_size", 30)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("caret_color", Color.WHITE)
	edit.context_menu_enabled = false
	edit.scroll_past_end_of_file = true
	edit.caret_blink = true
	
	var edit_style = StyleBoxFlat.new()
	edit_style.bg_color = Color(0, 0, 0, 1) 
	edit.add_theme_stylebox_override("normal", edit_style)
	edit.add_theme_stylebox_override("focus", edit_style)
	v_box.add_child(edit)
	
	var menu_panel = PanelContainer.new()
	menu_panel.name = "MenuBar"
	var menu_style = StyleBoxFlat.new()
	menu_style.bg_color = Color(0.1, 0.1, 0.1, 1)
	menu_panel.add_theme_stylebox_override("panel", menu_style)
	
	var hbox = HBoxContainer.new()
	hbox.custom_minimum_size.y = 100 
	
	var btns = {
		"SELECT": func(): edit.select_all(),
		"COPY": func(): DisplayServer.clipboard_set(edit.get_selected_text()),
		"PASTE": func(): edit.insert_text_at_caret(DisplayServer.clipboard_get()),
		"CLEAR": func(): edit.text = "",
		"EXIT": exit_input_mode
	}
	
	for b_name in btns:
		var b = Button.new()
		b.text = b_name
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(btns[b_name])
		hbox.add_child(b)
	
	menu_panel.add_child(hbox)
	v_box.add_child(menu_panel) # 菜单在最底层，会直接贴在输入法上缘
	
	page.add_child(v_box)
	page_container.add_child(page)
	_pages.append(page)
	return page

func _adjust_layout_for_keyboard():
	if not canvas.visible: return
	
	# 放弃计算 kb_height，直接通过可视窗口的差值来设置 offset_bottom
	# 这模仿了物品栏 UI 100% 准确的原理
	var v_size = get_viewport_rect().size
	var visible_rect = get_viewport().get_visible_rect()
	var diff = v_size.y - visible_rect.size.y
	
	for page in _pages:
		if is_instance_valid(page):
			var layout = page.get_node("Layout")
			# 核心：如果是 0 就代表没键盘，如果是正数就代表键盘推上来了多少
			# 没有任何人工加减像素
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
	create_tween().tween_property(page_container, "position:x", target_x, 0.2)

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
