# performance_monitor.gd - 最终修正版（无错误）

extends CanvasLayer

@onready var fps_label: Label
@onready var tile_count_label: Label

var update_timer = 0.0
var update_interval = 1.0  # 每秒更新一次
var monitor_enabled = false  # 改为 monitor_enabled，避免与 CanvasLayer.visible 冲突

func _ready():
	name = "PerformanceMonitor"
	layer = 100  # CanvasLayer 使用 layer，不是 z_index
	
	# 创建UI容器
	var container = VBoxContainer.new()
	container.name = "StatsContainer"
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# 创建标签
	fps_label = Label.new()
	fps_label.name = "FPSLabel"
	fps_label.text = "FPS: --"
	
	tile_count_label = Label.new()
	tile_count_label.name = "TileCountLabel"
	tile_count_label.text = "瓷砖: --"
	
	# 添加到容器
	container.add_child(fps_label)
	container.add_child(tile_count_label)
	
	add_child(container)
	
	# 设置标签样式
	fps_label.add_theme_font_size_override("font_size", 14)
	tile_count_label.add_theme_font_size_override("font_size", 14)
	
	# 默认不显示
	monitor_enabled = false
	visible = monitor_enabled
	
	print("📊 性能监控器初始化完成")

func _process(delta):
	if not monitor_enabled:
		return
	
	update_timer += delta
	if update_timer >= update_interval:
		update_timer = 0
		update_stats()

func update_stats():
	# FPS - 这是肯定存在的
	var fps = Engine.get_frames_per_second()
	fps_label.text = "FPS: %d" % fps
	
	# FPS颜色提示
	if fps < 30:
		fps_label.modulate = Color(1, 0.5, 0)  # 橙色警告
	elif fps < 20:
		fps_label.modulate = Color(1, 0, 0)    # 红色严重
	else:
		fps_label.modulate = Color(0, 1, 0)    # 绿色正常
	
	# 瓷砖数量
	var tile_grid = get_tree().root.find_child("TileGrid", true, false)
	if tile_grid and tile_grid.has_method("get_active_tile_count"):
		var total_tiles = tile_grid.get_active_tile_count()
		tile_count_label.text = "瓷砖: %d" % total_tiles

func toggle_visibility():
	monitor_enabled = not monitor_enabled
	visible = monitor_enabled
	print("📊 性能监控器: %s" % ("显示" if monitor_enabled else "隐藏"))

func _input(event):
	# 按F3切换性能监控显示
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		toggle_visibility()
		get_viewport().set_input_as_handled()
