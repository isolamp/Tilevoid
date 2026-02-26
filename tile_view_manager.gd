extends Node
class_name TileViewManager

# 缩放常量
const ZOOM_NORMAL = Vector2(1.15, 1.15)
const ZOOM_CLOSEUP = Vector2(2.1, 2.1)

var tile_size: int = 32
var zoom_level: float = 5.0
var grid_offset = Vector2.ZERO
var cache_dirty = true

var _camera_ref: Camera2D = null

func _init(tile_size_px: int = 32):
	tile_size = tile_size_px

func setup_camera(cam: Camera2D):
	_camera_ref = cam
	if _camera_ref:
		_camera_ref.zoom = ZOOM_NORMAL

func get_scaled_tile_size() -> float:
	return float(tile_size) * zoom_level

# 坐标转换逻辑
func world_to_grid(world_pos: Vector2) -> Vector2i:
	var scaled_size = get_scaled_tile_size()
	if scaled_size <= 0: return Vector2i.ZERO
	var rel_pos = world_pos - grid_offset
	return Vector2i(floor(rel_pos.x / scaled_size), floor(rel_pos.y / scaled_size))

func grid_to_world(grid_pos: Vector2i) -> Vector2:
	var scaled_size = get_scaled_tile_size()
	return grid_offset + Vector2(grid_pos) * scaled_size

func apply_view_settings(offset: Vector2, zoom: float):
	grid_offset = offset
	zoom_level = zoom
	cache_dirty = true

func mark_cache_dirty():
	cache_dirty = true

# --- 外包的 Zoom 动画逻辑 ---
func trigger_closeup(on_finished: Callable = Callable()):
	if not _camera_ref: return
	
	var tw = _camera_ref.create_tween()
	# 1. 快速切入
	tw.tween_property(_camera_ref, "zoom", ZOOM_CLOSEUP, 0.25)\
		.set_trans(Tween.TRANS_QUINT)\
		.set_ease(Tween.EASE_OUT)
	
	# 2. 定格停留
	tw.tween_interval(0.7)
	
	# 3. 平滑拉回
	tw.tween_property(_camera_ref, "zoom", ZOOM_NORMAL, 0.6)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	
	# 4. 回调通知
	if on_finished.is_valid():
		tw.tween_callback(on_finished)
