extends CanvasLayer

class_name JoystickManager

var joystick: VirtualJoystick = null

func _ready():
	print("🎮 摇杆管理器启动")
	
	# 创建虚拟摇杆
	joystick = VirtualJoystick.new()
	add_child(joystick)
	
	print("✅ 摇杆创建完成")

func get_joystick() -> VirtualJoystick:
	return joystick

func toggle_joystick() -> bool:
	if joystick:
		joystick.visible = not joystick.visible
		return joystick.visible
	return false
