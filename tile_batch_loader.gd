# tile_batch_loader.gd - 瓷砖批处理加载模块

extends Node

class_name TileBatchLoader

# 加载队列
var loading_queue = []
var is_loading = false
var max_tiles_per_frame = 100

# 回调函数
var on_tile_loaded: Callable
var on_batch_complete: Callable

func _init(tiles_per_frame: int = 100):
    max_tiles_per_frame = tiles_per_frame
    print("📥 批处理加载器初始化 (每帧最大处理: %d)" % max_tiles_per_frame)

func set_callbacks(loaded_callback: Callable, complete_callback: Callable):
    on_tile_loaded = loaded_callback
    on_batch_complete = complete_callback

# === 批量加载 ===

func load_tiles_batch(tile_positions: Array) -> int:
    var valid_positions = 0
    
    for pos in tile_positions:
        if Validator.is_valid_grid_position(pos):
            loading_queue.append(pos)
            valid_positions += 1
    
    if not is_loading and valid_positions > 0:
        is_loading = true
        print("📥 开始批量加载 %d 个有效瓷砖" % valid_positions)
    
    return valid_positions

func process_loading_queue() -> Dictionary:
    if loading_queue.size() == 0 or not is_loading:
        return {"processed": 0, "remaining": 0}
    
    var processed = 0
    var start_time = Time.get_ticks_msec()
    
    while loading_queue.size() > 0 and processed < max_tiles_per_frame:
        var pos = loading_queue.pop_front()
        
        # 调用回调函数处理瓷砖
        if on_tile_loaded:
            on_tile_loaded.call(pos)
        
        processed += 1
    
    var elapsed = Time.get_ticks_msec() - start_time
    
    if loading_queue.size() > 0:
        # 下一帧继续处理
        return {
            "processed": processed,
            "remaining": loading_queue.size(),
            "elapsed_ms": elapsed,
            "completed": false
        }
    else:
        is_loading = false
        
        # 批量完成回调
        if on_batch_complete:
            on_batch_complete.call()
        
        var result = {
            "processed": processed,
            "remaining": 0,
            "elapsed_ms": elapsed,
            "completed": true
        }
        
        print("✅ 批量加载完成，共处理 %d 个瓷砖 (耗时 %dms)" % [processed, elapsed])
        return result

func get_queue_size() -> int:
    return loading_queue.size()

func is_loading_in_progress() -> bool:
    return is_loading

func clear_queue():
    loading_queue.clear()
    is_loading = false
    print("🧹 清除加载队列")

func set_max_tiles_per_frame(max_tiles: int):
    max_tiles_per_frame = max(1, max_tiles)
    print("⚙️ 每帧最大处理数设置为: %d" % max_tiles_per_frame)
