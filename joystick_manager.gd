extends CanvasLayer
class_name JoystickManager

var joystick: VirtualJoystick = null

func _ready():
	layer = 110
	joystick = VirtualJoystick.new()
	joystick.name = "VirtualJoystick" # 确保名字固定，方便 touch_input 查找
	add_child(joystick)

func get_joystick() -> VirtualJoystick: return joystick
