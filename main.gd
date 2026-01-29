extends Node2D

@onready var tile_grid = $TileGrid

var tile_types
var inventory
var input_handler
var character
var joystick_manager

func _ready():
	print("🎮 游戏启动 - 统一角色系统")

	# 初始化核心系统
	init_core_systems()

	# 初始化角色和摇杆
	init_character_system()

	# 连接角色到输入处理器
	connect_character_to_input()

	# 打印状态
	print_status()

func init_core_systems():
	print("🔧 初始化核心系统...")

	# 创建瓷砖类型系统
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	tile_types.name = "TileTypes"
	print("✅ 瓷砖类型系统")

	# 创建物品栏
	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	add_child(inventory)
	inventory.name = "Inventory"
	print("✅ 物品栏系统")

	# 根据平台创建输入处理器
	var platform = OS.get_name()
	var is_mobile = platform in ["Android", "iOS"]

	if is_mobile:
		print("📱 移动平台，使用触摸输入")
		# 创建触摸输入处理器
		input_handler = Node.new()
		input_handler.set_script(load("res://touch_input.gd"))
		add_child(input_handler)
		input_handler.name = "TouchInput"
		# 设置属性
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
	else:
		print("💻 桌面平台，使用鼠标输入")
		# 创建鼠标输入处理器
		input_handler = Node.new()
		input_handler.set_script(load("res://mouse_input.gd"))
		add_child(input_handler)
		input_handler.name = "MouseInput"
		# 设置属性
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

	# 所有平台都创建角色
	# 创建角色
	character = Sprite2D.new()
	character.set_script(load("res://character.gd"))
	character.name = "Character"
	add_child(character)
	print("✅ 角色控制器")

	# 根据平台设置控制方式
	var platform = OS.get_name()
	var is_mobile = platform in ["Android", "iOS"]

	if is_mobile:
		# 移动平台创建摇杆
		joystick_manager = CanvasLayer.new()
		joystick_manager.set_script(load("res://joystick_manager.gd"))
		joystick_manager.name = "JoystickManager"
		add_child(joystick_manager)
		print("✅ 摇杆管理器")

		# 连接角色到系统
		if joystick_manager and joystick_manager.has_method("get_joystick"):
			var joystick = joystick_manager.get_joystick()
			if joystick and character.has_method("setup_systems"):
				character.setup_systems(tile_grid, joystick)
				print("✅ 角色已连接到瓷砖网格和摇杆")
	else:
		# 桌面平台：角色仅连接到瓷砖网格，键盘控制将通过character.gd中的_input处理
		if character.has_method("setup_systems"):
			character.setup_systems(tile_grid, null)
			print("✅ 角色已连接到瓷砖网格（键盘控制）")

	# 确保角色可见
	character.visible = true
	print("👁️ 角色可见性:", character.visible)

func connect_character_to_input():
	"""连接角色到输入处理器"""
	if input_handler and character:
		# 使用直接属性赋值
		input_handler.character = character
		print("🔗 角色已连接到输入处理器")

func print_status():
	var line = "========================================"

	print("\n" + line)
	print("🎮 游戏状态")
	print(line)

	var platform = OS.get_name()
	var platform_text = "桌面端" if platform not in ["Android", "iOS"] else "移动端"
	print("📱 平台: " + platform_text)

	if tile_grid and tile_grid.has_method("get_active_tile_count"):
		var count = tile_grid.get_active_tile_count()
		print("🧱 瓷砖数量: " + str(count))

	if character:
		print("🧍 角色: 已创建")
		print("  位置: " + str(character.position))
		print("  可见: " + str(character.visible))
	else:
		print("🧍 角色: 未创建")

	if joystick_manager and joystick_manager.has_method("get_joystick"):
		var joystick = joystick_manager.get_joystick()
		if joystick:
			print("🎮 摇杆: 已创建")
			print("  可见: " + str(joystick.visible))

	print("\n" + line)
	print("🎮 控制说明")
	print(line)

	if platform in ["Android", "iOS"]:
		print("📱 移动端控制:")
		print("  双指捏合: 缩放")
		print("  双指拖动: 移动视角")
		print("  单指点击: 放置/破坏瓷砖")
		print("  单指拖动: 连续放置")
		print("  摇杆: 控制角色移动")
		print("  点击物品栏: 选择颜色")
		print("  重置角色位置: R键")
	else:
		print("💻 桌面端控制:")
		print("  鼠标滚轮: 缩放")
		print("  中键拖动: 移动视角")
		print("  左键点击: 放置/破坏瓷砖")
		print("  左键拖动: 连续放置")
		print("  WASD/方向键: 控制角色移动")
		print("  数字键1-9: 选择颜色")
		print("  Tab键: 循环切换颜色")
		print("  R键: 重置角色位置")

	print("  显示/隐藏物品栏: F9键")
	print("  调试信息: F10键")
	print("  退出游戏: ESC键")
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
				print_debug_info()
			KEY_ESCAPE:
				print("👋 游戏退出")
				get_tree().quit()

func print_debug_info():
	print("🔧 系统调试信息:")
	print("  瓷砖数量:", tile_grid.get_active_tile_count() if tile_grid else "N/A")
	print("  物品栏显示:", "是" if inventory and inventory.visible else "否")
	print("  当前选中颜色:", inventory.current_selected + 1 if inventory else "N/A")

	if character:
		print("  角色位置:", character.position)
		print("  角色可见:", character.visible)
		print("  角色缩放:", character.scale)
