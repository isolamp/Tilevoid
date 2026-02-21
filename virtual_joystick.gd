extends Control
class_name VirtualJoystick

@export var outer_radius: float = 120.0
@export var inner_radius: float = 50.0
@export var max_radius: float = 80.0
@export var dead_zone: float = 0.1
@export var pixel_size: float = 6.0
@export var drag_threshold: float = 0.4 

var is_active: bool = false
var is_repositioning: bool = false
var has_moved_far: bool = false # 标记玩家是否已经开始正常操作摇杆
var touch_index: int = -1
var joystick_vector: Vector2 = Vector2.ZERO
var joystick_center: Vector2 = Vector2.ZERO
var press_time: float = 0.0

func _ready():
	var side = outer_radius * 2.5
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	
	var viewport = get_viewport()
	if viewport:
		position = Vector2(50, viewport.get_visible_rect().size.y - size.y - 50)
	
	joystick_center = size * 0.5
	mouse_filter = MOUSE_FILTER_STOP

func _process(delta):
	# 只有在手指没移动远，且按在中心时才计时
	if is_active and not is_repositioning and not has_moved_far and touch_index != -1:
		var dist_to_center = (get_local_mouse_position() - joystick_center).length()
		if dist_to_center < inner_radius:
			press_time += delta
			if press_time > drag_threshold:
				is_repositioning = true
				joystick_vector = Vector2.ZERO
				queue_redraw()
		else:
			# 一旦手指离开中心区域，此轮点击的长按判定永久失效
			has_moved_far = true
			press_time = 0.0

func _gui_input(event):
	if not visible: return
	
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index == -1:
				touch_index = event.index
				is_active = true
				press_time = 0.0
				has_moved_far = false # 重置移动标记
				_update_v(event.position)
				accept_event()
		elif event.index == touch_index:
			_reset_joystick()
			accept_event()
			
	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			if is_repositioning:
				global_position += event.relative
			else:
				# 如果拖动距离超过了中心死区，标记为已移动，防止后续误触搬运
				if (event.position - joystick_center).length() > inner_radius:
					has_moved_far = true
				_update_v(event.position)
			accept_event()

func _update_v(pos):
	var offset = pos - joystick_center
	var dist = offset.length()
	
	# 判定：只有在还没开始移动，且正在长按计时时，才锁死位移
	if not is_repositioning and not has_moved_far and press_time > 0 and dist < inner_radius:
		joystick_vector = Vector2.ZERO
	else:
		if dist > max_radius:
			offset = offset.normalized() * max_radius
		
		if dist > dead_zone * max_radius:
			joystick_vector = offset.normalized() * (dist / max_radius)
		else:
			joystick_vector = Vector2.ZERO
	queue_redraw()

func _reset_joystick():
	touch_index = -1
	is_active = false
	is_repositioning = false
	has_moved_far = false
	press_time = 0.0
	joystick_vector = Vector2.ZERO
	queue_redraw()

# 绘图部分保持不变（ draw_pixel_circle, draw_pixel_circle_outline, _draw, get_joystick_vector 等）
# 这里简写，实际代码请保留之前的 draw 逻辑
func draw_pixel_circle(center: Vector2, radius: float, color: Color):
	var r_sq = radius * radius
	for x in range(-radius, radius + pixel_size, pixel_size):
		for y in range(-radius, radius + pixel_size, pixel_size):
			if (x*x + y*y) <= r_sq:
				draw_rect(Rect2(center + Vector2(x, y), Vector2(pixel_size, pixel_size)), color)

func draw_pixel_circle_outline(center: Vector2, radius: float, width: float, color: Color):
	var r_sq = radius * radius
	var inner_r_sq = (radius - width) * (radius - width)
	for x in range(-radius, radius + pixel_size, pixel_size):
		for y in range(-radius, radius + pixel_size, pixel_size):
			var dist_sq = x*x + y*y
			if dist_sq <= r_sq and dist_sq > inner_r_sq:
				draw_rect(Rect2(center + Vector2(x, y), Vector2(pixel_size, pixel_size)), color)

func _draw():
	var base_color = Color(0.15, 0.15, 0.15, 0.5)
	var edge_color = Color(0.7, 0.7, 0.7, 0.5)
	var knob_color = Color(0.9, 0.9, 0.9, 0.9)
	if is_repositioning:
		base_color = Color(0.4, 0.1, 0.1, 0.6)
		edge_color = Color(1.0, 0.3, 0.3, 0.8)
		knob_color = Color(1.0, 0.5, 0.5, 1.0)
	draw_pixel_circle(joystick_center, outer_radius, base_color)
	draw_pixel_circle_outline(joystick_center, outer_radius, pixel_size, edge_color)
	var knob_pos = joystick_center + joystick_vector * max_radius
	knob_pos = (knob_pos / pixel_size).floor() * pixel_size
	draw_pixel_circle(knob_pos + Vector2(pixel_size, pixel_size), inner_radius, Color(0, 0, 0, 0.3))
	draw_pixel_circle(knob_pos, inner_radius, knob_color)

func get_joystick_vector() -> Vector2:
	if is_repositioning: return Vector2.ZERO
	# 只有在还没拉开过，且手指按在中心计时时，才锁定角色不动
	if not has_moved_far and press_time > 0: return Vector2.ZERO
	return joystick_vector

func is_joystick_active() -> bool:
	return is_active
