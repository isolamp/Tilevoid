extends Control

var raw_tex = load("res://textures/moxie.png")  # 单张头像图片
var _name_edit: LineEdit
var _panel: ColorRect

# 长按检测
var _press_timer: float = 0.0
var _is_pressing: bool = false
var _long_press_triggered: bool = false
const LONG_PRESS_THRESHOLD = 0.5  # 长按阈值（秒）

# 文件对话框（仅PC端使用）
var _file_dialog: FileDialog

# 支持的图片扩展名（小写）
const SUPPORTED_EXTENSIONS = ["png", "jpg", "jpeg", "webp", "gif"]

func _ready():
	var hud_width = 320
	var hud_height = 100
	custom_minimum_size = Vector2(hud_width, hud_height)
	size = Vector2(hud_width, hud_height)

	position = Vector2(20, 20)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_draw_hud()
	
	# 仅在PC端初始化文件对话框
	if not OS.get_name() in ["Android", "iOS"]:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.filters = ["*.png ; PNG Images", "*.jpg ; JPEG Images", "*.jpeg ; JPEG Images", "*.webp ; WebP Images", "*.gif ; GIF Images"]
		_file_dialog.title = "Select Avatar Image"
		_file_dialog.ok_button_text = "Select"
		_file_dialog.cancel_button_text = "Cancel"
		_file_dialog.file_selected.connect(_on_avatar_file_selected)
		add_child(_file_dialog)

func _draw_hud():
	_panel = ColorRect.new()
	_panel.name = "HUD_Panel"
	_panel.color = Color(0, 0, 0, 0.6)
	_panel.size = Vector2(320, 100)
	_panel.position = Vector2.ZERO
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	# 头像按钮
	var btn = TextureButton.new()
	btn.name = "AvatarButton"
	btn.texture_normal = raw_tex
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(80, 80)
	btn.size = Vector2(80, 80)
	btn.position = Vector2(10, 10)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_child(btn)
	
	# 长按和点击处理
	btn.button_down.connect(_on_avatar_button_down)
	btn.button_up.connect(_on_avatar_button_up)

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
	# 点击外部区域释放焦点
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed and _name_edit and _name_edit.has_focus():
			if not _panel.get_global_rect().has_point(event.position):
				_name_edit.release_focus()

func _save_name(new_name: String):
	new_name = new_name.strip_edges()
	if new_name == "":
		new_name = "Player"
	_name_edit.text = new_name
	# 后续可添加存储逻辑

# 头像按钮按下
func _on_avatar_button_down():
	_press_timer = 0.0
	_is_pressing = true
	_long_press_triggered = false

# 头像按钮释放
func _on_avatar_button_up():
	if _is_pressing:
		_is_pressing = false
		if not _long_press_triggered:
			# 普通点击：打开文件选择器
			_open_file_dialog()

func _process(delta):
	if _is_pressing and not _long_press_triggered:
		_press_timer += delta
		if _press_timer >= LONG_PRESS_THRESHOLD:
			_long_press_triggered = true
			_is_pressing = false
			_reset_avatar()

func _reset_avatar():
	var btn = _panel.get_node("AvatarButton") as TextureButton
	if btn:
		btn.texture_normal = raw_tex

func _open_file_dialog():
	if OS.get_name() in ["Android", "iOS"]:
		# 移动端：使用系统文件对话框（通常为相册/文件管理器）
		var filters = PackedStringArray()
		filters.append("*.png ; PNG Images")
		filters.append("*.jpg ; JPEG Images")
		filters.append("*.jpeg ; JPEG Images")
		filters.append("*.webp ; WebP Images")
		filters.append("*.gif ; GIF Images")
		# 使用匿名函数适配移动端回调（3个参数）
		DisplayServer.file_dialog_show("Select Avatar Image", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, filters,
			func(status: bool, selected_paths: PackedStringArray, _filter_idx: int):
				if status and selected_paths.size() > 0:
					# 二次检查文件扩展名，防止系统忽略过滤器
					var path = selected_paths[0]
					var ext = path.get_extension().to_lower()
					if ext in SUPPORTED_EXTENSIONS:
						_on_avatar_file_selected(path)
					else:
						print("Unsupported file type: ", ext)
		)
	else:
		# PC端：使用内置FileDialog控件
		if _file_dialog:
			_file_dialog.popup_centered()

func _on_avatar_file_selected(path: String):
	print("Selected file: ", path)
	var image = Image.new()
	var err = image.load(path)
	if err != OK:
		print("Failed to load image (error code: ", err, "): ", path)
		return
	
	# 缩放图片到合适大小，避免内存过大
	# 设置最大尺寸为256x256（保留比例）
	var max_size = 256
	if image.get_width() > max_size or image.get_height() > max_size:
		var scale_factor = min(float(max_size) / image.get_width(), float(max_size) / image.get_height())
		var new_width = int(image.get_width() * scale_factor)
		var new_height = int(image.get_height() * scale_factor)
		image.resize(new_width, new_height, Image.INTERPOLATE_LANCZOS)
	
	var texture = ImageTexture.create_from_image(image)
	if texture == null:
		print("Failed to create texture from image")
		return
	
	var btn = _panel.get_node("AvatarButton") as TextureButton
	if btn:
		btn.texture_normal = texture
		print("Avatar updated successfully")
	else:
		print("AvatarButton not found")
