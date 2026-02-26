extends Node
class_name TileBatchLoader

var loading_queue = []
var is_loading = false
var max_tiles_per_frame = 100

var on_tile_loaded: Callable
var on_batch_complete: Callable

func _init(tiles_per_frame: int = 100):
	max_tiles_per_frame = tiles_per_frame

func set_callbacks(loaded_callback: Callable, complete_callback: Callable):
	on_tile_loaded = loaded_callback
	on_batch_complete = complete_callback

func load_tiles_batch(tile_positions: Array) -> int:
	var valid_positions = 0
	for pos in tile_positions:
		# 这里假设存在全局 Validator 或简单的类型检查
		if pos is Vector2i:
			loading_queue.append(pos)
			valid_positions += 1
	
	if not is_loading and valid_positions > 0:
		is_loading = true
	return valid_positions

func process_loading_queue() -> Dictionary:
	if loading_queue.size() == 0 or not is_loading:
		return {"processed": 0, "remaining": 0}
	
	var processed = 0
	var start_time = Time.get_ticks_msec()
	
	while loading_queue.size() > 0 and processed < max_tiles_per_frame:
		var pos = loading_queue.pop_front()
		if on_tile_loaded:
			on_tile_loaded.call(pos)
		processed += 1
	
	var elapsed = Time.get_ticks_msec() - start_time
	
	if loading_queue.size() == 0:
		is_loading = false
		if on_batch_complete:
			on_batch_complete.call()
		return {"processed": processed, "remaining": 0, "elapsed_ms": elapsed, "completed": true}
	
	return {"processed": processed, "remaining": loading_queue.size(), "elapsed_ms": elapsed, "completed": false}

func is_loading_in_progress() -> bool:
	return is_loading

func clear_queue():
	loading_queue.clear()
	is_loading = false
