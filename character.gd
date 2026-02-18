extends CharacterBody2D

@export var move_speed: float = 150.0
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
var _last_viewport_size: Vector2 = Vector2.ZERO
var last_message: String = ""
var _start_offset: Vector2 = Vector2.ZERO

# 防止瞬间开关的保护位
var _last_bubble_toggle_time: int = 0
const TOGGLE_COOLDOWN_MS: int = 250

func is_player(): return true
func get_start_offset() -> Vector2: return _start_offset

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	_setup_nodes()
	z_index = 10
	_try_init_bubble()
	_last_viewport_size = get_viewport_rect().size

func _center_self():
	var current_size = get_viewport_rect().size
	if _last_viewport_size != current_size and tile_grid_ref:
		var diff = (current_size - _last_viewport_size) * 0.5
		var new_offset = tile_grid_ref.get_view_offset() + diff
		tile_grid_ref.apply_view_settings(new_offset, tile_grid_ref.get_view_zoom())
		_last_viewport_size = current_size
	global_position = current_size / 2.0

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
	if now - _last_bubble_toggle_time < TOGGLE_COOLDOWN_MS:
		return
	
	_last_bubble_toggle_time = now
	
	if not bubble_instance.get("_is_input_mode"):
		# 打开逻辑
		if bubble_instance.has_method("set_text"):
			bubble_instance.set_text(last_message)
		if bubble_instance.has_method("enter_input_mode"):
			bubble_instance.enter_input_mode()
	else:
		# 关闭逻辑
		if bubble_instance.has_method("exit_input_mode"):
			bubble_instance.exit_input_mode()

func _physics_process(delta):
	if not tile_grid_ref: return
	_center_self()

	if _is_ready_for_death and fsm and fsm.current_state and fsm.current_state.name != "Death":
		if fsm.current_state.has_method("check_void_death"):
			if fsm.current_state.check_void_death(self, tile_grid_ref):
				fsm.force_change_state("Death")
				return

	# 气泡输入模式下禁用移动逻辑
	if is_instance_valid(bubble_instance) and bubble_instance.get("_is_input_mode"):
		return

	var input_vec = _get_input_direction()
	if input_vec.length() > 0.1:
		var move_vec = input_vec * move_speed * (current_tile_size / 32.0) * delta
		var new_offset = tile_grid_ref.get_view_offset() - move_vec
		tile_grid_ref.apply_view_settings(new_offset, tile_grid_ref.get_view_zoom())

	_sync_logic_state(delta, input_vec)

func _sync_logic_state(delta, input_vec):
	current_grid_pos = tile_grid_ref.world_to_grid(global_position)
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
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
	if not fsm:
		fsm = FiniteStateMachine.new()
		fsm.name = "FiniteStateMachine"
		add_child(fsm)
		var ds_script = load("res://FSM/DeathState.gd")
		var ids_script = load("res://FSM/State.gd")
		var ds = Node.new(); ds.set_script(ds_script); ds.name = "Death"
		var ids = Node.new(); ids.set_script(ids_script); ids.name = "Idle"
		fsm.add_child(ds)
		fsm.add_child(ids)
		fsm.initial_state = ids
		fsm.init_fsm()
	_center_self()
	var zoom = tile_grid_ref.get_view_zoom()
	var scaled_tile = tile_grid_ref.tile_size * zoom
	_start_offset = global_position - Vector2(scaled_tile * 0.5, scaled_tile * 0.5)
	tile_grid_ref.apply_view_settings(_start_offset, zoom)
	get_tree().create_timer(0.2).timeout.connect(func(): _is_ready_for_death = true)
