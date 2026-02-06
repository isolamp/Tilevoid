# tile_damage_system.gd - 瓷砖破坏系统模块

extends Node

class_name TileDamageSystem

# 破坏状态
var breaking_tile_key: String = ""
var breaking_progress: float = 0.0
var breaking_time: float = 1.0
var is_breaking: bool = false
var breaking_timer: float = 0.0
var breaking_grid_pos: Vector2i = Vector2i.ZERO

func _init(break_time: float = 1.0):
    breaking_time = break_time
    print("⚒️ 瓷砖破坏系统初始化 (破坏时间: %.1f秒)" % breaking_time)

# === 破坏控制 ===

func start_breaking(grid_pos: Vector2i) -> bool:
    var key = _pos_to_key(grid_pos)
    
    if breaking_tile_key != key:
        reset_breaking()
        breaking_tile_key = key
        breaking_grid_pos = grid_pos
        is_breaking = true
        breaking_timer = 0.0
        breaking_progress = 0.0
        print("🔨 开始破坏位置 %s 的瓷砖" % str(grid_pos))
        return true
    
    return false

func update_breaking(delta: float) -> Dictionary:
    if not is_breaking:
        return {"completed": false, "position": Vector2i.ZERO}
    
    breaking_timer += delta
    breaking_progress = min(breaking_timer / breaking_time, 1.0)
    
    if breaking_timer >= breaking_time:
        var result = {
            "completed": true,
            "position": breaking_grid_pos,
            "key": breaking_tile_key
        }
        reset_breaking()
        print("💥 瓷砖破坏完成: %s" % breaking_tile_key)
        return result
    
    return {"completed": false, "position": breaking_grid_pos}

func reset_breaking():
    if is_breaking:
        print("❌ 取消破坏: %s" % breaking_tile_key)
    
    is_breaking = false
    breaking_progress = 0.0
    breaking_timer = 0.0
    breaking_tile_key = ""
    breaking_grid_pos = Vector2i.ZERO

func get_breaking_progress() -> float:
    return breaking_progress

func get_breaking_tile_key() -> String:
    return breaking_tile_key

func is_currently_breaking() -> bool:
    return is_breaking

# === 工具函数 ===

func _pos_to_key(grid_pos: Vector2i) -> String:
    return "%d,%d" % [grid_pos.x, grid_pos.y]

func set_breaking_time(new_time: float):
    breaking_time = max(0.1, new_time)
    print("⏱️ 破坏时间设置为: %.1f秒" % breaking_time)
