extends Node2D

@export var tile_size: int = 32
@export var default_tile_color: Color = Color(0.9, 0.9, 0.9, 1.0)
@export var default_border_color: Color = Color(0.7, 0.7, 0.7, 1.0)

var active_tiles = {}
var broken_tiles = {}
var zoom_level: float = 1.0
var grid_offset = Vector2.ZERO
var breaking_tile_key: String = ""
var breaking_progress: float = 0.0
var breaking_time: float = 1.0
var is_breaking: bool = false
var breaking_timer: float = 0.0
var breaking_grid_pos: Vector2i = Vector2i.ZERO
var tile_types_node = null
var current_tile_type_id: String = "tile_0"

func _ready():
	print("🧱 瓷砖网格初始化")
	# 放置一个初始瓷砖用于测试
	call_deferred("place_test_tile")
	update_grid_position()
	queue_redraw()

func place_test_tile():
	# 在原点放置一个测试瓷砖
	var test_pos = Vector2i(0, 0)
	if not has_tile_at(test_pos):
		activate_tile(test_pos)
		print("🧱 放置测试瓷砖在 (0, 0)")

func set_tile_types_node(node):
	tile_types_node = node
	if tile_types_node and tile_types_node.tile_colors.size() > 0:
		current_tile_type_id = tile_types_node.tile_colors[0].id
	print("🔗 瓷砖类型系统已连接")

func update_grid_position():
	var viewport_size = get_viewport().size
	grid_offset = viewport_size / 2.0
	grid_offset.x = floor(grid_offset.x)
	grid_offset.y = floor(grid_offset.y)
	queue_redraw()

func apply_view_settings(offset: Vector2, zoom: float):
	grid_offset = offset
	zoom_level = zoom
	queue_redraw()

func get_scaled_tile_size() -> int:
	return int(tile_size * zoom_level)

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

func activate_tile(grid_pos: Vector2i) -> bool:
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	
	if not active_tiles.has(key):
		active_tiles[key] = current_tile_type_id
		queue_redraw()
		print("✅ 在位置 (", grid_pos.x, ", ", grid_pos.y, ") 放置瓷砖")
		return true
	return false

func deactivate_tile(grid_pos: Vector2i, animate: bool = true) -> bool:
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if active_tiles.has(key):
		var tile_type_id = active_tiles[key]
		active_tiles.erase(key)
		
		if animate:
			create_broken_animation(grid_pos, tile_type_id)
		
		queue_redraw()
		print("🗑️ 移除位置 (", grid_pos.x, ", ", grid_pos.y, ") 的瓷砖")
		return true
	return false

func create_broken_animation(grid_pos: Vector2i, tile_type_id: String):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	var tile_center = grid_to_world(grid_pos) + Vector2(get_scaled_tile_size() / 2.0, get_scaled_tile_size() / 2.0)
	var tile_size_val = get_scaled_tile_size()
	
	# 获取瓷砖颜色
	var tile_color = default_tile_color
	if tile_types_node:
		for tile in tile_types_node.tile_colors:
			if tile.id == tile_type_id:
				tile_color = tile.color
				break
	
	# 创建碎片
	var pieces = []
	for i in range(4):
		var piece_size = randf_range(tile_size_val * 0.1, tile_size_val * 0.16)
		var piece_pos = tile_center
		
		var direction = Vector2.RIGHT.rotated(i * PI / 2)
		var speed = randf_range(200, 350)
		var velocity = direction * speed
		velocity.x += randf_range(-50, 50)
		velocity.y -= randf_range(50, 150)
		
		pieces.append({
			"position": piece_pos,
			"velocity": velocity,
			"scale": 1.0,
			"alpha": 1.0,
			"gravity": 500,
			"timer": 0.0,
			"size": piece_size,
			"color": tile_color
		})
	
	broken_tiles[key] = {
		"pieces": pieces,
		"timer": 0.0
	}

func start_breaking(grid_pos: Vector2i):
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	if breaking_tile_key != key:
		reset_breaking()
		breaking_tile_key = key
		breaking_grid_pos = grid_pos
		is_breaking = true
		breaking_timer = 0.0
		breaking_progress = 0.0
		queue_redraw()

func update_breaking(delta: float) -> bool:
	if is_breaking:
		breaking_timer += delta
		breaking_progress = min(breaking_timer / breaking_time, 1.0)
		
		queue_redraw()
		
		if breaking_timer >= breaking_time:
			deactivate_tile(breaking_grid_pos, true)
			reset_breaking()
			return true
	
	return false

func reset_breaking():
	is_breaking = false
	breaking_progress = 0.0
	breaking_timer = 0.0
	breaking_tile_key = ""
	queue_redraw()

func update_broken_tiles(delta: float):
	var to_remove = []
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		broken_tile.timer += delta
		
		var progress = min(broken_tile.timer / 0.5, 1.0)
		
		for piece in broken_tile.pieces:
			piece.velocity.y += piece.gravity * delta
			piece.position += piece.velocity * delta
			
			if progress > 0.3:
				var fade_progress = (progress - 0.3) / 0.7
				piece.alpha = 1.0 - fade_progress
				piece.scale = 1.0 - fade_progress * 0.5
		
		if progress >= 1.0:
			to_remove.append(key)
	
	for key in to_remove:
		broken_tiles.erase(key)
	
	if broken_tiles.size() > 0:
		queue_redraw()

func has_tile_at(grid_pos: Vector2i) -> bool:
	var key = "%d,%d" % [grid_pos.x, grid_pos.y]
	return active_tiles.has(key)

func clear_all_tiles():
	active_tiles.clear()
	reset_breaking()
	broken_tiles.clear()
	queue_redraw()
	print("🧹 清除所有瓷砖")

func get_active_tile_count() -> int:
	return active_tiles.size()

func _process(delta):
	update_breaking(delta)
	update_broken_tiles(delta)

func _draw():
	var scaled_size = get_scaled_tile_size()
	
	# 绘制活跃的瓷砖
	for key in active_tiles:
		var parts = key.split(",")
		var grid_pos = Vector2i(int(parts[0]), int(parts[1]))
		var tile_type_id = active_tiles[key]
		
		var world_pos = grid_to_world(grid_pos)
		var draw_pos = Vector2(floor(world_pos.x), floor(world_pos.y))
		var tile_rect = Rect2(draw_pos, Vector2(scaled_size, scaled_size))
		
		# 获取颜色
		var tile_color = default_tile_color
		var border_color = default_border_color
		
		if tile_types_node:
			for tile in tile_types_node.tile_colors:
				if tile.id == tile_type_id:
					tile_color = tile.color
					border_color = tile.border
					break
		
		# 绘制瓷砖
		draw_rect(tile_rect, tile_color, true)
		draw_rect(tile_rect, border_color, false, max(1.0, zoom_level))
		
		# 绘制破坏效果
		if key == breaking_tile_key:
			draw_breaking_progress(draw_pos, scaled_size)
	
	# 绘制破碎动画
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

func _on_window_resized():
	update_grid_position()
