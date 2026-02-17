extends Node2D

@export var tile_size: int = 32
var data_manager: TileDataManager
var view_manager: TileViewManager
var batch_loader: TileBatchLoader
var current_tile_type_id: String = "tile_0"

func _ready():
	data_manager = TileDataManager.new()
	view_manager = TileViewManager.new(tile_size)
	batch_loader = TileBatchLoader.new()
	batch_loader.set_callbacks(_on_tile_load_request, _on_batch_complete)

	# 初始视图中心化
	var v_size = get_viewport().get_visible_rect().size
	view_manager.apply_view_settings(v_size / 2.0, 5.0)
	call_deferred("place_test_tile")

func set_tile_types_node(node):
	if node: data_manager.setup(node, 50000)

func place_test_tile():
	if not has_tile_at(Vector2i.ZERO): activate_tile(Vector2i.ZERO)

func get_view_offset() -> Vector2: return view_manager.grid_offset
func get_view_zoom() -> float: return view_manager.zoom_level
func get_scaled_tile_size() -> float: return view_manager.get_scaled_tile_size()

func world_to_grid(world_pos: Vector2) -> Vector2i: 
	return view_manager.world_to_grid(world_pos)

func grid_to_world(grid_pos: Vector2i) -> Vector2: 
	return view_manager.grid_to_world(grid_pos)

func apply_view_settings(offset: Vector2, zoom: float):
	view_manager.apply_view_settings(offset, zoom)
	queue_redraw()

func activate_tile(grid_pos: Vector2i):
	if data_manager.activate_tile(grid_pos, current_tile_type_id):
		view_manager.mark_cache_dirty()
		queue_redraw()

func deactivate_tile(grid_pos: Vector2i, animate: bool = true):
	# 核心修正：禁止破坏初始瓷砖 (0,0)
	if grid_pos == Vector2i.ZERO:
		return

	var tile_data = data_manager.deactivate_tile(grid_pos)
	if tile_data.size() > 0:
		if animate:
			var s_size = get_scaled_tile_size()
			var center = grid_to_world(grid_pos) + Vector2(s_size*0.5, s_size*0.5)
			data_manager.create_broken_animation(tile_data, center, s_size)
		view_manager.mark_cache_dirty()
		queue_redraw()

func has_tile_at(grid_pos: Vector2i) -> bool: return data_manager.has_tile_at(grid_pos)
func set_current_tile_type_id(type_id: String): current_tile_type_id = type_id

func _process(delta):
	if data_manager.update_broken_animations(delta): queue_redraw()
	batch_loader.process_loading_queue()

func _draw():
	var visible_cache = view_manager.update_visible_tiles_cache(data_manager.active_tiles, data_manager.tile_types_node)
	for cached in visible_cache:
		draw_rect(cached.rect, cached.color, true)
		draw_rect(cached.rect, cached.border_color, false, 1.0)

	var broken_tiles = data_manager.get_broken_tiles()
	for key in broken_tiles:
		for piece in broken_tiles[key].pieces:
			var p_size = piece.size * piece.scale
			draw_rect(Rect2(piece.position - Vector2(p_size*0.5, p_size*0.5), Vector2(p_size, p_size)), Color(piece.color, piece.alpha), true)

func _on_tile_load_request(gp): activate_tile(gp)
func _on_batch_complete():
	view_manager.mark_cache_dirty()
	queue_redraw()
