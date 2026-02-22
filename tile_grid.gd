extends Node2D

@export var tile_size: int = 32
var data_manager: TileDataManager
var current_tile_type_id: String = "tile_0"

var _placed_tiles_anim = {}
const PLACED_ANIM_DURATION = 0.2
const PLACED_START_SCALE = 1.2

const STRIPE_HEIGHT = 4.0
const LINE_THICKNESS = 1.0
const BORDER_WIDTH = 0.8
const L_SHADOW_WIDTH = 2.0
const SEVEN_HIGHLIGHT_WIDTH = 1.5

func _ready():
	data_manager = TileDataManager.new()
	scale = Vector2(5.0, 5.0)
	call_deferred("place_test_tile")

func set_tile_types_node(node):
	if node: data_manager.setup(node, 50000)

# 补回这个被我误删的函数！
func set_current_tile_type_id(type_id: String):
	current_tile_type_id = type_id

func place_test_tile():
	if not has_tile_at(Vector2i.ZERO): activate_tile(Vector2i.ZERO)

func world_to_grid(world_pos: Vector2) -> Vector2i:
	var local_pos = to_local(world_pos)
	return Vector2i(floor(local_pos.x / tile_size), floor(local_pos.y / tile_size))

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return to_global(Vector2(grid_pos) * float(tile_size))

func get_view_zoom() -> float: return scale.x
func get_scaled_tile_size() -> float: return tile_size * scale.x

func activate_tile(grid_pos: Vector2i):
	if data_manager.activate_tile(grid_pos, current_tile_type_id):
		_placed_tiles_anim[grid_pos] = {"time": PLACED_ANIM_DURATION, "scale": PLACED_START_SCALE}
		queue_redraw()

func deactivate_tile(grid_pos: Vector2i, animate: bool = true):
	if grid_pos == Vector2i.ZERO: return
	var tile_data = data_manager.deactivate_tile(grid_pos)
	if not tile_data.is_empty():
		if _placed_tiles_anim.has(grid_pos): _placed_tiles_anim.erase(grid_pos)
		if animate:
			var center = Vector2(grid_pos) * float(tile_size) + Vector2(tile_size/2.0, tile_size/2.0)
			data_manager.create_broken_animation(tile_data, center, tile_size)
		queue_redraw()

func has_tile_at(grid_pos: Vector2i) -> bool:
	return data_manager.has_tile_at(grid_pos)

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
	if needs_redraw: queue_redraw()

func _draw():
	for key in data_manager.active_tiles:
		var parts = key.split(",")
		var g_pos = Vector2i(int(parts[0]), int(parts[1]))
		var type_id = data_manager.active_tiles[key]
		var color = data_manager.tile_types_node.get_color_by_id(type_id)
		var rect = Rect2(Vector2(g_pos) * float(tile_size), Vector2(tile_size, tile_size))
		if _placed_tiles_anim.has(g_pos):
			var anim = _placed_tiles_anim[g_pos]
			var center = rect.get_center()
			var anim_size = rect.size * anim.scale
			rect = Rect2(center - anim_size * 0.5, anim_size)
		_draw_dynamic_retro_tile(rect, color, 1.0, g_pos)

	var broken_tiles = data_manager.get_broken_tiles()
	for key in broken_tiles:
		for piece in broken_tiles[key].pieces:
			var p_size = piece.size * piece.scale
			draw_rect(Rect2(piece.position - Vector2(p_size*0.5, p_size*0.5), Vector2(p_size, p_size)), Color(piece.color, piece.alpha), true)

func _draw_dynamic_retro_tile(rect: Rect2, base_color: Color, z: float, g_pos: Vector2i):
	var b_w = BORDER_WIDTH * z
	var l_s = L_SHADOW_WIDTH * z
	var s_h = SEVEN_HIGHLIGHT_WIDTH * z
	var solo_border = Color.from_hsv(base_color.h, clamp(base_color.s + 0.2, 0.0, 1.0), base_color.v * 0.4)
	var dirs = [{"dir": Vector2i.UP, "rect": Rect2(rect.position.x, rect.position.y, rect.size.x, b_w)}, {"dir": Vector2i.DOWN, "rect": Rect2(rect.position.x, rect.end.y - b_w, rect.size.x, b_w)}, {"dir": Vector2i.LEFT, "rect": Rect2(rect.position.x, rect.position.y, b_w, rect.size.y)}, {"dir": Vector2i.RIGHT, "rect": Rect2(rect.end.x - b_w, rect.position.y, b_w, rect.size.y)}]
	for d in dirs:
		if has_tile_at(g_pos + d.dir):
			var key = data_manager._pos_to_key(g_pos + d.dir)
			var nid = data_manager.active_tiles.get(key, "")
			var nc = data_manager.tile_types_node.get_color_by_id(nid) if nid != "" else base_color
			var mixed = base_color.lerp(nc, 0.5)
			draw_rect(d.rect, Color.from_hsv(mixed.h, clamp(mixed.s + 0.2, 0.0, 1.0), mixed.v * 0.45), true)
		else:
			draw_rect(d.rect, solo_border, true)
	var inner_rect = rect.grow(-b_w)
	draw_rect(inner_rect, base_color, true)
	var high_col = base_color.lightened(0.4); var shad_col = base_color.darkened(0.3)
	draw_rect(Rect2(inner_rect.position.x, inner_rect.position.y, inner_rect.size.x, s_h), high_col, true)
	draw_rect(Rect2(inner_rect.end.x - s_h, inner_rect.position.y, s_h, inner_rect.size.y), high_col, true)
	draw_rect(Rect2(inner_rect.position.x, inner_rect.position.y, l_s, inner_rect.size.y), shad_col, true)
	draw_rect(Rect2(inner_rect.position.x, inner_rect.end.y - l_s, inner_rect.size.x, l_s), shad_col, true)
	var h_stripe = STRIPE_HEIGHT * z; var line_t = LINE_THICKNESS * z
	var curr_y = inner_rect.position.y - fmod(abs(hash(g_pos)) * 0.1, h_stripe)
	while curr_y < inner_rect.end.y:
		if curr_y >= inner_rect.position.y:
			var l_rect = Rect2(inner_rect.position.x, curr_y, inner_rect.size.x, line_t).intersection(inner_rect)
			if l_rect.size.y > 0: draw_rect(l_rect, base_color.darkened(0.15), true)
		curr_y += h_stripe
	var cp = max(line_t * 2.0, b_w * 2.0)
	draw_rect(Rect2(rect.position, Vector2(cp, cp)), high_col, true)
	draw_rect(Rect2(rect.end - Vector2(cp, cp), Vector2(cp, cp)), shad_col, true)

func apply_view_settings(_offset, _zoom): pass 
