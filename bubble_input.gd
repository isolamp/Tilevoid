extends TextEdit

var _menu_panel: PanelContainer
var _long_press_timer: SceneTreeTimer
const LONG_PRESS_TIME = 0.4 # 略微缩短，体感更快

func _ready():
	selecting_enabled = true
	context_menu_enabled = false
	clip_contents = false
	_setup_ios_menu()
	
	var empty = StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("focus", empty)
	add_theme_color_override("selection_color", Color(0.5, 0.5, 0.5, 0.4))

func _setup_ios_menu():
	_menu_panel = PanelContainer.new()
	_menu_panel.visible = false
	_menu_panel.z_index = 100
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.12, 0.98)
	style.set_corner_radius_all(15)
	style.content_margin_left = 30
	style.content_margin_right = 30
	_menu_panel.add_theme_stylebox_override("panel", style)
	
	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 40)
	
	var actions = {
		"全选": func(): select_all(),
		"复制": func(): copy(); _menu_panel.visible = false,
		"粘贴": func(): paste(); _menu_panel.visible = false
	}
	
	for label in actions:
		var btn = Button.new()
		btn.text = label
		btn.flat = true
		btn.add_theme_font_size_override("font_size", 36)
		btn.pressed.connect(actions[label])
		bar.add_child(btn)
		
	_menu_panel.add_child(bar)
	add_child(_menu_panel)

func _process(_delta):
	if _menu_panel.visible:
		_sync_menu_to_caret()

func _sync_menu_to_caret():
	var caret_pos = get_caret_draw_pos()
	_menu_panel.reset_size()
	_menu_panel.position = Vector2(
		caret_pos.x - (_menu_panel.size.x / 2.0), 
		caret_pos.y - _menu_panel.size.y - 35.0 
	)

func _gui_input(event: InputEvent):
	# 菜单激活时，点击菜单外则关闭
	if _menu_panel.visible and event is InputEventMouseButton and event.pressed:
		if not _menu_panel.get_rect().has_point(event.position):
			_menu_panel.visible = false
			accept_event()
			return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 按下瞬间立即吸附游标，保证起始点准确
				_update_caret_to_pos(event.position)
				_start_long_press_timer()
			else:
				_cancel_long_press_timer()

	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		# 核心：长按移动时，游标必须死死跟住手指
		_update_caret_to_pos(event.position)
		# 如果移动距离过大，通常用户是在滑动页面，可以视情况取消长按
		# 但为了“跟手感”，我们保持计时，只更新坐标

	if event is InputEventMouseButton and event.double_click:
		select_all()
		_menu_panel.visible = true
		accept_event()

func _update_caret_to_pos(pos: Vector2):
	var char_pos = get_line_column_at_pos(pos)
	if char_pos.x != -1:
		set_caret_column(char_pos.x)
		set_caret_line(char_pos.y)

func _start_long_press_timer():
	_cancel_long_press_timer()
	_long_press_timer = get_tree().create_timer(LONG_PRESS_TIME)
	_long_press_timer.timeout.connect(func(): _menu_panel.visible = true)

func _cancel_long_press_timer():
	_long_press_timer = null # Timer由引擎自动回收

func _on_focus_exited():
	_menu_panel.visible = false
