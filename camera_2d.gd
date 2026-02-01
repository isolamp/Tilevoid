extends Camera2D

@export var target_node_path: NodePath = ""
@export var smooth_speed: float = 5.0  # 平滑跟随速度

var target: Node2D = null
var target_position: Vector2 = Vector2.ZERO
var viewport_size = Vector2.ZERO
var base_zoom = 1.5  # 基础缩放

func _ready():
	print("📷 相机系统初始化")
	
	# 立即获取视口大小
	viewport_size = get_viewport().get_visible_rect().size
	print("📱 初始视口大小:", viewport_size)
	
	# 设置初始缩放（基于1152x648的标准分辨率）
	_update_zoom_for_viewport()
	
	# 查找目标节点
	if target_node_path:
		target = get_node(target_node_path)
		if target:
			print("✅ 找到目标节点:", target.name)
			# 初始位置设在目标位置
			position = target.position
			target_position = target.position
		else:
			print("⚠️ 未找到目标节点")
	
	# 相机限制设置为非常大，让相机可以自由移动
	limit_left = -10000000
	limit_top = -10000000
	limit_right = 10000000
	limit_bottom = 10000000
	
	# 监听窗口大小变化
	get_viewport().size_changed.connect(_on_window_resized)
	
	# 立即执行一次窗口大小变化处理
	call_deferred("_on_window_resized")

func _on_window_resized():
	# 强制更新视口信息
	viewport_size = get_viewport().get_visible_rect().size
	print("📱 视口大小变化:", viewport_size, " 比例:", viewport_size.x / viewport_size.y)
	
	# 更新相机缩放以适应新视口
	_update_zoom_for_viewport()

func _update_zoom_for_viewport():
	# 计算缩放以保持游戏元素大小一致
	# 基础分辨率是1152x648，缩放1.5
	# 我们希望瓷砖(100px)和角色(80px)保持相对大小
	var base_resolution = Vector2(1152, 648)
	var current_resolution = viewport_size
	
	# 计算基于宽度的缩放
	var width_ratio = current_resolution.x / base_resolution.x
	var height_ratio = current_resolution.y / base_resolution.y
	
	# 使用最小的比例变化来保持内容可见
	var scale_factor = min(width_ratio, height_ratio)
	
	# 保持基础缩放，但根据屏幕大小调整
	var new_zoom = base_zoom / scale_factor
	
	# 限制缩放范围
	new_zoom = clamp(new_zoom, 1.0, 3.0)
	
	# 应用缩放
	zoom = Vector2(new_zoom, new_zoom)
	print("📷 相机缩放更新:", zoom, " (基于屏幕比例:", scale_factor, ")")

func _process(delta):
	if target:
		# 平滑跟随目标
		target_position = target.position
		position = position.lerp(target_position, smooth_speed * delta)

func set_target(new_target: Node2D):
	target = new_target
	if target:
		print("📷 相机目标设置为:", target.name)

func set_zoom_level(new_zoom: float):
	base_zoom = clamp(new_zoom, 0.5, 3.0)
	_update_zoom_for_viewport()
	print("📷 相机基础缩放级别:", base_zoom)

func zoom_in():
	set_zoom_level(base_zoom - 0.1)

func zoom_out():
	set_zoom_level(base_zoom + 0.1)

func reset_zoom():
	base_zoom = 1.5
	_update_zoom_for_viewport()
