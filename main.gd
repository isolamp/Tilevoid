extends Node2D

@onready var tile_grid = $TileGrid

var tile_types
var inventory
var input_handler

func _ready():
	print("🎮 游戏启动 - 最终正确版")
	
	# 创建瓷砖类型系统
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	print("🎨 瓷砖类型系统已创建")
	
	# 创建物品栏
	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	add_child(inventory)
	inventory.setup(tile_types, tile_grid)
	print("🎒 物品栏已创建 (距底部150像素)")
	
	# 创建输入处理器
	setup_input_handler()
	
	# 连接系统
	tile_grid.set_tile_types_node(tile_types)
	
	print("✅ 系统初始化完成")
	print("🧱 当前瓷砖数量: ", tile_grid.get_active_tile_count())
	print("🎨 可用颜色: 红橙黄绿青蓝紫+灰+白")
	print("")
	print("🎮 控制说明:")
	print("")
	print("🖱️ 鼠标控制:")
	print("  数字键1-9: 切换瓷砖颜色")
	print("  Tab键: 循环切换颜色")
	print("  F9: 显示/隐藏物品栏")
	print("  点击物品栏: 选择颜色")
	print("")
	print("📱 触摸控制:")
	print("  点击物品栏: 选择颜色")
	print("")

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
	else:
		print("💻 检测到桌面平台，使用鼠标输入")
		input_handler = Node.new()
		input_handler.set_script(load("res://mouse_input.gd"))
		input_handler.tile_grid = tile_grid
		input_handler.inventory = inventory
		add_child(input_handler)
	
	print("🎮 输入处理器已创建")

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F10:
				# 调试信息
				print("=== 调试信息 ===")
				print("瓷砖数量: ", tile_grid.get_active_tile_count())
				print("当前瓷砖类型ID: ", tile_grid.current_tile_type_id)
				print("物品栏显示: ", inventory.visible)
				print("当前选中槽位: ", inventory.current_selected + 1)
				print("===============")
