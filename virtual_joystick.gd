extends Control

class_name VirtualJoystick

# 配置参数
@export var outer_radius: float = 120.0
@export var inner_radius: float = 50.0
@export var dead_zone: float = 0.1
@export var max_radius: float = 80.0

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
var joystick_center: Vector2 = Vector2.ZERO

# 添加：输入检测区域倍数
var input_detection_multiplier: float = 1.8

func _ready():
	print("🎮 虚拟摇杆初始化")

	# 设置大小 - 使用原始大小
	size = Vector2(outer_radius * 3, outer_radius * 3)

	# 设置位置（左下角）
	var viewport = get_viewport()
	if viewport:
		var viewport_size = viewport.size
		position = Vector2(50, viewport_size.y - size.y - 50)

	# 只在移动平台显示
	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		visible = true
		print("📱 移动平台：摇杆显示")
	else:
		visible = false
		print("💻 桌面平台：摇杆隐藏")

	# 设置图层
	z_index = 1000

	# 计算摇杆中心 - 保持浮点数坐标
	joystick_center = Vector2(size.x * 0.5, size.y * 0.5)

	# 连接窗口大小变化
	get_viewport().size_changed.connect(_on_window_resized)

	# 确保可以接收输入
	mouse_filter = MOUSE_FILTER_PASS
	
	queue_redraw()

func _on_window_resized():
	var viewport = get_viewport()
	if viewport:
		var viewport_size = viewport.size
		position = Vector2(50, viewport_size.y - size.y - 50)
		queue_redraw()

func _gui_input(event):
	if not visible:
		return

	# 处理触摸事件
	if event is InputEventScreenTouch:
		if event.pressed:
			# 转换触摸位置到本地坐标
			var local_pos = get_local_mouse_position()
			var distance = local_pos.distance_to(joystick_center)

			# 使用扩大的检测区域
			var detection_radius = outer_radius * input_detection_multiplier

			# 只处理摇杆范围内的触摸
			if distance <= detection_radius:
				touch_index = event.index
				is_active = true
				current_touch_pos = local_pos
				update_joystick_values()
				queue_redraw()
				# 正确标记事件为已处理
				accept_event()
				return
		elif event.index == touch_index:
			# 触摸释放
			touch_index = -1
			is_active = false
			joystick_vector = Vector2.ZERO
			joystick_strength = 0.0
			queue_redraw()
			# 正确标记事件为已处理
			accept_event()
			return

	elif event is InputEventScreenDrag and event.index == touch_index:
		current_touch_pos = get_local_mouse_position()
		update_joystick_values()
		queue_redraw()
		# 正确标记事件为已处理
		accept_event()
		return

func update_joystick_values():
	var offset = current_touch_pos - joystick_center

	# 限制在外圈内
	var distance = offset.length()
	if distance > max_radius:
		offset = offset.normalized() * max_radius
		current_touch_pos = joystick_center + offset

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
	# 绘制外圈 - 保持浮点数坐标，Godot会自动抗锯齿
	draw_circle(joystick_center, outer_radius, outer_color)

	# 绘制内圈
	var inner_center = joystick_center
	if joystick_vector.length() > 0:
		inner_center = joystick_center + joystick_vector * (outer_radius - inner_radius) * 0.8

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
