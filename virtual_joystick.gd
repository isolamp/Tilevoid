extends Control

class_name VirtualJoystick

# 配置参数
@export var outer_radius: float = 120.0
@export var inner_radius: float = 50.0
@export var dead_zone: float = 0.1
@export var max_radius: float = 80.0
@export var touch_margin: float = 40.0  # 触摸区域比摇杆大40像素

# 颜色配置
@export var outer_color: Color = Color(0.2, 0.2, 0.2, 0.7)
@export var inner_color: Color = Color(0.9, 0.9, 0.9, 0.9)
@export var active_color: Color = Color(0.4, 0.8, 1.0, 0.9)

# 状态
var is_active: bool = false
var touch_index: int = -1
var joystick_vector: Vector2 = Vector2.ZERO
var joystick_strength: float = 0.0
var current_touch_pos: Vector2 = Vector2.ZERO

# 摇杆区域（用于防止瓷砖放置）
var joystick_global_rect: Rect2 = Rect2()

func _ready():
	print("🎮 虚拟摇杆初始化")
	
	# 平台检测：只在Android和iOS显示
	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		visible = true
		print("📱 移动平台：摇杆显示")
	else:
		visible = false
		print("💻 桌面平台：摇杆隐藏")
	
	# 确保可以接收输入
	mouse_filter = MOUSE_FILTER_PASS
	
	# 设置Control节点的大小（比摇杆大一些，用于触摸区域）
	var touch_area_size = (outer_radius + touch_margin) * 2
	size = Vector2(touch_area_size, touch_area_size)
	
	# 设置位置在左下角，距离屏幕边缘20像素
	position = Vector2(20, get_viewport_rect().size.y - size.y - 20)
	
	# 更新全局矩形区域
	_update_joystick_rect()
	
	# 连接窗口大小变化信号
	get_viewport().size_changed.connect(_on_window_resized)
	
	queue_redraw()

func _on_window_resized():
	# 保持左下角位置
	var viewport_size = get_viewport_rect().size
	position = Vector2(20, viewport_size.y - size.y - 20)
	_update_joystick_rect()
	queue_redraw()

func _update_joystick_rect():
	# 更新摇杆的全局矩形区域（用于瓷砖放置检测）
	joystick_global_rect = Rect2(get_global_rect().position, size)
	# 稍微扩大区域，防止在摇杆附近放置瓷砖
	joystick_global_rect = joystick_global_rect.grow(touch_margin * 0.5)

func get_joystick_rect() -> Rect2:
	# 返回摇杆的全局矩形区域（给TileGrid使用）
	return joystick_global_rect

func is_point_in_joystick_area(point: Vector2) -> bool:
	# 检查点是否在摇杆区域内
	if not visible:
		return false
	return joystick_global_rect.has_point(point)

func _gui_input(event):
	if not visible:
		return

	# 处理触摸事件
	if event is InputEventScreenTouch:
		if event.pressed:
			# 检查触摸是否在摇杆区域内（使用扩大后的区域）
			var local_pos = get_local_mouse_position()
			var distance = local_pos.distance_to(Vector2(size.x * 0.5, size.y * 0.5))
			
			# 触摸区域比摇杆显示区域大
			var touch_radius = outer_radius + touch_margin
			
			# 只处理摇杆范围内的触摸
			if distance <= touch_radius:
				touch_index = event.index
				is_active = true
				current_touch_pos = local_pos
				update_joystick_values()
				queue_redraw()
				accept_event()
				return
		elif event.index == touch_index:
			# 触摸释放
			touch_index = -1
			is_active = false
			joystick_vector = Vector2.ZERO
			joystick_strength = 0.0
			queue_redraw()
			accept_event()
			return

	elif event is InputEventScreenDrag and event.index == touch_index:
		current_touch_pos = get_local_mouse_position()
		update_joystick_values()
		queue_redraw()
		accept_event()
		return

func update_joystick_values():
	var offset = current_touch_pos - Vector2(size.x * 0.5, size.y * 0.5)

	# 限制在外圈内
	var distance = offset.length()
	if distance > max_radius:
		offset = offset.normalized() * max_radius
		current_touch_pos = Vector2(size.x * 0.5, size.y * 0.5) + offset

	# 计算向量和强度
	if distance > 0:
		joystick_vector = offset.normalized()
		joystick_strength = min(distance / max_radius, 1.0)
	else:
		joystick_vector = Vector2.ZERO
		joystick_strength = 0.0

	# 应用死区
	if joystick_strength < dead_zone:
		joystick_vector = Vector2.ZERO
		joystick_strength = 0.0

func _draw():
	# 确保我们有一个有效的大小
	if size.x <= 0 or size.y <= 0:
		return
	
	var center = Vector2(size.x * 0.5, size.y * 0.5)
	
	# 绘制外圈
	draw_circle(center, outer_radius, outer_color)

	# 绘制内圈
	var inner_center = center
	if joystick_vector.length() > 0:
		inner_center = center + joystick_vector * (outer_radius - inner_radius) * 0.7

	var inner_circle_color = active_color if is_active else inner_color
	draw_circle(inner_center, inner_radius, inner_circle_color)

# 公共API
func get_joystick_vector() -> Vector2:
	return joystick_vector

func get_joystick_strength() -> float:
	return joystick_strength

func is_joystick_active() -> bool:
	return is_active

func toggle_visibility():
	visible = not visible
	queue_redraw()
	
	print("🎮 摇杆可见性:", visible)
