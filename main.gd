extends Node2D

@onready var tile_grid = $TileGrid
# 假设这些节点原本在场景树中，我们通过变量获取它们
@onready var background_node = $Background
@onready var stars_node = $Stars
@onready var meteors_node = $Meteors

var tile_types
var inventory
var inventory_layer: CanvasLayer # UI 层 (在上)
var background_layer: CanvasLayer # 背景层 (在下)
var input_handler
var character
var player_camera: Camera2D

func _ready():
	print("🎮 启动：多层画布系统")
	init_core_systems()
	init_character_system()
	connect_character_to_input()

func init_core_systems():
	# 1. 初始化瓷砖类型
	tile_types = Node.new()
	tile_types.set_script(load("res://tile_types.gd"))
	add_child(tile_types)
	tile_types.name = "TileTypes"
	# --- 关键修复：在 setup 前强制加载数据 ---
	if tile_types.has_method("load_protoset_data"):
		tile_types.load_protoset_data()

	# 2. 创建背景层 (Layer -100，确保在所有物体之下)
	background_layer = CanvasLayer.new()
	background_layer.layer = -100
	add_child(background_layer)

	# 将背景相关节点移动到背景层，这样它们就自动跟随相机了
	if background_node: background_node.reparent(background_layer)
	if stars_node: stars_node.reparent(background_layer)
	if meteors_node: meteors_node.reparent(background_layer)

	# 3. 创建 UI 层 (Layer 100，确保在所有物体之上)
	inventory_layer = CanvasLayer.new()
	inventory_layer.layer = 100
	add_child(inventory_layer)

	inventory = Node2D.new()
	inventory.set_script(load("res://inventory.gd"))
	inventory_layer.add_child(inventory) # 挂载到 UI 层
	inventory.name = "Inventory"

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

	if inventory.has_method("setup"):
		inventory.setup(tile_types, tile_grid)
	if tile_grid.has_method("set_tile_types_node"):
		tile_grid.set_tile_types_node(tile_types)

func init_character_system():
	# 创建物理角色
	character = CharacterBody2D.new()
	character.set_script(load("res://character.gd"))
	character.name = "Character"
	add_child(character)

	# 创建并配置相机
	player_camera = Camera2D.new()
	player_camera.position_smoothing_enabled = true
	player_camera.position_smoothing_speed = 8.0
	character.add_child(player_camera)
	player_camera.make_current()

	# 摇杆也需要放在 UI 层
	var platform = OS.get_name()
	if platform in ["Android", "iOS"]:
		var joystick_manager = CanvasLayer.new()
		joystick_manager.set_script(load("res://joystick_manager.gd"))
		joystick_manager.layer = 110 # 比物品栏更高
		add_child(joystick_manager)
		# 确保摇杆节点已实例化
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
			KEY_F9: inventory.visible = not inventory.visible
			KEY_ESCAPE: get_tree().quit()
