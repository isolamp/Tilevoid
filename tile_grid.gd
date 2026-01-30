# tile_grid.gd - 修复破坏进度圆圈大小和触摸逻辑

extends Node2D

@export var tile_size_base: int = 32  # 改名为tile_size_base，避免冲突
@export var default_tile_color: Color = Color(0.9, 0.9, 0.9, 1.0)
@export var default_border_color: Color = Color(0.7, 0.7, 0.7, 1.0)
@export var initial_breaking_time: float = 1.0

var data_manager: TileDataManager
var view_manager: TileViewManager
var damage_system: TileDamageSystem
var batch_loader: TileBatchLoader

# 公开破坏状态属性
var is_breaking: bool = false
var breaking_timer: float = 0.0
var tile_breaking_time: float = 1.0

# 当前瓷砖类型ID
var current_tile_type_id: String = "tile_0"

# 触摸状态
var breaking_start_pos: Vector2 = Vector2.ZERO  # 新增：记录破坏开始位置

# 调试
var debug_enabled = true

func _ready():
	print("🧱 瓷砖网格初始化")
	init_subsystems()
	call_deferred("place_test_tile")
	update_viewport()
	queue_redraw()

func init_subsystems():
	data_manager = TileDataManager.new()
	
	var config_mgr = get_tree().root.find_child("ConfigManager", true, false)
	if config_mgr and config_mgr.has_method("get_value"):
		var max_tiles = config_mgr.get_value("performance", "max_tiles", 10000)
		data_manager.max_tiles = max_tiles
	
	view_manager = TileViewManager.new(tile_size_base)
	damage_system = TileDamageSystem.new(initial_breaking_time)
	batch_loader = TileBatchLoader.new()
	batch_loader.set_callbacks(_on_tile_load_request, _on_batch_complete)
	
	tile_breaking_time = initial_breaking_time
	print("✅ 所有子系统初始化完成")

func set_tile_types_node(node):
	if node == null:
		push_error("❌ TileGrid: tile_types_node 为空")
		return
	
	data_manager.setup(node, data_manager.max_tiles)
	print("🔗 瓷砖类型系统已连接")

func place_test_tile():
	var test_pos = Vector2i(0, 0)
	if not has_tile_at(test_pos):
		activate_tile(test_pos)
		print("🧱 放置测试瓷砖在 (0, 0)")

func apply_view_settings(offset: Vector2, zoom: float):
	view_manager.apply_view_settings(offset, zoom)
	queue_redraw()

func get_view_offset() -> Vector2:
	return view_manager.grid_offset

func get_view_zoom() -> float:
	return view_manager.zoom_level

func get_scaled_tile_size() -> float:
	return float(view_manager.get_scaled_tile_size())

func world_to_grid(world_pos: Vector2) -> Vector2i:
	return view_manager.world_to_grid(world_pos, self)

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return view_manager.grid_to_world(grid_pos)

func activate_tile(grid_pos: Vector2i) -> bool:
	if data_manager.activate_tile(grid_pos, current_tile_type_id):
		view_manager.mark_cache_dirty()
		queue_redraw()
		return true
	return false

func deactivate_tile(grid_pos: Vector2i, animate: bool = true) -> bool:
	var tile_data = data_manager.deactivate_tile(grid_pos)
	
	if tile_data.size() > 0:
		if animate:
			var tile_center_world = grid_to_world(grid_pos) + Vector2(get_scaled_tile_size() / 2.0, get_scaled_tile_size() / 2.0)
			var scaled_tile_size = get_scaled_tile_size()
			
			data_manager.create_broken_animation(tile_data, tile_center_world, scaled_tile_size)
		
		view_manager.mark_cache_dirty()
		queue_redraw()
		return true
	
	return false

func start_breaking(grid_pos: Vector2i, start_world_pos: Vector2 = Vector2.ZERO):
	if damage_system.start_breaking(grid_pos):
		is_breaking = true
		breaking_timer = 0.0
		tile_breaking_time = damage_system.breaking_time
		breaking_start_pos = start_world_pos  # 记录开始位置
		queue_redraw()
		print("🔨 开始破坏瓷砖在位置:", grid_pos)

func reset_breaking():
	damage_system.reset_breaking()
	is_breaking = false
	breaking_timer = 0.0
	breaking_start_pos = Vector2.ZERO
	queue_redraw()
	print("❌ 取消破坏")

func check_breaking_cancel(world_pos: Vector2) -> bool:
	if not is_breaking or breaking_start_pos == Vector2.ZERO:
		return false
	
	# 检查移动距离是否超过阈值（瓷砖大小的30%）
	var move_distance = world_pos.distance_to(breaking_start_pos)
	var tile_scaled_size = get_scaled_tile_size()
	
	if move_distance > tile_scaled_size * 0.3:
		reset_breaking()
		return true
	
	return false

func has_tile_at(grid_pos: Vector2i) -> bool:
	return data_manager.has_tile_at(grid_pos)

func clear_all_tiles():
	data_manager.clear_all_tiles()
	reset_breaking()
	view_manager.mark_cache_dirty()
	queue_redraw()
	print("🧹 清除所有瓷砖")

func get_active_tile_count() -> int:
	return data_manager.get_active_tile_count()

func cleanup_old_tiles(target_count: int = 5000):
	data_manager.cleanup_old_tiles(target_count)
	view_manager.mark_cache_dirty()
	queue_redraw()

func load_tiles_batch(tile_positions: Array):
	batch_loader.load_tiles_batch(tile_positions)

func set_current_tile_type_id(type_id: String):
	current_tile_type_id = type_id
	
	if data_manager:
		data_manager.current_tile_type_id = type_id
	
	if debug_enabled:
		print("🎨 设置当前瓷砖类型: ", type_id)

func get_current_tile_type_id() -> String:
	return current_tile_type_id

func _process(delta):
	# 更新破坏进度
	if is_breaking:
		var breaking_result = damage_system.update_breaking(delta)
		breaking_timer = damage_system.breaking_timer
		
		if breaking_result.completed:
			deactivate_tile(breaking_result.position, true)
			is_breaking = false
			breaking_timer = 0.0
			breaking_start_pos = Vector2.ZERO
			print("💥 瓷砖破坏完成!")
	
	# 更新破碎动画
	if data_manager.update_broken_animations(delta):
		queue_redraw()
	
	# 处理批量加载
	var load_result = batch_loader.process_loading_queue()
	if load_result.processed > 0:
		if not load_result.completed:
			view_manager.mark_cache_dirty()
			queue_redraw()
	
	# 每帧都重绘以确保进度条更新
	if is_breaking:
		queue_redraw()

func _draw():
	var scaled_size = get_scaled_tile_size()
	
	var visible_cache = view_manager.update_visible_tiles_cache(
		data_manager.active_tiles,
		data_manager.tile_types_node
	)
	
	# 绘制所有瓷砖
	for cached in visible_cache:
		if cached.rect != null:
			draw_rect(cached.rect, cached.color, true)
			draw_rect(cached.rect, cached.border_color, false, max(1.0, view_manager.zoom_level))
			
			# 如果是正在破坏的瓷砖，绘制进度条
			if cached.key == damage_system.get_breaking_tile_key():
				draw_breaking_progress(cached.rect.position, scaled_size)
	
	# 绘制破碎动画
	var broken_tiles = data_manager.get_broken_tiles()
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

func draw_breaking_progress(pos: Vector2, size: float):
	var progress = damage_system.get_breaking_progress()
	
	if progress >= 1.0:
		var tile_rect = Rect2(pos, Vector2(size, size))
		var black_square_color = Color(0.0, 0.0, 0.0, 0.6)
		draw_rect(tile_rect, black_square_color, true)
	else:
		var center = pos + Vector2(size / 2.0, size / 2.0)
		
		var max_radius = size / 2.0
		var current_radius = max_radius * sqrt(progress)
		
		if current_radius > 0:
			var progress_color = Color(0.0, 0.0, 0.0, 0.6)
			draw_circle(center, current_radius, progress_color)

func update_viewport():
	var viewport_size = get_viewport().size
	view_manager.update_viewport(viewport_size)
	queue_redraw()

func _on_tile_load_request(grid_pos: Vector2i):
	if not has_tile_at(grid_pos):
		activate_tile(grid_pos)

func _on_batch_complete():
	print("🎉 批量加载完成回调")
	view_manager.mark_cache_dirty()
	queue_redraw()

func _on_window_resized():
	update_viewport()
