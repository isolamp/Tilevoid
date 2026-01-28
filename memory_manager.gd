# memory_manager.gd - 内存管理器 (简化版)

extends Node

class_name MemoryManager

# 内存阈值
var warning_threshold_mb = 150
var critical_threshold_mb = 250
var cleanup_threshold_mb = 200

var last_check_time = 0.0
var check_interval = 2.0
var is_monitoring = false
var auto_cleanup_enabled = true

func _ready():
    name = "MemoryManager"
    print("🧠 内存管理器已初始化")
    start_monitoring()

func _process(delta):
    if not is_monitoring:
        return
    
    last_check_time += delta
    if last_check_time >= check_interval:
        last_check_time = 0
        check_memory_usage()

func start_monitoring():
    is_monitoring = true
    print("📈 开始内存监控")

func stop_monitoring():
    is_monitoring = false
    print("📉 停止内存监控")

func check_memory_usage() -> bool:
    # 简化内存检查，使用系统信息
    var mem_info = OS.get_static_memory_usage() / 1024.0 / 1024.0
    var total_mb = mem_info
    
    var status = "✅"
    var is_ok = true
    
    if total_mb > critical_threshold_mb:
        status = "💥"
        is_ok = false
        push_error("❌ 内存使用量过高: %.1f MB" % total_mb)
        
        # 紧急清理
        if auto_cleanup_enabled:
            emergency_cleanup()
            
    elif total_mb > warning_threshold_mb:
        status = "⚠️"
        push_warning("⚠️ 内存使用量警告: %.1f MB" % total_mb)
        
        # 自动清理
        if auto_cleanup_enabled and total_mb > cleanup_threshold_mb:
            perform_cleanup()
    
    # 调试信息
    if OS.is_debug_build():
        print("%s 内存: %.1fMB" % [status, total_mb])
    
    return is_ok

func perform_cleanup():
    print("🧹 执行内存清理...")
    
    # 1. 清理破碎的瓷砖动画
    var tile_grid = get_tree().root.find_child("TileGrid", true, false)
    if tile_grid and tile_grid.has_method("cleanup_old_tiles"):
        tile_grid.call("cleanup_old_tiles")
    
    # 2. 强制垃圾回收
    force_garbage_collection()
    
    print("🧹 内存清理完成")

func emergency_cleanup():
    print("🚨 执行紧急内存清理！")
    
    # 更激进的清理
    var tile_grid = get_tree().root.find_child("TileGrid", true, false)
    if tile_grid and tile_grid.has_method("clear_half_broken_tiles"):
        tile_grid.call("clear_half_broken_tiles")
    
    # 强制垃圾回收
    force_garbage_collection(true)
    
    print("🚨 紧急清理完成")

func force_garbage_collection(aggressive: bool = false):
    # Godot 的垃圾回收提示
    if aggressive:
        # 多次调用以更彻底清理
        for i in range(3):
            Engine.get_main_loop().process_frame.call_deferred()
    else:
        Engine.get_main_loop().process_frame.call_deferred()
    
    print("🗑️ 强制垃圾回收%s" % (" (激进模式)" if aggressive else ""))

func get_memory_stats() -> Dictionary:
    var static_mb = OS.get_static_memory_usage() / 1024.0 / 1024.0
    var dynamic_mb = OS.get_dynamic_memory_usage() / 1024.0 / 1024.0
    
    return {
        "total": static_mb + dynamic_mb,
        "static": static_mb,
        "dynamic": dynamic_mb
    }

func print_memory_stats():
    var stats = get_memory_stats()
    print("=== 内存统计 ===")
    print("总计: %.1f MB" % stats.total)
    print("静态: %.1f MB" % stats.static)
    print("动态: %.1f MB" % stats.dynamic)
    print("================")

func set_thresholds(warning: float, critical: float, cleanup: float):
    warning_threshold_mb = warning
    critical_threshold_mb = critical
    cleanup_threshold_mb = cleanup
    print("📊 内存阈值更新: 警告=%.0fMB, 临界=%.0fMB, 清理=%.0fMB" % [warning, critical, cleanup])

func _input(event):
    # 按F4打印内存统计
    if event is InputEventKey and event.pressed and event.keycode == KEY_F4:
        print_memory_stats()
        get_viewport().set_input_as_handled()
