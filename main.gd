extends Node2D

@onready var tile_grid = $TileGrid
var tile_types
var inventory
var input_handler
var character
var joystick_manager
var camera_controller

func _ready():
	print("🎮 游戏启动 - 添加边界跟随相机")
	
	# 初始化所有系统
	init_core_systems()
	init_character_system()
	init_camera_system()
	connect_character_to_input()
	
	print_status()

func init_core_systems():
	print("🔧 初始化核心系统...")
	
	# 瓷砖类型系统
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	tile_types.name = "TileTypes"
	print("✅ 瓷砖类型系统")
	
	# 物品栏系统
	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	add_child(inventory)
	inventory.name = "Inventory"
	print("✅ 物品栏系统")
	
	# 输入系统
	var platform = OS.get_name()
	var is_mobile = platform in ["Android", "iOS"]
	
	if is_mobile:
		print("📱 移动平台，使用触摸输入")
		input_handler = Node.new()
		input_handler.set_script(load("res://touch_input.gd"))
		add_child(input_handler)
		input_handler.name = "TouchInput"
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
	else:
		print("💻 桌面平台，使用鼠标输入")
		input_handler = Node.new()
		input_handler.set_script(load("res://mouse_input.gd"))
		add_child(input_handler)
		input_handler.name = "MouseInput"
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
	
	print("✅ 输入系统")
	
	# 连接物品栏
	if inventory and inventory.has_method("setup"):
		inventory.setup(tile_types, tile_grid)
		print("✅ 物品栏已连接")
	
	# 连接瓷砖网格
	if tile_grid and tile_grid.has_method("set_tile_types_node"):
		tile_grid.set_tile_types_node(tile_types)
		print("✅ 瓷砖网格已连接")

func init_character_system():
	print("👤 初始化角色系统...")
	
	character = Sprite2D.new()
	character.set_script(load("res://character.gd"))
	character.name = "Character"
	add_child(character)
	print("✅ 角色控制器")
	
	var platform = OS.get_name()
	var is_mobile = platform in ["Android", "iOS"]
	
	if is_mobile:
		joystick_manager = CanvasLayer.new()
		joystick_manager.set_script(load("res://joystick_manager.gd"))
		joystick_manager.name = "JoystickManager"
		add_child(joystick_manager)
		print("✅ 摇杆管理器")
		
		if joystick_manager and joystick_manager.has_method("get_joystick"):
			var joystick = joystick_manager.get_joystick()
			if joystick and character.has_method("setup_systems"):
				character.setup_systems(tile_grid, joystick)
				print("✅ 角色已连接到瓷砖网格和摇杆")
	else:
		if character and character.has_method("setup_systems"):
			character.setup_systems(tile_grid, null)
			print("✅ 角色已连接到瓷砖网格（键盘控制）")
	
	if character:
		character.visible = true
		print("👁️ 角色可见性:", character.visible)

func init_camera_system():
	print("📷 初始化相机系统...")
	
	camera_controller = Node.new()
	camera_controller.set_script(load("res://camera_controller.gd"))
	camera_controller.name = "CameraController"
	add_child(camera_controller)
	
	# 设置相机控制器的引用
	if camera_controller:
		camera_controller.tile_grid = tile_grid
		camera_controller.character = character
	
	print("✅ 相机控制器")

func connect_character_to_input():
	if input_handler and character:
		input_handler.character = character
		print("🔗 角色已连接到输入处理器")

func print_status():
	var line = "========================================"
	
	print("\n" + line)
	print("🎮 游戏状态")
	print(line)
	
	var platform = OS.get_name()
	var platform_text = "桌面端" if platform not in ["Android", "iOS"] else "移动端"
	print("📱 平台:", platform_text)
	
	if tile_grid and tile_grid.has_method("get_active_tile_count"):
		var count = tile_grid.get_active_tile_count()
		print("🧱 瓷砖数量:", count)
	
	if character:
		print("🧍 角色: 已创建")
		print("  位置:", character.position)
		print("  可见:", character.visible)
	else:
		print("🧍 角色: 未创建")
	
	if joystick_manager:
		print("🎮 摇杆管理器: 已创建")
	
	if camera_controller:
		print("📷 相机控制器: 已创建")
		# 注意：这里不再直接访问camera_controller的属性
		# 而是通过安全的方式检查
		if "boundary_margin" in camera_controller:
			print("  边界阈值:", camera_controller.boundary_margin)
		if "follow_factor" in camera_controller:
			print("  跟随因子:", camera_controller.follow_factor)
	
	print("\n" + line)
	print("🎮 控制说明")
	print(line)
	
	if platform in ["Android", "iOS"]:
		print("📱 移动端控制:")
		print("  双指捏合: 缩放")
		print("  双指拖动: 移动视角")
		print("  单指点击: 放置/破坏瓷砖")
		print("  单指拖动: 连续放置")
		print("  摇杆: 控制角色移动（边界自动跟随）")
		print("  点击物品栏: 选择颜色")
	else:
		print("💻 桌面端控制:")
		print("  鼠标滚轮: 缩放")
		print("  中键拖动: 移动视角")
		print("  左键点击: 放置/破坏瓷砖")
		print("  左键拖动: 连续放置")
		print("  WASD/方向键: 控制角色移动（边界自动跟随）")
		print("  数字键1-9: 选择颜色")
		print("  Tab键: 循环切换颜色")
	
	print("  显示/隐藏物品栏: F9")
	print("  相机调试信息: F8")
	print("  重置相机视图: F7")
	print("  增加跟随速度: F6")
	print("  减少跟随速度: F5")
	print("  重置角色位置: R")
	print("  退出游戏: ESC")
	print(line)

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F9:
				if inventory:
					inventory.visible = not inventory.visible
					if inventory.visible:
						print("🎒 物品栏: 显示")
					else:
						print("🎒 物品栏: 隐藏")
			KEY_F10:
				print("🔧 系统调试信息:")
				print("  瓷砖数量:", tile_grid.get_active_tile_count() if tile_grid else "N/A")
				if character:
					print("  角色位置:", character.position)
					if "keyboard_input" in character:
						print("  键盘输入:", character.get("keyboard_input"))
			KEY_ESCAPE:
				print("👋 游戏退出")
				get_tree().quit()
