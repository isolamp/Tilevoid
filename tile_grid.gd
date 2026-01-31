extends Node2D
# 支持MC式破坏和放置系统的固定瓷砖网格

class_name TileGrid

@export var tile_size: int = 128
@export var tile_color: Color = Color(0.98, 0.98, 0.98, 1.0)  # 几乎纯白
@export var border_color: Color = Color(0.9, 0.9, 0.9, 1.0)   # 浅灰边框

# 存储活跃的瓷砖坐标
var active_tiles = {}  # 格式: "x,y": true
var initial_tiles = {}  # 存储初始3x3瓷砖，这些不可删除

# 破坏系统相关
var breaking_tile_key: String = ""  # 当前正在破坏的瓷砖key
var breaking_progress: float = 0.0  # 破坏进度 0-1
var breaking_time: float = 1.0  # 需要1秒完成破坏
var is_breaking: bool = false
var breaking_timer: float = 0.0
var breaking_grid_pos: Vector2i = Vector2i.ZERO
var breaking_start_pos: Vector2 = Vector2.ZERO

# 破坏动画相关
var broken_tiles = {}  # 刚被破坏的瓷砖，用于播放破碎动画

# 输入处理相关
var last_touch_position: Vector2 = Vector2.ZERO
var is_dragging: bool = false
var drag_threshold: float = 5.0  # 拖动阈值（像素）

# 摇杆引用
var joystick_ref = null

func _ready():
	print("🧱 固定瓷砖网格初始化 - MC式破坏和连续放置系统")
	print("🧱 瓷砖大小: ", tile_size, "px")
	
	# 在屏幕中间生成3x3初始瓷砖（从-1,-1到1,1）
	for x in range(-1, 2):
		for y in range(-1, 2):
			var grid_pos = Vector2i(x, y)
			activate_tile(grid_pos, true)  # true表示是初始瓷砖
	
	queue_redraw()

func set_joystick_reference(joystick):
	joystick_ref = joystick
	print("🎮 TileGrid已连接摇杆引用")

func is_touch_in_joystick_area(screen_pos: Vector2) -> bool:
	# 检查触摸是否在摇杆区域内
	if joystick_ref and joystick_ref.visible:
		if joystick_ref.has_method("is_point_in_joystick_area"):
			return joystick_ref.is_point_in_joystick_area(screen_pos)
	return false

func screen_to_world(screen_pos: Vector2) -> Vector2:
	# 将屏幕坐标转换为世界坐标
	# 这是关键：我们需要考虑相机的位置和缩放
	var camera = get_viewport().get_camera_2d()
	if camera:
		# 使用相机的变换将屏幕坐标转换为世界坐标
		return camera.global_position + (screen_pos - get_viewport_rect().size / 2) / camera.zoom
	else:
		# 如果没有相机，假设屏幕中心是世界坐标原点
		return screen_pos - get_viewport_rect().size / 2

func world_to_grid(world_pos: Vector2) -> Vector2i:
	# 将世界坐标转换为网格坐标
	# 注意：现在网格是固定在世界坐标中的，原点在(0,0)是瓷砖中心
	# 我们需要找到包含这个点的瓷砖
	# 如果世界坐标在(0,0)，应该在网格(0,0)的中心
	
	# 对于128px的瓷砖，网格(0,0)覆盖从(-64,-64)到(64,64)的区域
	# 所以计算方式如下：
	var grid_x = int(floor((world_pos.x + tile_size / 2.0) / float(tile_size)))
	var grid_y = int(floor((world_pos.y + tile_size / 2.0) / float(tile_size)))
	return Vector2i(grid_x, grid_y)

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	# 将网格坐标转换为世界坐标
	# 返回的是该瓷砖中心的世界位置
	# 网格(0,0)的中心应该在(0,0)
	var world_x = grid_pos.x * tile_size
	var world_y = grid_pos.y * tile_size
	return Vector2(world_x, world_y)

func screen_to_grid(screen_pos: Vector2) -> Vector2i:
	# 将屏幕坐标直接转换为网格坐标
	return world_to_grid(screen_to_world(screen_pos))

func activate_tile(grid_pos: Vector2i, is_initial: bool = false):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if not active_tiles.has(key):
		active_tiles[key] = true
		if is_initial:
			initial_tiles[key] = true
		queue_redraw()
		return true
	return false

func deactivate_tile(grid_pos: Vector2i, animate: bool = true):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	
	# 检查是否是初始瓷砖，初始瓷砖不可删除
	if initial_tiles.has(key):
		print("⚠️ 初始瓷砖不可删除！")
		return false
	
	if active_tiles.has(key):
		active_tiles.erase(key)
		
		if animate:
			# 创建4个小方块，从瓷砖中心向四个方向抛物线弹出
			var tile_center = grid_to_world(grid_pos)
			
			# 4个方向：上、右、下、左，每个方向都有随机变化
			var directions = [
				Vector2(0, -1),  # 上
				Vector2(1, 0),   # 右
				Vector2(0, 1),   # 下
				Vector2(-1, 0)   # 左
			]
			
			var pieces = []
			for i in range(4):
				# 随机碎片大小（瓷砖的1/10到1/6）
				var piece_size = randf_range(tile_size * 0.1, tile_size * 0.16)
				
				# 初始位置在瓷砖中心
				var piece_pos = tile_center
				
				# 抛物线初速度：水平方向有随机偏移，垂直方向向上
				var direction = directions[i]
				var speed = randf_range(200, 350)
				
				# 给水平方向添加随机性，使轨迹更自然
				var random_angle = randf_range(-0.3, 0.3)
				var velocity = Vector2(
					direction.x * cos(random_angle) - direction.y * sin(random_angle),
					direction.x * sin(random_angle) + direction.y * cos(random_angle)
				).normalized() * speed
				
				# 稍微调整y方向的速度，使其更像抛物线
				if abs(direction.y) < 0.5:  # 如果是左右方向
					velocity.y -= randf_range(50, 150)  # 向上抛
				else:  # 如果是上下方向
					velocity.x += randf_range(-100, 100)  # 随机水平偏移
				
				pieces.append({
					"position": piece_pos,
					"velocity": velocity,
					"scale": 1.0,
					"alpha": 1.0,
					"gravity": 500,  # 重力加速度
					"timer": 0.0,
					"size": piece_size,
					"rotation": 0.0,
					"rotation_speed": 0.0  # 不需要旋转
				})
			
			broken_tiles[key] = {
				"pieces": pieces,
				"timer": 0.0
			}
		
		queue_redraw()
		return true
	return false

func _process(delta):
	# 破坏进度更新
	if is_breaking:
		breaking_timer += delta
		breaking_progress = min(breaking_timer / breaking_time, 1.0)
		
		queue_redraw()
		
		if breaking_timer >= breaking_time:
			deactivate_tile(breaking_grid_pos, true)
			reset_breaking()
	
	# 破碎动画更新
	var to_remove = []
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		broken_tile.timer += delta
		
		# 动画持续0.5秒
		var progress = min(broken_tile.timer / 0.5, 1.0)
		
		# 更新每个碎片
		for piece in broken_tile.pieces:
			# 应用重力
			piece.velocity.y += piece.gravity * delta
			
			# 移动（抛物线运动）
			piece.position += piece.velocity * delta
			
			# 淡出（从0.3秒开始）
			var fade_start = 0.3
			if progress > fade_start:
				var fade_progress = (progress - fade_start) / (1.0 - fade_start)
				piece.alpha = 1.0 - fade_progress
			
			# 缩小（从0.3秒开始）
			var shrink_start = 0.3
			if progress > shrink_start:
				var shrink_progress = (progress - shrink_start) / (1.0 - fade_start)
				piece.scale = 1.0 - shrink_progress * 0.5
		
		if progress >= 1.0:
			to_remove.append(key)
	
	for key in to_remove:
		broken_tiles.erase(key)
	
	if broken_tiles.size() > 0:
		queue_redraw()

func _draw():
	# 绘制活跃的瓷砖
	for key in active_tiles:
		var parts = key.split(",")
		var grid_pos = Vector2i(int(parts[0]), int(parts[1]))
		
		var world_pos = grid_to_world(grid_pos)
		# 绘制位置是瓷砖左上角，所以需要从中心位置减去半个瓷砖大小
		var draw_pos = Vector2(
			floor(world_pos.x - tile_size / 2.0),
			floor(world_pos.y - tile_size / 2.0)
		)
		var tile_rect = Rect2(draw_pos, Vector2(tile_size, tile_size))
		
		# 绘制瓷砖 - 初始瓷砖和普通瓷砖使用相同颜色
		draw_rect(tile_rect, tile_color, true)
		
		# 绘制边框 - 所有瓷砖使用相同的边框宽度
		draw_rect(tile_rect, border_color, false, 1.0)
		
		# 如果是正在破坏的瓷砖，绘制破坏效果
		if key == breaking_tile_key:
			draw_breaking_progress(draw_pos, tile_size)
	
	# 绘制破碎动画中的碎片
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		
		for piece in broken_tile.pieces:
			# 绘制小方块
			var piece_size = piece.size * piece.scale
			var piece_rect = Rect2(
				piece.position.x - piece_size / 2.0,
				piece.position.y - piece_size / 2.0,
				piece_size,
				piece_size
			)
			
			var color = tile_color
			color.a = piece.alpha
			draw_rect(piece_rect, color, true)
			
			var border = border_color
			border.a = piece.alpha * 0.7
			draw_rect(piece_rect, border, false, 0.5)

func draw_breaking_progress(pos: Vector2, size: int):
	var tile_rect = Rect2(pos, Vector2(size, size))
	
	# 当进度达到100%时，显示黑色正方形
	if breaking_progress >= 1.0:
		# 绘制黑色正方形覆盖整个瓷砖
		var black_square_color = Color(0.0, 0.0, 0.0, 0.6)
		draw_rect(tile_rect, black_square_color, true)
	else:
		# 绘制黑色圆形进度条
		var center = pos + Vector2(size / 2.0, size / 2.0)
		
		# 圆形半径：从0到瓷砖内切圆半径（边长的一半）
		var max_radius = size / 2.0
		var current_radius = breaking_progress * max_radius
		
		# 绘制进度圆（黑色，半透明）
		if current_radius > 0:
			var progress_color = Color(0.0, 0.0, 0.0, 0.6)  # 半透明黑色
			draw_circle(center, current_radius, progress_color)

func reset_breaking():
	is_breaking = false
	breaking_progress = 0.0
	breaking_timer = 0.0
	breaking_tile_key = ""
	queue_redraw()

func start_breaking(grid_pos: Vector2i, start_pos: Vector2):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	
	# 检查是否是初始瓷砖，初始瓷砖不可破坏
	if initial_tiles.has(key):
		print("⚠️ 初始瓷砖不可破坏！")
		return
	
	if breaking_tile_key != key:
		reset_breaking()
		breaking_tile_key = key
		breaking_grid_pos = grid_pos
		breaking_start_pos = start_pos
		is_breaking = true
		breaking_timer = 0.0
		breaking_progress = 0.0

func clear_all_tiles():
	# 清除除初始瓷砖外的所有瓷砖
	var tiles_to_remove = []
	for key in active_tiles:
		if not initial_tiles.has(key):
			tiles_to_remove.append(key)
	
	for key in tiles_to_remove:
		active_tiles.erase(key)
	
	reset_breaking()
	queue_redraw()

func get_active_tile_count() -> int:
	return active_tiles.size()

func get_initial_tile_count() -> int:
	return initial_tiles.size()

func _input(event):
	# 处理触摸事件
	if event is InputEventScreenTouch:
		if event.pressed:
			# 检查是否在摇杆区域内
			if is_touch_in_joystick_area(event.position):
				#print("🎮 触摸在摇杆区域内，忽略瓷砖操作")
				return
			
			# 手指按下
			last_touch_position = event.position
			is_dragging = false
			
			# 将屏幕坐标转换为网格坐标
			var grid_pos = screen_to_grid(event.position)
			var key = "%d,%d" % [grid_pos.x, grid_pos.y]
			
			if active_tiles.has(key):
				# 点击在有瓷砖的位置，开始破坏（除非是初始瓷砖）
				start_breaking(grid_pos, event.position)
			else:
				# 点击在空白位置，放置瓷砖
				activate_tile(grid_pos)
		else:
			# 手指抬起
			# 重置破坏状态（如果还没破坏完成）
			if is_breaking and breaking_timer < breaking_time:
				reset_breaking()
			
			is_dragging = false
	
	elif event is InputEventScreenDrag:
		# 检查是否在摇杆区域内
		if is_touch_in_joystick_area(event.position):
			#print("🎮 拖动在摇杆区域内，忽略瓷砖操作")
			return
		
		# 检查是否超过拖动阈值
		var move_distance = event.position.distance_to(last_touch_position)
		if not is_dragging and move_distance > drag_threshold:
			is_dragging = true
			
			# 如果开始拖动，取消任何正在进行的破坏
			if is_breaking:
				reset_breaking()
		
		# 手指拖动时连续放置
		var grid_pos = screen_to_grid(event.position)
		var key = "%d,%d" % [grid_pos.x, grid_pos.y]
		
		# 只放置空白位置的瓷砖
		if not active_tiles.has(key):
			activate_tile(grid_pos)
