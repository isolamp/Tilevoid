# tile_view_manager.gd - 修正缩放与初始中心点
extends Node
class_name TileViewManager

var tile_size: int = 32
var zoom_level: float = 5.0 # 初始放大5倍
var grid_offset = Vector2.ZERO
var visible_tiles_cache = []
var cache_dirty = true

func _init(tile_size_px: int = 32):
	tile_size = tile_size_px

func get_scaled_tile_size() -> float:
	return float(tile_size) * zoom_level

func world_to_grid(world_pos: Vector2, node: Node2D) -> Vector2i:
	var local_pos = node.to_local(world_pos)
	var scaled_size = get_scaled_tile_size()
	if scaled_size <= 0: return Vector2i.ZERO
	return Vector2i(floor((local_pos.x - grid_offset.x) / scaled_size), floor((local_pos.y - grid_offset.y) / scaled_size))

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	var scaled_size = get_scaled_tile_size()
	return grid_offset + Vector2(grid_pos) * scaled_size

func apply_view_settings(offset: Vector2, zoom: float):
	grid_offset = offset
	zoom_level = zoom
	cache_dirty = true

func update_viewport(viewport_size: Vector2):
	grid_offset = viewport_size / 2.0
	cache_dirty = true

func update_visible_tiles_cache(active_tiles: Dictionary, tile_types_node) -> Array:
	if not cache_dirty: return visible_tiles_cache
	visible_tiles_cache.clear()
	var scaled_size = get_scaled_tile_size()
	var viewport_size = DisplayServer.window_get_size()
	
	for key in active_tiles:
		var parts = key.split(",")
		var grid_pos = Vector2i(int(parts[0]), int(parts[1]))
		var world_pos = grid_to_world(grid_pos)
		
		# 简单的屏幕可见性剔除
		if world_pos.x < -scaled_size or world_pos.x > viewport_size.x or \
		   world_pos.y < -scaled_size or world_pos.y > viewport_size.y:
			continue

		var tile_color = Color.WHITE
		var border_color = Color.BLACK
		if tile_types_node:
			var tid = active_tiles[key]
			tile_color = tile_types_node.get_color_by_id(tid)
			border_color = tile_types_node.get_border_by_id(tid)

		visible_tiles_cache.append({
			"rect": Rect2(world_pos, Vector2(scaled_size, scaled_size)),
			"color": tile_color,
			"border_color": border_color,
			"key": key
		})
	cache_dirty = false
	return visible_tiles_cache

func mark_cache_dirty():
	cache_dirty = true
