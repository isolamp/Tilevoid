# tile_view_manager.gd - 瓷砖视图和网格计算模块

extends Node

class_name TileViewManager

# 视图设置
var tile_size: int = 32
var zoom_level: float = 1.0
var grid_offset = Vector2.ZERO

# 缓存
var visible_tiles_cache = []
var cache_dirty = true
var last_camera_state = {"offset": Vector2.ZERO, "zoom": 1.0}

func _init(tile_size_px: int = 32):
    tile_size = tile_size_px
    print("👁️ 瓷砖视图管理器初始化 (瓷砖大小: %d)" % tile_size)

# === 坐标转换 ===

func get_scaled_tile_size() -> int:
    return int(tile_size * zoom_level)

func world_to_grid(world_pos: Vector2, node: Node2D) -> Vector2i:
    var local_pos = node.to_local(world_pos)
    var scaled_size = get_scaled_tile_size()
    
    if scaled_size <= 0:
        push_warning("⚠️ 缩放尺寸为0或负数")
        return Vector2i.ZERO
    
    var grid_x = int(floor((local_pos.x - grid_offset.x) / float(scaled_size)))
    var grid_y = int(floor((local_pos.y - grid_offset.y) / float(scaled_size)))
    
    return Vector2i(grid_x, grid_y)

func grid_to_world(grid_pos: Vector2i) -> Vector2:
    var scaled_size = get_scaled_tile_size()
    
    var world_x = grid_offset.x + grid_pos.x * scaled_size
    var world_y = grid_offset.y + grid_pos.y * scaled_size
    
    return Vector2(world_x, world_y)

# === 视图控制 ===

func apply_view_settings(offset: Vector2, zoom: float):
    grid_offset = offset
    zoom_level = zoom
    cache_dirty = true

func update_viewport(viewport_size: Vector2):
    grid_offset = viewport_size / 2.0
    grid_offset.x = floor(grid_offset.x)
    grid_offset.y = floor(grid_offset.y)
    cache_dirty = true

# === 可见性缓存 ===

func update_visible_tiles_cache(active_tiles: Dictionary, tile_types_node) -> Array:
    if not cache_dirty:
        return visible_tiles_cache
    
    visible_tiles_cache.clear()
    var scaled_size = get_scaled_tile_size()
    
    if scaled_size <= 0:
        return visible_tiles_cache
    
    # 计算可见区域
    var viewport_size = get_viewport_rect().size
    var visible_rect = _calculate_visible_rect(viewport_size, scaled_size)
    
    for key in active_tiles:
        var grid_pos = _key_to_pos(key)
        var tile_type_id = active_tiles[key]
        
        # 检查是否在可见区域内
        if not _is_position_in_rect(grid_pos, visible_rect):
            continue
        
        var world_pos = grid_to_world(grid_pos)
        var draw_pos = Vector2(floor(world_pos.x), floor(world_pos.y))
        var tile_rect = Rect2(draw_pos, Vector2(scaled_size, scaled_size))
        
        # 获取颜色
        var tile_color = Color.WHITE
        var border_color = Color.BLACK
        if tile_types_node:
            for tile in tile_types_node.tile_colors:
                if tile.id == tile_type_id:
                    tile_color = tile.color
                    border_color = tile.border
                    break
        
        visible_tiles_cache.append({
            "rect": tile_rect,
            "color": tile_color,
            "border_color": border_color,
            "key": key
        })
    
    cache_dirty = false
    return visible_tiles_cache

func get_visible_tiles_cache() -> Array:
    return visible_tiles_cache.duplicate()

func mark_cache_dirty():
    cache_dirty = true

# === 工具函数 ===

func _calculate_visible_rect(viewport_size: Vector2, scaled_size: int) -> Rect2:
    return Rect2(
        -grid_offset.x / scaled_size - 2,
        -grid_offset.y / scaled_size - 2,
        viewport_size.x / scaled_size + 4,
        viewport_size.y / scaled_size + 4
    )

func _is_position_in_rect(pos: Vector2i, rect: Rect2) -> bool:
    return (
        pos.x >= rect.position.x and
        pos.x <= rect.position.x + rect.size.x and
        pos.y >= rect.position.y and
        pos.y <= rect.position.y + rect.size.y
    )

func _key_to_pos(key: String) -> Vector2i:
    var parts = key.split(",")
    return Vector2i(int(parts[0]), int(parts[1]))

func get_viewport_rect() -> Rect2:
    var viewport = get_viewport()
    if viewport:
        return Rect2(Vector2.ZERO, viewport.size)
    return Rect2(0, 0, 1920, 1080)  # 默认值
