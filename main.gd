extends Node2D

@onready var tile_grid = $TileGrid
@onready var background_node = $Background
@onready var stars_node = $Stars
@onready var meteors_node = $Meteors

var tile_types
var inventory
var inventory_menu
var inventory_layer: CanvasLayer
var background_layer: CanvasLayer
var input_handler
var character
var player_camera: Camera2D
var _joystick_manager: CanvasLayer
var _start_screen_node: Control
var enemy_manager: Node2D
var _env_glow_layer: CanvasLayer
var _hud_manager: CanvasLayer

var _resources_ready: bool = false
var _transition_started: bool = false

func _ready():
	if tile_grid:
		tile_grid.modulate.a = 0
		tile_grid.visible = false
	if meteors_node: 
		meteors_node.visible = false
	
	background_layer = CanvasLayer.new()
	background_layer.layer = -100
	add_child(background_layer)
	
	if background_node: background_node.reparent(background_layer)
	if stars_node: stars_node.reparent(background_layer)
	
	_env_glow_layer = CanvasLayer.new()
	_env_glow_layer.set_script(load("res://env_glow.gd"))
	add_child(_env_glow_layer)
	
	var start_layer = CanvasLayer.new()
	start_layer.layer = 115
	add_child(start_layer)
	
	_start_screen_node = Control.new()
	_start_screen_node.set_script(load("res://start.gd"))
	start_layer.add_child(_start_screen_node)
	
	if Global.is_restarting:
		start_layer.visible = false
		_start_screen_node.modulate.a = 0
		
	_start_screen_node.connect("user_skipped", _try_crossfade_transition)
	_async_prepare_world()

func _async_prepare_world():
	if not Global._is_loaded:
		await Global.resources_fully_loaded
		
	WorkerThreadPool.add_task(func():
		tile_types = Node.new()
		tile_types.set_script(load("res://tile_types.gd"))
		tile_types.load_protoset_data()
		call_deferred("_deferred_create_nodes")
	)

func _deferred_create_nodes():
	add_child(tile_types)
	
	inventory_layer = CanvasLayer.new()
	inventory_layer.layer = 100
	inventory_layer.visible = false
	add_child(inventory_layer)
	
	inventory = Control.new()
	inventory.name = "Inventory"
	inventory.set_script(load("res://inventory.gd"))
	inventory_layer.add_child(inventory)
	
	inventory_menu = ColorRect.new()
	inventory_menu.name = "InventoryMenu"
	inventory_menu.set_script(load("res://inventory_menu.gd"))
	inventory_layer.add_child(inventory_menu)
	
	character = CharacterBody2D.new()
	character.name = "Character"
	character.set_script(load("res://character.gd"))
	character.modulate.a = 0
	character.visible = false
	add_child(character)
	
	# 连接信号，注意现在接收 character 传出的 text
	character.clicked.connect(_on_character_clicked)
	
	enemy_manager = Node2D.new()
	enemy_manager.set_script(load("res://Red.gd"))
	add_child(enemy_manager)
	
	player_camera = Camera2D.new()
	player_camera.enabled = true
	player_camera.position_smoothing_enabled = true
	character.add_child(player_camera)
	
	if tile_grid and tile_grid.get("view_manager"):
		tile_grid.view_manager.setup_camera(player_camera)
		
	if OS.get_name() in ["Android", "iOS"]:
		_joystick_manager = CanvasLayer.new()
		_joystick_manager.set_script(load("res://joystick_manager.gd"))
		_joystick_manager.layer = 110
		_joystick_manager.visible = false
		add_child(_joystick_manager)
		
	_hud_manager = CanvasLayer.new()
	_hud_manager.set_script(load("res://hud_manager.gd"))
	_hud_manager.layer = 110
	_hud_manager.visible = false
	add_child(_hud_manager)
	
	await get_tree().process_frame
	_finalize_logic_connections()
	_resources_ready = true
	
	if not Global.is_restarting:
		MusicManager.play_track("beginning", 0.5)
		if _start_screen_node.has_method("enable_skip"): 
			_start_screen_node.enable_skip()
	else:
		_instant_start()
		Global.is_restarting = false

# --- 特写调用：时长与字数成正比 ---
func _on_character_clicked(text: String = ""):
	if not character or not tile_grid: return
	
	# 如果文本为空，说明是循环结束清除气泡，不需要拉镜头
	if text.strip_edges() == "": 
		return

	# 计算停留时长：基础 0.6s + 每字 0.08s，最高不超过 3.5s
	var base_duration = 0.6
	var per_char_time = 0.08
	var final_duration = clamp(base_duration + (text.length() * per_char_time), 1.0, 3.5)

	character.set_cinematic_freeze(true)
	
	# 将时长传给 view_manager
	tile_grid.view_manager.trigger_closeup(final_duration, func():
		character.set_cinematic_freeze(false)
	)

func _finalize_logic_connections():
	var platform = OS.get_name()
	input_handler = Node.new()
	input_handler.set_script(load("res://" + ("touch" if platform in ["Android", "iOS"] else "mouse") + "_input.gd"))
	add_child(input_handler)
	
	input_handler.tile_grid = tile_grid
	input_handler.inventory = inventory
	input_handler.character = character
	
	if enemy_manager.has_method("setup"):
		enemy_manager.setup(character)
	elif "player" in enemy_manager:
		enemy_manager.player = character
		
	if input_handler.has_method("set_active"): 
		input_handler.set_active(false)
	if inventory.has_method("setup"): 
		inventory.setup(tile_types, tile_grid)
	if tile_grid.has_method("set_tile_types_node"): 
		tile_grid.set_tile_types_node(tile_types)
		
	if platform in ["Android", "iOS"] and _joystick_manager:
		character.setup_systems(tile_grid, _joystick_manager.get_joystick())
	else:
		character.setup_systems(tile_grid, null)
		
	player_camera.make_current()

func _instant_start():
	_transition_started = true
	if tile_grid: 
		tile_grid.visible = true
		tile_grid.modulate.a = 1.0
	if character: 
		character.visible = true
		character.modulate.a = 1.0
	if meteors_node: 
		meteors_node.visible = true
		meteors_node.reparent(background_layer)
	if _joystick_manager: _joystick_manager.visible = true
	if inventory_layer: inventory_layer.visible = true
	if input_handler and input_handler.has_method("set_active"): 
		input_handler.set_active(true)
	if _hud_manager: _hud_manager.visible = true
	MusicManager.play_track("main_theme", 0.1)
	var sp = _start_screen_node.get_parent()
	if sp: sp.queue_free()

func _try_crossfade_transition():
	if not _resources_ready or _transition_started: return
	_transition_started = true
	
	if tile_grid: tile_grid.visible = true
	if character: character.visible = true
	
	MusicManager.play_track("main_theme", 2.0)
	
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(tile_grid, "modulate:a", 1.0, 1.2)
	tw.tween_property(character, "modulate:a", 1.0, 1.2)
	tw.tween_property(_start_screen_node, "modulate:a", 0.0, 0.8)
	
	tw.tween_callback(func():
		if meteors_node: 
			meteors_node.visible = true
			meteors_node.reparent(background_layer)
		if _joystick_manager: _joystick_manager.visible = true
		if inventory_layer: inventory_layer.visible = true
		if input_handler and input_handler.has_method("set_active"): 
			input_handler.set_active(true)
		if _hud_manager: _hud_manager.visible = true
	).set_delay(0.5)
	
	tw.chain().tween_callback(func():
		_start_screen_node.get_parent().queue_free()
	)
