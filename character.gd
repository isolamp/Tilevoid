extends CharacterBody2D

@export var move_speed: float = 300.0
@export var acceleration: float = 0.2
@export var tilt_amount: float = 0.2
@export var diagonal_threshold: float = 0.38

var sprite: Sprite2D
var collision_shape: CollisionShape2D
var bubble_instance: Control = null
var tile_grid_ref: Node2D = null
var joystick_ref = null
var fsm: Node = null

var current_grid_pos: Vector2i = Vector2i.ZERO
var current_tile_size: float = 32.0
var _is_ready_for_death: bool = false
var last_message: String = ""

var _last_bubble_toggle_time: int = 0
const TOGGLE_COOLDOWN_MS: int = 250

func is_player(): return true

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	_setup_nodes()
	z_index = 10
	_try_init_bubble()
	
	var camera = Camera2D.new()
	camera.enabled = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 10.0
	add_child(camera)

func _setup_nodes():
	sprite = Sprite2D.new()
	add_child(sprite)
	var tex = load("res://textures/parky.png")
	if tex:
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_shape = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 45.0
	collision_shape.shape = shape
	add_child(collision_shape)

func _try_init_bubble():
	if Global.bubble_scene:
		bubble_instance = Global.bubble_scene.instantiate()
		get_tree().root.add_child.call_deferred(bubble_instance)
		if bubble_instance.has_signal("text_updated"):
			bubble_instance.text_updated.connect(func(t): last_message = t)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_bubble)

func _toggle_bubble_input_mode():
	if not is_instance_valid(bubble_instance): return
	var now = Time.get_ticks_msec()
	if now - _last_bubble_toggle_time < TOGGLE_COOLDOWN_MS: return
	_last_bubble_toggle_time = now
	if not bubble_instance.get("_is_input_mode"):
		if bubble_instance.has_method("set_text"): bubble_instance.set_text(last_message)
		if bubble_instance.has_method("enter_input_mode"): bubble_instance.enter_input_mode()
	else:
		if bubble_instance.has_method("exit_input_mode"): bubble_instance.exit_input_mode()

func _physics_process(delta):
	if not tile_grid_ref: return
	if _is_ready_for_death and fsm and fsm.current_state and fsm.current_state.name != "Death":
		if fsm.current_state.has_method("check_void_death"):
			if fsm.current_state.check_void_death(self, tile_grid_ref):
				fsm.force_change_state("Death")
				return
	if is_instance_valid(bubble_instance) and bubble_instance.get("_is_input_mode"):
		velocity = Vector2.ZERO
		return
	var input_vec = _get_input_direction()
	velocity = input_vec * move_speed
	move_and_slide()
	_sync_logic_state(delta, input_vec)

func _sync_logic_state(delta, input_vec):
	current_grid_pos = tile_grid_ref.world_to_grid(global_position)
	# 强制缩放倍数为 4 (基于 32 像素基准)
	current_tile_size = 32.0 * 4.0
	
	if sprite.texture:
		var target_s = current_tile_size / sprite.texture.get_size().x
		sprite.scale = sprite.scale.lerp(Vector2(target_s, target_s), delta * 15.0)
	collision_shape.scale = sprite.scale
	var target_rot = clamp(input_vec.x * tilt_amount * 2.0, -tilt_amount, tilt_amount)
	sprite.rotation = lerp_angle(sprite.rotation, target_rot, delta * 10.0)

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	
	# 对齐瓷砖中心：TileGrid 默认 scale 是 5，tile_size 是 32
	# 逻辑中心 = (0.5, 0.5) * 32 * 5
	var start_pos = Vector2(16.0, 16.0) * tile_grid_ref.scale.x
	global_position = start_pos
	
	if not fsm:
		fsm = FiniteStateMachine.new()
		add_child(fsm)
		var ds = Node.new(); ds.set_script(load("res://FSM/DeathState.gd")); ds.name = "Death"
		var ids = Node.new(); ids.set_script(load("res://FSM/State.gd")); ids.name = "Idle"
		fsm.add_child(ds); fsm.add_child(ids)
		fsm.initial_state = ids
		fsm.init_fsm()
	get_tree().create_timer(0.2).timeout.connect(func(): _is_ready_for_death = true)
