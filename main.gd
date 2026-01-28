# main.gd - 更新集成模块

extends Node2D

@onready var tile_grid = $TileGrid

var tile_types
var inventory
var input_handler

# 管理器引用
var game_managers = {}

func _ready():
	print("🎮 游戏启动 - 修复版")
	
	# 1. 初始化核心系统
	init_core_systems()
	
	# 2. 初始化管理器（可选）
	init_optional_managers()
	
	# 3. 连接系统
	connect_systems()
	
	# 4. 打印状态
	print_status()

func init_core_systems():
	# 创建瓷砖类型系统
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	tile_types.name = "TileTypes"
	print("🎨 瓷砖类型系统已创建")
	
	# 创建物品栏
	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	add_child(inventory)
	inventory.name = "Inventory"
	print("🎒 物品栏已创建")
	
	# 创建输入处理器
	setup_input_handler()
	
	print("✅ 核心系统初始化完成")

func init_optional_managers():
	# 检查是否存在验证器，没有则创建
	if not ResourceLoader.exists("res://validator.gd"):
		print("⚠️ 未找到验证器，使用基本功能")
	else:
		print("✅ 验证器可用")
	
	# 可选：性能监控器
	if ResourceLoader.exists("res://performance_monitor.gd"):
		var perf_monitor = CanvasLayer.new()
		perf_monitor.set_script(load("res://performance_monitor.gd"))
		perf_monitor.name = "PerformanceMonitor"
		add_child(perf_monitor)
		game_managers["perf"] = perf_monitor
		print("📊 性能监控器已启用")

func setup_input_handler():
	var platform = OS.get_name()
	var is_mobile = platform in ["Android", "iOS"]
	
	if is_mobile:
		print("📱 检测到移动平台，使用触摸输入")
		input_handler = Node.new()
		input_handler.set_script(load("res://touch_input.gd"))
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
		add_child(input_handler)
		input_handler.name = "TouchInput"
	else:
		print("💻 检测到桌面平台，使用鼠标输入")
		input_handler = Node.new()
		input_handler.set_script(load("res://mouse_input.gd"))
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
		add_child(input_handler)
		input_handler.name = "MouseInput"
	
	print("🎮 输入处理器已创建")

func connect_systems():
	# 连接物品栏
	if inventory and inventory.has_method("setup"):
		inventory.setup(tile_types, tile_grid)
	
	# 连接瓷砖网格
	if tile_grid and tile_grid.has_method("set_tile_types_node"):
		tile_grid.set_tile_types_node(tile_types)
	
	print("🔗 系统连接完成")

func print_status():
	print("\n=== 系统状态 ===")
	if tile_grid and tile_grid.has_method("get_active_tile_count"):
		print("🧱 当前瓷砖数量: ", tile_grid.get_active_tile_count())
	print("🎨 可用颜色: 白灰红橙黄绿青蓝紫 (9种)")
	print("📊 可选管理器: ", game_managers.keys())
	print("\n🎮 控制说明:")
	print("  数字键1-9: 切换瓷砖颜色")
	print("  Tab键: 循环切换颜色")
	print("  F9: 显示/隐藏物品栏")
	print("  点击物品栏: 选择颜色")
	print("  =/-: 缩放")
	print("  WASD: 移动视角")
	print("  ESC: 退出游戏")
	print("================\n")

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F10:
				# 调试信息
				print("\n=== 调试信息 ===")
				if tile_grid and tile_grid.has_method("get_active_tile_count"):
					print("瓷砖数量: ", tile_grid.get_active_tile_count())
				if inventory:
					print("物品栏显示: ", inventory.visible)
					print("当前选中槽位: ", inventory.current_selected + 1)
				print("================")
			
			KEY_F11:
				var window = get_window()
				window.mode = Window.MODE_FULLSCREEN if window.mode != Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
			
			KEY_ESCAPE:
				get_tree().quit()
