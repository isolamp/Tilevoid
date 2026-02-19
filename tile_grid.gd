extends Node2D

@export var tile_size: int = 32
var data_manager: TileDataManager
var view_manager: TileViewManager
var batch_loader: TileBatchLoader
var current_tile_type_id: String = "tile_0"

# 动画相关配置
var _placed_tiles_anim = {} 
const PLACED_ANIM_DURATION = 0.2
const PLACED_START_SCALE = 1.2

# --- 像素纹理样式配置 ---
const STRIPE_HEIGHT = 4.0      
const LINE_THICKNESS = 1.0     
const BORDER_WIDTH = 0.8       
const L_SHADOW_WIDTH = 2.0     
const SEVEN_HIGHLIGHT_WIDTH = 1.5 

func _ready():
	data_manager = TileDataManager.new()
	view_manager = TileViewManager.new(tile_size)
	batch_loader = TileBatchLoader.new()
	batch_loader.set_callbacks(_on_tile_load_request, _on_batch_complete)
	
	var v_size = get_viewport().get_visible_rect().size
	view_manager.apply_view_settings(v_size / 2.0, 5.0)
	call_deferred("place_test_tile")

func set_tile_types_node(node):
	if node: data_manager.setup(node, 50000)

func set_current_tile_type_id(type_id: String): 
	current_tile_type_id = type_id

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
	view_manager.mark_cache_dirty()
	queue_redraw()

func activate_tile(grid_pos: Vector2i):
	if data_manager.activate_tile(grid_pos, current_tile_type_id):
		_placed_tiles_anim[grid_pos] = {
			"time": PLACED_ANIM_DURATION,
			"scale": PLACED_START_SCALE
		}
		view_manager.mark_cache_dirty()
		queue_redraw()

func deactivate_tile(grid_pos: Vector2i, animate: bool = true):
	if grid_pos == Vector2i.ZERO: return
	var tile_data = data_manager.deactivate_tile(grid_pos)
	if tile_data.size() > 0:
		if _placed_tiles_anim.has(grid_pos): _placed_tiles_anim.erase(grid_pos)
		if animate:
			var s_size = get_scaled_tile_size()
			var center = grid_to_world(grid_pos) + Vector2(s_size*0.5, s_size*0.5)
			data_manager.create_broken_animation(tile_data, center, s_size)
		view_manager.mark_cache_dirty()
		queue_redraw()

func has_tile_at(grid_pos: Vector2i) -> bool: return data_manager.has_tile_at(grid_pos)

func _process(delta):
	var needs_redraw = false
	if _placed_tiles_anim.size() > 0:
		var to_remove = []
		for gp in _placed_tiles_anim:
			_placed_tiles_anim[gp].time -= delta
			var t = 1.0 - (_placed_tiles_anim[gp].time / PLACED_ANIM_DURATION)
			_placed_tiles_anim[gp].scale = lerp(PLACED_START_SCALE, 1.0, clamp(t, 0.0, 1.0))
			if _placed_tiles_anim[gp].time <= 0: to_remove.append(gp)
		for gp in to_remove: _placed_tiles_anim.erase(gp)
		needs_redraw = true
	
	if data_manager.update_broken_animations(delta): needs_redraw = true
	batch_loader.process_loading_queue()
	if needs_redraw: queue_redraw()

func _draw():
	var visible_cache = view_manager.update_visible_tiles_cache(data_manager.active_tiles, data_manager.tile_types_node)
	var z = get_view_zoom()
	
	visible_cache.sort_custom(func(a, b):
		var pos_a = world_to_grid(a.rect.position + a.rect.size * 0.5)
		var pos_b = world_to_grid(b.rect.position + b.rect.size * 0.5)
		if pos_a.y != pos_b.y: return pos_a.y < pos_b.y
		return pos_a.x < pos_b.x
	)

	for cached in visible_cache:
		var center_pos = cached.rect.position + cached.rect.size * 0.5
		var g_pos = world_to_grid(center_pos)
		var target_rect = cached.rect
		
		if _placed_tiles_anim.has(g_pos):
			var anim = _placed_tiles_anim[g_pos]
			var anim_size = cached.rect.size * anim.scale
			target_rect = Rect2(center_pos - anim_size * 0.5, anim_size)
		
		_draw_dynamic_retro_tile(target_rect, cached.color, z, g_pos)

	var broken_tiles = data_manager.get_broken_tiles()
	for key in broken_tiles:
		for piece in broken_tiles[key].pieces:
			var p_size = piece.size * piece.scale
			draw_rect(Rect2(piece.position - Vector2(p_size*0.5, p_size*0.5), Vector2(p_size, p_size)), Color(piece.color, piece.alpha), true)

func _get_mixed_border_color(base_c: Color, neighbor_pos: Vector2i) -> Color:
	var neighbor_id = data_manager.active_tiles.get(neighbor_pos)
	var neighbor_c = data_manager.tile_types_node.get_color_by_id(neighbor_id) if neighbor_id else base_c
	
	# 混合两种颜色 (如果是同色，混合结果还是原色)
	var mixed = base_c.lerp(neighbor_c, 0.5)
	# 统一进行深色处理：降低明度(v)，提高饱和度(s)以保证色彩不发灰
	return Color.from_hsv(mixed.h, clamp(mixed.s + 0.2, 0.0, 1.0), mixed.v * 0.45)

func _draw_dynamic_retro_tile(rect: Rect2, base_color: Color, z: float, g_pos: Vector2i):
	var b_w = BORDER_WIDTH * z
	var l_s = L_SHADOW_WIDTH * z
	var s_h = SEVEN_HIGHLIGHT_WIDTH * z
	
	# 默认独立边界色（用于没有邻居的情况）
	var solo_border = Color.from_hsv(base_color.h, clamp(base_color.s + 0.2, 0.0, 1.0), base_color.v * 0.4)
	
	# A. 动态边界绘制
	var dirs = [
		{"dir": Vector2i.UP, "rect": Rect2(rect.position.x, rect.position.y, rect.size.x, b_w)},
		{"dir": Vector2i.DOWN, "rect": Rect2(rect.position.x, rect.end.y - b_w, rect.size.x, b_w)},
		{"dir": Vector2i.LEFT, "rect": Rect2(rect.position.x, rect.position.y, b_w, rect.size.y)},
		{"dir": Vector2i.RIGHT, "rect": Rect2(rect.end.x - b_w, rect.position.y, b_w, rect.size.y)}
	]
	
	for d in dirs:
		if has_tile_at(g_pos + d.dir):
			# 存在邻居：绘制混合深色连线
			draw_rect(d.rect, _get_mixed_border_color(base_color, g_pos + d.dir), true)
		else:
			# 无邻居：绘制默认深色勾边
			draw_rect(d.rect, solo_border, true)

	# B. 填充
	var inner_rect = rect.grow(-b_w)
	if inner_rect.size.x <= 0 or inner_rect.size.y <= 0: return
	draw_rect(inner_rect, base_color, true)
	
	# C. 内部高光与阴影
	var high_col = base_color.lightened(0.4)
	var shad_col = base_color.darkened(0.3)
	
	draw_rect(Rect2(inner_rect.position.x, inner_rect.position.y, inner_rect.size.x, s_h), high_col, true)
	draw_rect(Rect2(inner_rect.end.x - s_h, inner_rect.position.y, s_h, inner_rect.size.y), high_col, true)
	draw_rect(Rect2(inner_rect.position.x, inner_rect.position.y, l_s, inner_rect.size.y), shad_col, true)
	draw_rect(Rect2(inner_rect.position.x, inner_rect.end.y - l_s, inner_rect.size.x, l_s), shad_col, true)
	
	# D. 纹理条纹
	var h_stripe = STRIPE_HEIGHT * z
	var line_t = LINE_THICKNESS * z
	var y_shift = fmod(abs(hash(g_pos)) * 0.1, h_stripe)
	var curr_y = inner_rect.position.y - y_shift
	
	while curr_y < inner_rect.end.y:
		if curr_y >= inner_rect.position.y:
			var line_rect = Rect2(inner_rect.position.x, curr_y, inner_rect.size.x, line_t)
			var clip = line_rect.intersection(inner_rect)
			if clip.size.y > 0: draw_rect(clip, base_color.darkened(0.15), true)
			
			var h_pos_y = curr_y + line_t 
			if h_pos_y < inner_rect.end.y:
				var h_rect = Rect2(inner_rect.position.x, h_pos_y, inner_rect.size.x, line_t)
				var h_clip = h_rect.intersection(inner_rect)
				if h_clip.size.y > 0: draw_rect(h_clip, base_color.lightened(0.15), true)
		curr_y += h_stripe

	# E. 顶点颜色映射
	var cp = max(line_t * 2.0, b_w * 2.0)
	draw_rect(Rect2(rect.position, Vector2(cp, cp)), high_col, true)
	draw_rect(Rect2(Vector2(rect.end.x - cp, rect.position.y), Vector2(cp, cp)), high_col, true)
	draw_rect(Rect2(Vector2(rect.position.x, rect.end.y - cp), Vector2(cp, cp)), shad_col, true)
	draw_rect(Rect2(rect.end - Vector2(cp, cp), Vector2(cp, cp)), shad_col, true)

func _on_tile_load_request(gp): activate_tile(gp)
func _on_batch_complete():
	view_manager.mark_cache_dirty()
	queue_redraw()
