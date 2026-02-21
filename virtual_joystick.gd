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
var has_moved_far: bool = false 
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
	if is_active and not is_repositioning and not has_moved_far and touch_index != -1:
		var dist_to_center = (get_local_mouse_position() - joystick_center).length()
		if dist_to_center < inner_radius:
			press_time += delta
			if press_time > drag_threshold:
				is_repositioning = true
				joystick_vector = Vector2.ZERO
				queue_redraw()
		else:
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
				has_moved_far = false
				_update_v(event.position)
				accept_event()
		elif event.index == touch_index:
			_reset_joystick()
			accept_event()
			
	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			if is_repositioning:
				global_position += event.relative
				
				# --- 屏幕边界限制 ---
				var view_size = get_viewport_rect().size
				# 留出 10 像素间隙，确保摇杆不穿过屏幕边缘
				global_position.x = clamp(global_position.x, 10, view_size.x - size.x - 10)
				global_position.y = clamp(global_position.y, 10, view_size.y - size.y - 10)
			else:
				if (event.position - joystick_center).length() > inner_radius:
					has_moved_far = true
				_update_v(event.position)
			accept_event()

func _update_v(pos):
	var offset = pos - joystick_center
	var dist = offset.length()
	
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
	# 标准颜色
	var base_color = Color(0.15, 0.15, 0.15, 0.5)
	var edge_color = Color(0.7, 0.7, 0.7, 0.5)
	var knob_color = Color(0.9, 0.9, 0.9, 0.9)
	
	# 搬运时的颜色：改淡了红色，并降低了透明度
	if is_repositioning:
		base_color = Color(0.5, 0.2, 0.2, 0.4)
		edge_color = Color(0.9, 0.5, 0.5, 0.6)
		knob_color = Color(1.0, 0.7, 0.7, 0.8)
		
	draw_pixel_circle(joystick_center, outer_radius, base_color)
	draw_pixel_circle_outline(joystick_center, outer_radius, pixel_size, edge_color)
	var knob_pos = joystick_center + joystick_vector * max_radius
	knob_pos = (knob_pos / pixel_size).floor() * pixel_size
	draw_pixel_circle(knob_pos + Vector2(pixel_size, pixel_size), inner_radius, Color(0, 0, 0, 0.3))
	draw_pixel_circle(knob_pos, inner_radius, knob_color)

func get_joystick_vector() -> Vector2:
	if is_repositioning: return Vector2.ZERO
	if not has_moved_far and press_time > 0: return Vector2.ZERO
	return joystick_vector

func is_joystick_active() -> bool:
	return is_active
