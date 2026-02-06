# ui_manager.gd - UI管理器（完全修复版）

extends CanvasLayer

class_name UIManager

var virtual_joystick: VirtualJoystick
var character: Node2D

var ui_visible: bool = true
var joystick_enabled: bool = true
var debug_overlay: bool = false

var ctrl_pressed: bool = false
var shift_pressed: bool = false

var debug_label: Label

func _ready():
	print("🎨 UI管理器初始化")
	
	create_virtual_joystick()
	create_debug_label()
	update_ui_visibility()
	
	get_viewport().size_changed.connect(_on_window_resized)
	
	layer = 10

func create_virtual_joystick():
	virtual_joystick = VirtualJoystick.new()
	virtual_joystick.name = "VirtualJoystick"
	add_child(virtual_joystick)
	
	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		virtual_joystick.visible = true
		joystick_enabled = true
	else:
		virtual_joystick.visible = false
		joystick_enabled = false
	
	print("🎮 虚拟摇杆已创建")

func create_debug_label():
	debug_label = Label.new()
	debug_label.name = "DebugLabel"
	debug_label.position = Vector2(10, 40)
	debug_label.add_theme_font_size_override("font_size", 14)
	debug_label.text = "UI调试信息"
	debug_label.visible = debug_overlay
	add_child(debug_label)

func connect_to_character(character_node):
	if character_node and character_node.has_method("setup_joystick"):
		character_node.setup_joystick(virtual_joystick)
		character = character_node
		print("🔗 UI已连接到角色")
	else:
		push_error("❌ 角色节点无效或缺少setup_joystick方法")

func update_ui_visibility():
	virtual_joystick.visible = ui_visible and joystick_enabled
	debug_label.visible = debug_overlay

func toggle_ui():
	ui_visible = not ui_visible
	update_ui_visibility()
	print("🎨 UI显示: ", "开" if ui_visible else "关")

func toggle_joystick():
	joystick_enabled = not joystick_enabled
	update_ui_visibility()
	print("🎮 摇杆: ", "启用" if joystick_enabled else "禁用")

func toggle_debug_overlay():
	debug_overlay = not debug_overlay
	update_ui_visibility()
	print("📊 调试覆盖层: ", "开" if debug_overlay else "关")

func update_debug_info():
	if debug_overlay and virtual_joystick:
		var joystick_info = virtual_joystick.get_debug_info()
		var text = "🎮 摇杆状态\n"
		text += "激活: %s\n" % str(joystick_info.active)
		text += "向量: (%.2f, %.2f)\n" % [joystick_info.vector.x, joystick_info.vector.y]
		text += "强度: %.2f\n" % joystick_info.strength
		text += "角度: %.1f°" % rad_to_deg(joystick_info.angle)
		
		debug_label.text = text

func _process(_delta):
	if debug_overlay:
		update_debug_info()

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F6:
				toggle_ui()
				get_viewport().set_input_as_handled()
			KEY_F7:
				toggle_joystick()
				get_viewport().set_input_as_handled()
			KEY_F8:
				toggle_debug_overlay()
				get_viewport().set_input_as_handled()
	
	if event is InputEventKey:
		if event.keycode == KEY_CTRL:
			ctrl_pressed = event.pressed
		elif event.keycode == KEY_SHIFT:
			shift_pressed = event.pressed
		
		if ctrl_pressed and shift_pressed and event.pressed:
			match event.keycode:
				KEY_U:
					toggle_ui()
					get_viewport().set_input_as_handled()
				KEY_D:
					toggle_debug_overlay()
					get_viewport().set_input_as_handled()
				KEY_J:
					toggle_joystick()
					get_viewport().set_input_as_handled()
	
	if event.is_action_pressed("ui_accept"):
		toggle_joystick()
		get_viewport().set_input_as_handled()

func _on_window_resized():
	if virtual_joystick:
		virtual_joystick.update_position()
	
	if debug_label:
		debug_label.position = Vector2(10, 40)

func get_joystick() -> VirtualJoystick:
	return virtual_joystick

func is_joystick_enabled() -> bool:
	return joystick_enabled

func get_debug_info() -> Dictionary:
	return {
		"ui_visible": ui_visible,
		"joystick_enabled": joystick_enabled,
		"debug_overlay": debug_overlay,
		"has_character": character != null,
		"joystick_active": virtual_joystick.is_active if virtual_joystick else false
	}
