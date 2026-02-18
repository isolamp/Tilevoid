extends Node2D

@export var tile_size: int = 32
var data_manager: TileDataManager
var view_manager: TileViewManager
var batch_loader: TileBatchLoader
var current_tile_type_id: String = "tile_0"

# 动画相关配置
var _placed_tiles_anim = {} # grid_pos -> {time: float, scale: float}
const PLACED_ANIM_DURATION = 0.2
const PLACED_START_SCALE = 1.2

# 核心样式配置
const GLOW_LAYERS = 3           
const GLOW_MAX_MARGIN = 12.0    
const FIXED_GLOW_INTENSITY = 0.8 

# --- 核心：内部淡色像素暗角 (模拟堆叠感) ---
const VIGNETTE_LAYERS = 4       # 4层叠加，逐层向内缩进
const VIGNETTE_PX_STEP = 2.0    # 每层缩进 2 像素
const VIGNETTE_OPACITY = 0.15   # 每层叠加的浓度（不加黑，仅加深色相）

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

func set_current_tile_type_id(type_id: String): 
	current_tile_type_id = type_id

func _process(delta):
	var needs_redraw = false
	if _placed_tiles_anim.size() > 0:
		var to_remove = []
		for gp in _placed_tiles_anim:
			_placed_tiles_anim[gp].time -= delta
			var t = 1.0 - (_placed_tiles_anim[gp].time / PLACED_ANIM_DURATION)
			_placed_tiles_anim[gp].scale = lerp(PLACED_START_SCALE, 1.0, clamp(t, 0, 1))
			if _placed_tiles_anim[gp].time <= 0: to_remove.append(gp)
		for gp in to_remove: _placed_tiles_anim.erase(gp)
		needs_redraw = true
	
	if data_manager.update_broken_animations(delta): needs_redraw = true
	batch_loader.process_loading_queue()
	if needs_redraw: queue_redraw()

func _draw():
	var visible_cache = view_manager.update_visible_tiles_cache(data_manager.active_tiles, data_manager.tile_types_node)
	
	for cached in visible_cache:
		var center_pos = cached.rect.position + cached.rect.size * 0.5
		var g_pos = world_to_grid(center_pos)
		
		# 1. 外部光晕
		_draw_glow_edges(g_pos, cached.rect, cached.color)
		
		# 2. 瓷砖本体 (处理缩放)
		var target_rect = cached.rect
		if _placed_tiles_anim.has(g_pos):
			var anim = _placed_tiles_anim[g_pos]
			var anim_size = cached.rect.size * anim.scale
			target_rect = Rect2(center_pos - anim_size * 0.5, anim_size)
		
		# 3. 核心渲染逻辑
		_draw_stacked_vignette(target_rect, cached.color)

	# 绘制碎裂
	var broken_tiles = data_manager.get_broken_tiles()
	for key in broken_tiles:
		for piece in broken_tiles[key].pieces:
			var p_size = piece.size * piece.scale
			draw_rect(Rect2(piece.position - Vector2(p_size*0.5, p_size*0.5), Vector2(p_size, p_size)), Color(piece.color, piece.alpha), true)

# 真正的“淡色暗角”：通过逐层叠加同色系透明层来增加边缘浓度
func _draw_stacked_vignette(rect: Rect2, base_color: Color):
	var z = get_view_zoom()
	var step = VIGNETTE_PX_STEP * z
	
	# 先铺满 100% 原始色作为中心基准
	draw_rect(rect, base_color, true)
	
	# 向内进行透明层堆叠，形成明显的阶梯感
	# 边缘重合最多，颜色最浓；中心重合最少，保留原始淡色
	for i in range(VIGNETTE_LAYERS):
		var alpha = VIGNETTE_OPACITY * (float(VIGNETTE_LAYERS - i) / VIGNETTE_LAYERS)
		# 核心：使用同色相、低明度的透明色进行物理堆叠
		var layer_color = Color(base_color.r * 0.8, base_color.g * 0.8, base_color.b * 0.8, alpha)
		
		# 计算这一层的“框”的范围
		var inset = i * step
		var layer_rect = rect.grow(-inset)
		
		if layer_rect.size.x <= 0 or layer_rect.size.y <= 0: break
		
		# 绘制空心边框，通过物理重叠增加饱和度/对比度
		draw_rect(layer_rect, layer_color, false, step)

func _draw_glow_edges(g_pos: Vector2i, rect: Rect2, color: Color):
	var neighbors = {"up": Vector2i(g_pos.x, g_pos.y - 1), "down": Vector2i(g_pos.x, g_pos.y + 1), "left": Vector2i(g_pos.x - 1, g_pos.y), "right": Vector2i(g_pos.x + 1, g_pos.y)}
	for dir in neighbors:
		if not data_manager.has_tile_at(neighbors[dir]):
			var base_alpha = 0.35 
			for i in range(1, GLOW_LAYERS + 1):
				var layer_ext = (GLOW_MAX_MARGIN / GLOW_LAYERS) * i * get_view_zoom()
				var layer_alpha = base_alpha / i
				var glow_color = Color(color, layer_alpha)
				var glow_rect: Rect2
				match dir:
					"up": glow_rect = Rect2(rect.position.x, rect.position.y - layer_ext, rect.size.x, layer_ext)
					"down": glow_rect = Rect2(rect.position.x, rect.position.y + rect.size.y, rect.size.x, layer_ext)
					"left": glow_rect = Rect2(rect.position.x - layer_ext, rect.position.y, layer_ext, rect.size.y)
					"right": glow_rect = Rect2(rect.position.x + rect.size.x, rect.position.y, layer_ext, rect.size.y)
				draw_rect(glow_rect, glow_color, true)

func _on_tile_load_request(gp): activate_tile(gp)
func _on_batch_complete():
	view_manager.mark_cache_dirty()
	queue_redraw()
