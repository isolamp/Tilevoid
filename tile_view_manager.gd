extends Node
class_name TileViewManager

const ZOOM_NORMAL = Vector2(1.15, 1.15)
const ZOOM_CLOSEUP = Vector2(2.1, 2.1)

var tile_size: int = 32
var zoom_level: float = 5.0
var grid_offset = Vector2.ZERO
var cache_dirty = true
var _camera_ref: Camera2D = null
var _current_tween: Tween = null

func _init(tile_size_px: int = 32):
	tile_size = tile_size_px

func setup_camera(cam: Camera2D):
	_camera_ref = cam
	if _camera_ref:
		_camera_ref.zoom = ZOOM_NORMAL

func get_scaled_tile_size() -> float:
	return float(tile_size) * zoom_level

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

# 核心：直接控制缩放状态
func set_closeup(active: bool):
	if not _camera_ref: return
	if _current_tween: _current_tween.kill()
	_current_tween = _camera_ref.create_tween()
	
	if active:
		_current_tween.tween_property(_camera_ref, "zoom", ZOOM_CLOSEUP, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	else:
		_current_tween.tween_property(_camera_ref, "zoom", ZOOM_NORMAL, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# 兼容性函数：防止其他脚本崩溃，但内部转调 set_closeup
func trigger_closeup(_duration: float = 0.0, on_finished: Callable = Callable()):
	set_closeup(true)
	if on_finished.is_valid():
		# 如果还在用定时逻辑的地方，我们简单模拟一下延迟回调
		get_tree().create_timer(_duration if _duration > 0 else 1.0).timeout.connect(on_finished)
