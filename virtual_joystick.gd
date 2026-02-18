extends Control

class_name VirtualJoystick

@export var outer_radius: float = 120.0
@export var inner_radius: float = 50.0
@export var max_radius: float = 80.0
@export var dead_zone: float = 0.1

var is_active: bool = false
var touch_index: int = -1
var joystick_vector: Vector2 = Vector2.ZERO
var joystick_center: Vector2 = Vector2.ZERO

func _ready():
	size = Vector2(outer_radius * 3, outer_radius * 3)
	var viewport = get_viewport()
	if viewport:
		position = Vector2(50, viewport.size.y - size.y - 50)
	
	visible = OS.get_name() in ["Android", "iOS"]
	joystick_center = Vector2(size.x * 0.5, size.y * 0.5)
	mouse_filter = MOUSE_FILTER_PASS # 允许事件流转，不搞独占拦截

func _input(event):
	if not visible: return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return

	var local_pos = event.position - global_position

	if event is InputEventScreenTouch:
		if event.pressed:
			# 摇杆只认领点在自己圆周范围内的手指
			if local_pos.distance_to(joystick_center) < outer_radius * 1.5 and touch_index == -1:
				touch_index = event.index
				is_active = true
				_update_v(local_pos)
		elif event.index == touch_index:
			touch_index = -1
			is_active = false
			joystick_vector = Vector2.ZERO
			queue_redraw()

	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			_update_v(local_pos)

func _update_v(pos):
	var offset = pos - joystick_center
	var dist = offset.length()
	if dist > max_radius:
		offset = offset.normalized() * max_radius
	
	if dist > dead_zone * max_radius:
		joystick_vector = offset.normalized() * (dist / max_radius)
	else:
		joystick_vector = Vector2.ZERO
	queue_redraw()

func _draw():
	draw_circle(joystick_center, outer_radius, Color(0.2, 0.2, 0.2, 0.5))
	var knob_pos = joystick_center + joystick_vector * (outer_radius * 0.5)
	draw_circle(knob_pos, inner_radius, Color(0.8, 0.8, 0.8, 0.8))

func get_joystick_vector() -> Vector2: return joystick_vector
func is_joystick_active() -> bool: return is_active
