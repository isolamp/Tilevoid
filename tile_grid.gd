extends Node2D
# 支持缩放的无限瓷砖网格，带MC式破坏系统

class_name TileGrid

@export var base_tile_size: int = 64
@export var tile_color: Color = Color(0.9, 0.9, 0.9, 1.0)
@export var border_color: Color = Color(0.7, 0.7, 0.7, 1.0)

# 缩放相关
var zoom_level: float = 1.0
var min_zoom: float = 0.6
var max_zoom: float = 3.0
var zoom_speed: float = 0.15

# 存储活跃的瓷砖坐标
var active_tiles = {}  # 格式: "x,y": true
var grid_offset = Vector2.ZERO
var drag_start = Vector2.ZERO
var is_dragging = false

# 触摸缩放相关
var touch_points = {}
var last_pinch_distance = 0.0
var is_pinching = false
var last_pinch_center = Vector2.ZERO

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
var click_start_pos: Vector2 = Vector2.ZERO
var click_start_time: float = 0.0
var drag_threshold: float = 10.0  # 像素阈值，超过这个距离才算拖拽
var is_click_valid: bool = false
var is_pointer_down: bool = false
var last_grid_pos: Vector2i = Vector2i.ZERO

func _ready():
	print("🧱 瓷砖网格初始化 - MC式破坏系统")
	
	activate_tile(Vector2i(0, 0))
	update_grid_position()
	queue_redraw()

func update_grid_position():
	var viewport_size = get_viewport().size
	grid_offset = viewport_size / 2.0
	grid_offset.x = floor(grid_offset.x)
	grid_offset.y = floor(grid_offset.y)

func get_scaled_tile_size() -> int:
	return int(base_tile_size * zoom_level)

func world_to_grid(world_pos: Vector2) -> Vector2i:
	var local_pos = to_local(world_pos)
	var scaled_size = get_scaled_tile_size()
	var grid_x = int(floor((local_pos.x - grid_offset.x) / float(scaled_size)))
	var grid_y = int(floor((local_pos.y - grid_offset.y) / float(scaled_size)))
	return Vector2i(grid_x, grid_y)

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	var scaled_size = get_scaled_tile_size()
	var world_x = grid_offset.x + grid_pos.x * scaled_size
	var world_y = grid_offset.y + grid_pos.y * scaled_size
	return Vector2(world_x, world_y)

func activate_tile(grid_pos: Vector2i):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if not active_tiles.has(key):
		active_tiles[key] = true
		queue_redraw()
		return true
	return false

func deactivate_tile(grid_pos: Vector2i, animate: bool = true):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if active_tiles.has(key):
		active_tiles.erase(key)
		
		if animate:
			# 创建4个小方块，从瓷砖中心向四个方向抛物线弹出
			var tile_center = grid_to_world(grid_pos) + Vector2(get_scaled_tile_size() / 2.0, get_scaled_tile_size() / 2.0)
			var tile_size = get_scaled_tile_size()
			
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
	var scaled_size = get_scaled_tile_size()
	
	# 绘制活跃的瓷砖
	for key in active_tiles:
		var parts = key.split(",")
		var grid_pos = Vector2i(int(parts[0]), int(parts[1]))
		
		var world_pos = grid_to_world(grid_pos)
		var draw_pos = Vector2(floor(world_pos.x), floor(world_pos.y))
		var tile_rect = Rect2(draw_pos, Vector2(scaled_size, scaled_size))
		
		# 绘制瓷砖
		draw_rect(tile_rect, tile_color, true)
		
		# 绘制边框
		draw_rect(tile_rect, border_color, false, max(1.0, zoom_level))
		
		# 如果是正在破坏的瓷砖，绘制破坏效果
		if key == breaking_tile_key:
			draw_breaking_progress(draw_pos, scaled_size)
	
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
			draw_rect(piece_rect, border, false, max(0.5, zoom_level * 0.5))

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
	
	if breaking_tile_key != key:
		reset_breaking()
		breaking_tile_key = key
		breaking_grid_pos = grid_pos
		breaking_start_pos = start_pos
		is_breaking = true
		breaking_timer = 0.0
		breaking_progress = 0.0

func clear_all_tiles():
	active_tiles.clear()
	reset_breaking()
	queue_redraw()

func get_active_tile_count() -> int:
	return active_tiles.size()

func zoom_in():
	zoom_level = min(zoom_level + zoom_speed, max_zoom)
	queue_redraw()

func zoom_out():
	zoom_level = max(zoom_level - zoom_speed, min_zoom)
	queue_redraw()

func reset_zoom():
	zoom_level = 1.0
	queue_redraw()

func _input(event):
	# 处理触摸事件
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			
			# 第一个触摸点开始
			if event.index == 0 and not is_pinching:
				click_start_pos = event.position
				click_start_time = Time.get_ticks_msec()
				is_pointer_down = true
				is_click_valid = true
				
				# 检查是否点击在瓷砖上
				last_grid_pos = world_to_grid(event.position)
				var key = "%d,%d" % [last_grid_pos.x, last_grid_pos.y]
				
				if active_tiles.has(key):
					# 点击在有瓷砖的位置，立即开始破坏
					start_breaking(last_grid_pos, event.position)
				else:
					# 点击在空白位置，记录位置但不开始破坏
					pass
			
			var touch_count = touch_points.size()
			
			if touch_count >= 2:
				is_pinching = true
				is_dragging = false
				reset_breaking()
				is_click_valid = false  # 双指时取消单击
				is_pointer_down = false
				
				var keys = touch_points.keys()
				if keys.size() >= 2:
					var pos1 = touch_points[keys[0]]
					var pos2 = touch_points[keys[1]]
					last_pinch_distance = pos1.distance_to(pos2)
					last_pinch_center = (pos1 + pos2) / 2.0
		else:
			if touch_points.has(event.index):
				touch_points.erase(event.index)
				is_pinching = false
			
			# 单指释放
			if event.index == 0:
				# 如果是有效的单击（不是拖拽或缩放）
				if is_click_valid:
					var current_time = Time.get_ticks_msec()
					var time_diff = current_time - click_start_time
					var pos_diff = event.position.distance_to(click_start_pos)
					
					# 短时间、短距离内释放 = 单击
					if time_diff < 300 and pos_diff < drag_threshold:
						var grid_pos = world_to_grid(event.position)
						var key = "%d,%d" % [grid_pos.x, grid_pos.y]
						
						if not active_tiles.has(key):
							# 单击空白位置 = 放置瓷砖
							activate_tile(grid_pos)
						# 注：如果单击有瓷砖的位置，已经在上面的按压事件中开始破坏了
				
				# 重置破坏状态（如果还没破坏完成）
				if is_breaking and breaking_timer < breaking_time:
					reset_breaking()
				
				is_pointer_down = false
				is_click_valid = false
	
	elif event is InputEventScreenDrag:
		if touch_points.has(event.index):
			touch_points[event.index] = event.position
			
			# 检查是否超过拖拽阈值，如果是则取消单击有效性
			if is_click_valid and event.index == 0:
				var pos_diff = event.position.distance_to(click_start_pos)
				if pos_diff > drag_threshold:
					is_click_valid = false  # 超过阈值，不是单击
					
					# 如果是拖拽且之前有破坏，取消破坏
					if is_breaking:
						reset_breaking()
			
			# 如果正在破坏，检查移动距离
			if is_breaking and event.index == 0:
				var move_distance = event.position.distance_to(breaking_start_pos)
				if move_distance > get_scaled_tile_size() * 0.3:
					reset_breaking()
			
			if is_pinching and touch_points.size() >= 2:
				var keys = touch_points.keys()
				if keys.size() >= 2:
					var pos1 = touch_points[keys[0]]
					var pos2 = touch_points[keys[1]]
					var current_distance = pos1.distance_to(pos2)
					
					var pinch_center = (pos1 + pos2) / 2.0
					
					if last_pinch_distance > 0:
						var scale_factor = current_distance / last_pinch_distance
						zoom_level = clamp(zoom_level * scale_factor, min_zoom, max_zoom)
						
						var center_offset = pinch_center - last_pinch_center
						grid_offset += center_offset
						
						queue_redraw()
					
					last_pinch_distance = current_distance
					last_pinch_center = pinch_center
			elif not is_pinching and event.index == 0 and not is_click_valid:
				if not is_dragging:
					drag_start = event.position
					is_dragging = true
				else:
					var drag_delta = event.position - drag_start
					grid_offset += drag_delta
					drag_start = event.position
					queue_redraw()
	
	# 鼠标事件
	elif event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_in()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_out()
			elif event.button_index == MOUSE_BUTTON_LEFT and not is_pinching:
				# 记录鼠标单击开始
				click_start_pos = event.position
				click_start_time = Time.get_ticks_msec()
				is_click_valid = true
				is_dragging = false
				is_pointer_down = true
				
				# 检查是否点击在瓷砖上
				last_grid_pos = world_to_grid(event.position)
				var key = "%d,%d" % [last_grid_pos.x, last_grid_pos.y]
				
				if active_tiles.has(key):
					# 点击在有瓷砖的位置，立即开始破坏
					start_breaking(last_grid_pos, event.position)
		else:
			if event.button_index == MOUSE_BUTTON_LEFT:
				# 鼠标释放：检查是否是有效的单击
				if is_click_valid:
					var current_time = Time.get_ticks_msec()
					var time_diff = current_time - click_start_time
					var pos_diff = event.position.distance_to(click_start_pos)
					
					# 短时间、短距离内释放 = 单击
					if time_diff < 300 and pos_diff < drag_threshold:
						var grid_pos = world_to_grid(event.position)
						var key = "%d,%d" % [grid_pos.x, grid_pos.y]
						
						if not active_tiles.has(key):
							# 单击空白位置 = 放置瓷砖
							activate_tile(grid_pos)
				
				# 重置破坏状态（如果还没破坏完成）
				if is_breaking and breaking_timer < breaking_time:
					reset_breaking()
				
				is_pointer_down = false
				is_click_valid = false
				is_dragging = false
	
	elif event is InputEventMouseMotion:
		# 检查鼠标移动是否超过阈值
		if is_click_valid:
			var pos_diff = event.position.distance_to(click_start_pos)
			if pos_diff > drag_threshold:
				is_click_valid = false  # 超过阈值，不是单击
				
				# 如果是拖拽且之前有破坏，取消破坏
				if is_breaking:
					reset_breaking()
		
		# 如果正在破坏，检查移动距离
		if is_breaking:
			var move_distance = event.position.distance_to(breaking_start_pos)
			if move_distance > get_scaled_tile_size() * 0.3:
				reset_breaking()
		
		# 鼠标拖拽
		if is_dragging and not is_pinching:
			var drag_delta = event.position - drag_start
			grid_offset += drag_delta
			drag_start = event.position
			queue_redraw()
	
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_EQUAL, KEY_PLUS:
				zoom_in()
			KEY_MINUS:
				zoom_out()
			KEY_0:
				reset_zoom()

func _on_window_resized():
	update_grid_position()
	queue_redraw()
