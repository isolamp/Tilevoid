# memory_manager.gd - 修正版（专注于对象清理与监控）
extends Node

class_name MemoryManager

@export var cleanup_threshold_mb: float = 200.0
var check_interval: float = 5.0 # 没必要检测那么快
var last_check_time: float = 0.0

func _ready():
	print("🧠 内存管理器：切换至对象监控模式")

func _process(delta):
	last_check_time += delta
	if last_check_time >= check_interval:
		last_check_time = 0
		check_and_manage()

func check_and_manage():
	var static_mem = OS.get_static_memory_usage() / 1024.0 / 1024.0
	
	if static_mem > cleanup_threshold_mb:
		_perform_smart_cleanup()

func _perform_smart_cleanup():
	var tile_grid = get_tree().root.find_child("TileGrid", true, false)
	if not tile_grid: return

	print("🧹 内存占用 (%.1fMB) 触发智能清理..." % (OS.get_static_memory_usage() / 1024.0 / 1024.0))
	
	# 真正有效的清理手段：
	# 1. 清理 TileGrid 中未使用的视图缓存
	if tile_grid.has_method("cleanup_old_tiles"):
		tile_grid.cleanup_old_tiles(3000) # 激进清理，保留更少的瓷砖
	
	# 2. 这里的关键：如果你的 TileGrid 有大量的 active_logics 没清理，
	# 必须确保在 TileGrid 那边执行了 active_logics.clear() 或相关移除。

func print_memory_stats():
	var static_mem = OS.get_static_memory_usage() / 1024.0 / 1024.0
	# 获取活动对象数量更有参考意义
	var object_count = Performance.get_monitor(Performance.OBJECT_COUNT)
	var node_count = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	
	print("=== 内存与性能报告 ===")
	print("静态内存: %.2f MB" % static_mem)
	print("活动对象: %d (含逻辑脚本)" % object_count)
	print("场景节点: %d" % node_count)
	print("====================")

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_F4:
		print_memory_stats()