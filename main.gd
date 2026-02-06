extends Node2D

@onready var tile_grid = $TileGrid
@onready var background_node = $Background
@onready var stars_node = $Stars
@onready var meteors_node = $Meteors

var tile_types
var inventory
var inventory_menu  # <--- 新增：大背包菜单变量
var inventory_layer: CanvasLayer 
var background_layer: CanvasLayer 
var input_handler
var character
var player_camera: Camera2D

func _ready():
	print("🎮 启动：多层画布系统")
	init_core_systems()
	init_character_system()
	connect_character_to_input()

func init_core_systems():
	# 1. 初始化瓷砖类型数据
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	tile_types.name = "TileTypes"
	if tile_types.has_method("load_protoset_data"):
		tile_types.load_protoset_data()

	# 2. 创建背景层
	background_layer = CanvasLayer.new()
	background_layer.layer = -100
	add_child(background_layer)
	if background_node: background_node.reparent(background_layer)
	if stars_node: stars_node.reparent(background_layer)
	if meteors_node: meteors_node.reparent(background_layer)

	# 3. 创建 UI 层
	inventory_layer = CanvasLayer.new()
	inventory_layer.layer = 100
	add_child(inventory_layer)

	# --- 物品栏系统初始化 ---
	# A. 底部快捷栏 (Hotbar)
	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	inventory_layer.add_child(inventory) 
	inventory.name = "Inventory"

	# B. 全物品选择大菜单 (InventoryMenu) - 这是你想要的功能
	inventory_menu = ColorRect.new()
	inventory_menu.set_script(load("res://inventory_menu.gd"))
	inventory_layer.add_child(inventory_menu)
	inventory_menu.name = "InventoryMenu"
	# -----------------------

	# 4. 输入处理器
	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		input_handler = Node.new()
		input_handler.set_script(load("res://touch_input.gd"))
	else:
		input_handler = Node.new()
		input_handler.set_script(load("res://mouse_input.gd"))
	add_child(input_handler)

	input_handler.tile_grid = tile_grid
	input_handler.inventory = inventory

	# 配置各个 UI 节点
	if inventory.has_method("setup"):
		inventory.setup(tile_types, tile_grid)
	
	# 初始化大背包的数据
	if inventory_menu.has_method("update_menu"):
		inventory_menu.update_menu(tile_types, inventory)

	if tile_grid.has_method("set_tile_types_node"):
		tile_grid.set_tile_types_node(tile_types)

func init_character_system():
	character = CharacterBody2D.new()
	character.set_script(load("res://character.gd"))
	character.name = "Character"
	add_child(character)

	player_camera = Camera2D.new()
	player_camera.position_smoothing_enabled = true
	player_camera.position_smoothing_speed = 8.0
	character.add_child(player_camera)
	player_camera.make_current()

	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		var joystick_manager = CanvasLayer.new()
		joystick_manager.set_script(load("res://joystick_manager.gd"))
		joystick_manager.layer = 110 
		add_child(joystick_manager)
		await get_tree().process_frame
		character.setup_systems(tile_grid, joystick_manager.get_joystick())
	else:
		character.setup_systems(tile_grid, null)

func connect_character_to_input():
	if input_handler:
		input_handler.character = character

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			# F9 现在切换大背包菜单，而不是隐藏快捷栏
			KEY_F9: 
				inventory_menu.visible = not inventory_menu.visible
				if inventory_menu.visible:
					inventory_menu.update_menu(tile_types, inventory)
			KEY_ESCAPE: get_tree().quit()
