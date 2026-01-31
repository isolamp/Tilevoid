extends Camera2D

@export var target_node_path: NodePath = ""
@export var smooth_speed: float = 5.0  # 平滑跟随速度
@export var zoom_level: float = 1.5    # 初始缩放级别

var target: Node2D = null
var target_position: Vector2 = Vector2.ZERO

func _ready():
	print("📷 相机2D初始化")
	
	# 设置初始缩放
	zoom = Vector2(zoom_level, zoom_level)
	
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
	zoom_level = clamp(new_zoom, 0.5, 3.0)
	zoom = Vector2(zoom_level, zoom_level)
	print("📷 相机缩放级别:", zoom_level)

func zoom_in():
	set_zoom_level(zoom_level - 0.1)

func zoom_out():
	set_zoom_level(zoom_level + 0.1)

func reset_zoom():
	set_zoom_level(1.5)
