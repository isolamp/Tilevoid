extends Control

var raw_tex = load("res://textures/moxie_normal.png")
var _name_edit: LineEdit
var _panel: ColorRect

func _ready():
	var hud_width = 320
	var hud_height = 100
	custom_minimum_size = Vector2(hud_width, hud_height)
	size = Vector2(hud_width, hud_height)
	
	position = Vector2(20, 20)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_draw_hud()

func _draw_hud():
	_panel = ColorRect.new()
	_panel.name = "HUD_Panel"
	_panel.color = Color(0, 0, 0, 0.6)
	_panel.size = Vector2(320, 100)
	_panel.position = Vector2.ZERO
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	
	var atlas = AtlasTexture.new()
	atlas.atlas = raw_tex
	var frame_w = raw_tex.get_width() / 4.0
	atlas.region = Rect2(0, 0, frame_w, raw_tex.get_height())
	
	var btn = TextureButton.new()
	btn.name = "AvatarButton"
	btn.texture_normal = atlas
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(80, 80)
	btn.size = Vector2(80, 80)
	btn.position = Vector2(10, 10)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_child(btn)
	# 点击头像现在不做任何 UI 弹出，保持静默或仅作为视觉交互
	btn.pressed.connect(_on_avatar_pressed)
	
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.text = "Player"
	_name_edit.placeholder_text = "NAME..."
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_edit.position = Vector2(100, 30)
	_name_edit.custom_minimum_size = Vector2(200, 40)
	_name_edit.size = Vector2(200, 40)
	
	var empty_style = StyleBoxEmpty.new()
	_name_edit.add_theme_stylebox_override("normal", empty_style)
	_name_edit.add_theme_stylebox_override("focus", empty_style)
	_name_edit.add_theme_stylebox_override("read_only", empty_style)
	
	if Global.chat_font:
		_name_edit.add_theme_font_override("font", Global.chat_font)
	_name_edit.add_theme_font_size_override("font_size", 28)
	_name_edit.add_theme_color_override("font_color", Color.WHITE)
	
	_name_edit.text_submitted.connect(func(new_text):
		_save_name(new_text)
		_name_edit.release_focus()
	)
	_name_edit.focus_exited.connect(func():
		_save_name(_name_edit.text)
	)
	_panel.add_child(_name_edit)

func _input(event):
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed and _name_edit and _name_edit.has_focus():
			if not _panel.get_global_rect().has_point(event.position):
				_name_edit.release_focus()

func _save_name(new_name: String):
	new_name = new_name.strip_edges()
	if new_name == "":
		new_name = "Player"
	_name_edit.text = new_name
	# 这里可以后续添加将名字存入 JSON 或全局配置的逻辑

func _on_avatar_pressed():
	# 终端已删，此处不再执行弹出逻辑
	pass
