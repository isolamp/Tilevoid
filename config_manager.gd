# config_manager.gd - 配置管理器

extends Node

class_name ConfigManager

# 默认配置
var default_config = {
    "performance": {
        "max_tiles": 10000,
        "visible_tile_cache": true,
        "max_particles": 100,
        "star_count": 150,
        "update_interval": 0.5,
        "draw_distance": 1000
    },
    "graphics": {
        "tile_quality": "high",  # low, medium, high
        "antialiasing": true,
        "vsync": true,
        "fullscreen": false
    },
    "gameplay": {
        "auto_save": true,
        "save_interval": 300,  # 5分钟
        "breaking_time": 1.0,
        "show_fps": true
    },
    "input": {
        "mouse_sensitivity": 1.0,
        "touch_sensitivity": 1.0,
        "zoom_speed": 0.1
    }
}

var current_config = {}
var config_file_path = "user://tilevoid_config.cfg"

func _ready():
    load_config()
    apply_platform_optimizations()
    print("⚙️ 配置管理器已加载")

func load_config():
    var config_file = ConfigFile.new()
    var error = config_file.load(config_file_path)
    
    if error == OK:
        # 从文件加载配置
        for section in default_config.keys():
            if config_file.has_section(section):
                current_config[section] = {}
                for key in default_config[section].keys():
                    if config_file.has_section_key(section, key):
                        current_config[section][key] = config_file.get_value(section, key)
                    else:
                        current_config[section][key] = default_config[section][key]
            else:
                current_config[section] = default_config[section].duplicate(true)
        print("✅ 从文件加载配置")
    else:
        # 使用默认配置
        current_config = deep_copy(default_config)
        print("📄 使用默认配置")
    
    return current_config

func save_config():
    var config_file = ConfigFile.new()
    
    for section in current_config.keys():
        for key in current_config[section].keys():
            config_file.set_value(section, key, current_config[section][key])
    
    var error = config_file.save(config_file_path)
    if error == OK:
        print("💾 配置已保存到: %s" % config_file_path)
    else:
        push_error("❌ 保存配置失败: %d" % error)
    
    return error == OK

func get_value(section: String, key: String, default_value = null):
    if current_config.has(section) and current_config[section].has(key):
        return current_config[section][key]
    elif default_config.has(section) and default_config[section].has(key):
        return default_config[section][key]
    return default_value

func set_value(section: String, key: String, value):
    if not current_config.has(section):
        current_config[section] = {}
    
    current_config[section][key] = value
    
    # 自动保存更改
    save_config()
    
    # 应用更改（如果可能）
    apply_setting_change(section, key, value)

func apply_platform_optimizations():
    var platform = OS.get_name()
    
    match platform:
        "Android", "iOS":
            # 移动端优化
            current_config["performance"]["max_tiles"] = 5000
            current_config["performance"]["star_count"] = 75
            current_config["performance"]["max_particles"] = 50
            current_config["graphics"]["tile_quality"] = "medium"
            current_config["graphics"]["antialiasing"] = false
            print("📱 已应用移动端优化配置")
        
        "HTML5", "Web":
            # Web端优化
            current_config["performance"]["max_tiles"] = 2000
            current_config["performance"]["star_count"] = 50
            current_config["graphics"]["tile_quality"] = "low"
            current_config["graphics"]["vsync"] = false
            print("🌐 已应用Web端优化配置")
        
        _:
            # 桌面端保持高质量
            print("💻 使用桌面端高质量配置")

func apply_setting_change(section: String, key: String, value):
    match section:
        "graphics":
            match key:
                "vsync":
                    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
                "fullscreen":
                    get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
        
        "performance":
            # 应用性能设置
            var monitor = get_tree().root.find_child("PerformanceMonitor", true, false)
            if monitor and key == "update_interval":
                monitor.set_update_interval(value)
    
    print("⚙️ 应用设置更改: %s/%s = %s" % [section, key, str(value)])

func deep_copy(source):
    var copy = {}
    for key in source.keys():
        if typeof(source[key]) == TYPE_DICTIONARY:
            copy[key] = deep_copy(source[key])
        else:
            copy[key] = source[key]
    return copy

func print_current_config():
    print("=== 当前配置 ===")
    for section in current_config.keys():
        print("[%s]" % section)
        for key in current_config[section].keys():
            print("  %s = %s" % [key, str(current_config[section][key])])
    print("================")
