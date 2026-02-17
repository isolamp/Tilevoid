extends Node
class_name TileDataManager

var active_tiles = {}
var broken_tiles = {}
var tile_types_node = null
var current_tile_type_id: String = "tile_0"
var debug_enabled = false # 无限模式下关闭频繁打印以保护性能

func setup(tile_types_ref, _config_max_tiles: int = 0):
	tile_types_node = tile_types_ref

func _pos_to_key(grid_pos: Vector2i) -> String:
	return "%d,%d" % [grid_pos.x, grid_pos.y]

func has_tile_at(grid_pos: Vector2i) -> bool:
	return active_tiles.has(_pos_to_key(grid_pos))

func activate_tile(grid_pos: Vector2i, tile_type_id: String = "") -> bool:
	var type_id = tile_type_id if tile_type_id != "" else current_tile_type_id
	var key = _pos_to_key(grid_pos)
	if not active_tiles.has(key):
		active_tiles[key] = type_id
		return true
	return false

func deactivate_tile(grid_pos: Vector2i) -> Dictionary:
	var key = _pos_to_key(grid_pos)
	if active_tiles.has(key):
		var tile_data = {"type_id": active_tiles[key], "position": grid_pos, "key": key}
		active_tiles.erase(key)
		return tile_data
	return {}

func update_broken_animations(delta: float) -> bool:
	if broken_tiles.is_empty(): return false
	var needs_redraw = false
	var to_remove = []
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		broken_tile.timer += delta
		for piece in broken_tile.pieces:
			piece.velocity.y += piece.gravity * delta
			piece.position += piece.velocity * delta
			if broken_tile.timer > 0.3:
				var fade = (broken_tile.timer - 0.3) / 0.7
				piece.alpha = 1.0 - fade
				piece.scale = 1.0 - fade * 0.5
		if broken_tile.timer >= 1.0: to_remove.append(key)
		else: needs_redraw = true
	for key in to_remove: broken_tiles.erase(key)
	return needs_redraw

func create_broken_animation(tile_data: Dictionary, tile_center_world: Vector2, tile_size: float):
	var tile_color = Color.WHITE
	if tile_types_node:
		for tile in tile_types_node.tile_colors:
			if tile.id == tile_data.type_id:
				tile_color = tile.color
				break
	broken_tiles[tile_data.key] = {
		"pieces": _create_pieces(tile_center_world, tile_color, tile_size),
		"timer": 0.0
	}

func _create_pieces(center: Vector2, color: Color, tile_size: float) -> Array:
	var pieces = []
	for i in range(6):
		var angle = randf_range(0, PI * 2)
		var speed = randf_range(100, 250)
		pieces.append({
			"position": center,
			"velocity": Vector2(cos(angle), sin(angle)) * speed,
			"scale": 1.0,
			"alpha": 1.0,
			"gravity": 500.0,
			"size": randf_range(tile_size * 0.1, tile_size * 0.2),
			"color": color
		})
	return pieces

func get_broken_tiles() -> Dictionary: return broken_tiles
