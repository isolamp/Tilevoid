extends Node2D
# 支持MC式破坏和放置系统的固定瓷砖网格

class_name TileGrid

@export var tile_size: int = 100  # 改为100px
@export var border_color: Color = Color(0.9, 0.9, 0.9, 1.0)   # 浅灰边框

# 存储活跃的瓷砖坐标和颜色
var active_tiles = {}  # 格式: "x,y": {"color": Color, "is_initial": bool}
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

# 引用
var joystick_ref = null
var inventory_ref = null
var inventory_ui_ref = null  # 新增：快捷栏UI引用

func _ready():
	print("🧱 固定瓷砖网格初始化 - MC式破坏和连续放置系统")
	print("🧱 瓷砖大小: ", tile_size, "px")
	print("🎨 支持多颜色瓷砖放置")
	
	# 在屏幕中间生成3x3初始瓷砖（从-1,-1到1,1）
	for x in range(-1, 2):
		for y in range(-1, 2):
			var grid_pos = Vector2i(x, y)
			activate_tile(grid_pos, Color(0.95, 0.95, 0.95, 1.0), true)  # 初始瓷砖为白色
	
	queue_redraw()

func set_joystick_reference(joystick):
	joystick_ref = joystick
	print("🎮 TileGrid已连接摇杆引用")

func set_inventory_reference(inventory):
	inventory_ref = inventory
	print("🎨 TileGrid已连接物品栏系统")

# 新增：设置快捷栏UI引用
func set_inventory_ui_reference(inventory_ui):
	inventory_ui_ref = inventory_ui
	print("🎒 TileGrid已连接快捷栏UI")

func is_touch_in_joystick_area(screen_pos: Vector2) -> bool:
	# 检查触摸是否在摇杆区域内
	if joystick_ref and joystick_ref.visible:
		if joystick_ref.has_method("is_point_in_joystick_area"):
			return joystick_ref.is_point_in_joystick_area(screen_pos)
	return false

# 新增：检查触摸是否在快捷栏区域内
func is_touch_in_hotbar_area(screen_pos: Vector2) -> bool:
	if inventory_ui_ref and inventory_ui_ref.visible:
		if inventory_ui_ref.has_method("is_point_in_hotbar_area"):
			return inventory_ui_ref.is_point_in_hotbar_area(screen_pos)
	return false

func screen_to_world(screen_pos: Vector2) -> Vector2:
	# 将屏幕坐标转换为世界坐标
	var camera = get_viewport().get_camera_2d()
	if camera:
		return camera.global_position + (screen_pos - get_viewport_rect().size / 2) / camera.zoom
	else:
		return screen_pos - get_viewport_rect().size / 2

func world_to_grid(world_pos: Vector2) -> Vector2i:
	var grid_x = int(floor((world_pos.x + tile_size / 2.0) / float(tile_size)))
	var grid_y = int(floor((world_pos.y + tile_size / 2.0) / float(tile_size)))
	return Vector2i(grid_x, grid_y)

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	var world_x = grid_pos.x * tile_size
	var world_y = grid_pos.y * tile_size
	return Vector2(world_x, world_y)

func screen_to_grid(screen_pos: Vector2) -> Vector2i:
	return world_to_grid(screen_to_world(screen_pos))

func activate_tile(grid_pos: Vector2i, color: Color, is_initial: bool = false):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if not active_tiles.has(key):
		active_tiles[key] = {
			"color": color,
			"is_initial": is_initial
		}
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
		var tile_data = active_tiles[key]
		active_tiles.erase(key)
		
		if animate:
			# 创建4个小方块，从瓷砖中心向四个方向抛物线弹出
			var tile_center = grid_to_world(grid_pos)
			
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
				
				# 抛物线初速度
				var direction = directions[i]
				var speed = randf_range(200, 350)
				
				var random_angle = randf_range(-0.3, 0.3)
				var velocity = Vector2(
					direction.x * cos(random_angle) - direction.y * sin(random_angle),
					direction.x * sin(random_angle) + direction.y * cos(random_angle)
				).normalized() * speed
				
				if abs(direction.y) < 0.5:
					velocity.y -= randf_range(50, 150)
				else:
					velocity.x += randf_range(-100, 100)
				
				pieces.append({
					"position": piece_pos,
					"velocity": velocity,
					"scale": 1.0,
					"alpha": 1.0,
					"gravity": 500,
					"timer": 0.0,
					"size": piece_size,
					"rotation": 0.0,
					"rotation_speed": 0.0,
					"color": tile_data.color  # 使用瓷砖颜色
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
		
		var progress = min(broken_tile.timer / 0.5, 1.0)
		
		for piece in broken_tile.pieces:
			piece.velocity.y += piece.gravity * delta
			piece.position += piece.velocity * delta
			
			var fade_start = 0.3
			if progress > fade_start:
				var fade_progress = (progress - fade_start) / (1.0 - fade_start)
				piece.alpha = 1.0 - fade_progress
			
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
		var tile_data = active_tiles[key]
		var parts = key.split(",")
		var grid_pos = Vector2i(int(parts[0]), int(parts[1]))
		
		var world_pos = grid_to_world(grid_pos)
		var draw_pos = Vector2(
			floor(world_pos.x - tile_size / 2.0),
			floor(world_pos.y - tile_size / 2.0)
		)
		var tile_rect = Rect2(draw_pos, Vector2(tile_size, tile_size))
		
		# 使用存储的颜色绘制瓷砖
		draw_rect(tile_rect, tile_data.color, true)
		draw_rect(tile_rect, border_color, false, 1.0)
		
		if key == breaking_tile_key:
			draw_breaking_progress(draw_pos, tile_size)
	
	# 绘制破碎动画中的碎片
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		
		for piece in broken_tile.pieces:
			var piece_size = piece.size * piece.scale
			var piece_rect = Rect2(
				piece.position.x - piece_size / 2.0,
				piece.position.y - piece_size / 2.0,
				piece_size,
				piece_size
			)
			
			var color = piece.color
			color.a = piece.alpha
			draw_rect(piece_rect, color, true)
			
			var border = border_color
			border.a = piece.alpha * 0.7
			draw_rect(piece_rect, border, false, 0.5)

func draw_breaking_progress(pos: Vector2, size: int):
	var tile_rect = Rect2(pos, Vector2(size, size))
	
	if breaking_progress >= 1.0:
		var black_square_color = Color(0.0, 0.0, 0.0, 0.6)
		draw_rect(tile_rect, black_square_color, true)
	else:
		var center = pos + Vector2(size / 2.0, size / 2.0)
		var max_radius = size / 2.0
		var current_radius = breaking_progress * max_radius
		
		if current_radius > 0:
			var progress_color = Color(0.0, 0.0, 0.0, 0.6)
			draw_circle(center, current_radius, progress_color)

func reset_breaking():
	is_breaking = false
	breaking_progress = 0.0
	breaking_timer = 0.0
	breaking_tile_key = ""
	queue_redraw()

func start_breaking(grid_pos: Vector2i, start_pos: Vector2):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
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
			# 检查是否在摇杆或快捷栏区域内
			if is_touch_in_joystick_area(event.position) or is_touch_in_hotbar_area(event.position):
				print("🎯 触摸点在UI区域内，忽略瓷砖操作")
				return
			
			last_touch_position = event.position
			is_dragging = false
			
			var grid_pos = screen_to_grid(event.position)
			var key = "%d,%d" % [grid_pos.x, grid_pos.y]
			
			if active_tiles.has(key):
				start_breaking(grid_pos, event.position)
			else:
				# 使用物品栏当前选中的颜色放置瓷砖
				if inventory_ref:
					var current_color = inventory_ref.get_selected_color()
					activate_tile(grid_pos, current_color)
					print("🧱 放置瓷砖在", grid_pos, " 颜色:", current_color)
		else:
			if is_breaking and breaking_timer < breaking_time:
				reset_breaking()
			is_dragging = false
	
	elif event is InputEventScreenDrag:
		# 检查是否在摇杆或快捷栏区域内
		if is_touch_in_joystick_area(event.position) or is_touch_in_hotbar_area(event.position):
			print("🎯 拖动点在UI区域内，忽略瓷砖操作")
			return
		
		var move_distance = event.position.distance_to(last_touch_position)
		if not is_dragging and move_distance > drag_threshold:
			is_dragging = true
			if is_breaking:
				reset_breaking()
		
		var grid_pos = screen_to_grid(event.position)
		var key = "%d,%d" % [grid_pos.x, grid_pos.y]
		
		if not active_tiles.has(key):
			if inventory_ref:
				var current_color = inventory_ref.get_selected_color()
				activate_tile(grid_pos, current_color)
