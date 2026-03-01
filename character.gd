extends CharacterBody2D

signal clicked 

@export var move_speed: float = 350.0
@export var acceleration: float = 0.08 
@export var run_speed_threshold: float = 335.0 

# 惯性偏移配置 - 极大幅度削减
@export var bob_amplitude: float = 1.5    # 降低起伏像素值
@export var bob_frequency: float = 0.012  # 降低频率，让步伐更沉稳
@export var squash_amount: float = 0.03   # 降低挤压感，避免看起来像果冻

var sprite: Sprite2D
var collision_shape: CollisionShape2D
var terminal_instance: Control = null
var tile_grid_ref: Node2D = null
var joystick_ref = null
var fsm: Node = null

# 特写状态控制
var _is_cinematic_freeze: bool = false

var _is_ready_for_death: bool = false
var last_message: String = ""
var _last_terminal_toggle_time: int = 0
const TOGGLE_COOLDOWN_MS: int = 1200 

# 动画与表现控制
var _anim_timer: float = 0.0
var _current_frame: int = 0
var _textures = {}
var _last_dir_key: String = "down"
var _is_idle: bool = true
var _total_time: float = 0.0
var _step_oscillator: float = 0.0

func is_player(): return true

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	_setup_nodes()
	z_index = 10
	_try_init_terminal()

func _setup_nodes():
	_textures["down"] = load("res://textures/moxie_down.png")
	_textures["left"] = load("res://textures/moxie_left.png")
	_textures["right"] = load("res://textures/moxie_right.png")
	_textures["left_run"] = load("res://textures/moxie_left_run.png")
	_textures["right_run"] = load("res://textures/moxie_right_run.png")
	_textures["idle"] = load("res://textures/moxie_normal.png")
	
	sprite = Sprite2D.new()
	sprite.hframes = 4
	sprite.texture = _textures["idle"]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	
	collision_shape = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 45.0
	collision_shape.shape = shape
	add_child(collision_shape)

func _input(event):
	if _is_cinematic_freeze: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local_pos = to_local(get_global_mouse_position())
		if local_pos.length() < (collision_shape.shape.radius * 1.8):
			get_viewport().set_input_as_handled()
			_toggle_terminal_input_mode()

func _physics_process(delta):
	if not tile_grid_ref: return
	
	_total_time += delta
	var vel_len = velocity.length()
	
	# 控制步进振荡频率，移动越快步频越快
	if vel_len > 10.0:
		_step_oscillator += vel_len * delta * bob_frequency
	else:
		_step_oscillator += delta * 1.5 # 极慢的待机呼吸
	
	if _is_cinematic_freeze or (is_instance_valid(terminal_instance) and terminal_instance.get("_is_input_mode")):
		velocity = velocity.lerp(Vector2.ZERO, 0.2)
	else:
		var input_vec = _get_input_direction()
		velocity = velocity.lerp(input_vec * move_speed, acceleration)
		move_and_slide()
	
	if _is_ready_for_death and fsm and fsm.current_state and fsm.current_state.name != "Death":
		if fsm.current_state.has_method("check_void_death"):
			if fsm.current_state.check_void_death(self, tile_grid_ref):
				fsm.force_change_state("Death")
				return

	if not _is_cinematic_freeze:
		_update_animation_logic(delta, vel_len)
	
	_sync_visuals(delta, vel_len)

func _update_animation_logic(delta, vel_len):
	var target_fps: float = 3.0
	
	if vel_len > 10.0:
		target_fps = 1.0 if vel_len >= run_speed_threshold else 2.0
		if _is_idle: _is_idle = false
		
		var angle_deg = rad_to_deg(velocity.angle())
		var is_running = vel_len >= run_speed_threshold
		var new_dir = _last_dir_key
		
		if angle_deg > 60 and angle_deg < 120: new_dir = "down"
		elif angle_deg < -60 and angle_deg > -120: new_dir = "down"
		elif abs(angle_deg) <= 60: 
			new_dir = "right_run" if (is_running and _textures.has("right_run")) else "right"
		else: 
			new_dir = "left_run" if (is_running and _textures.has("left_run")) else "left"
			
		if sprite.texture != _textures[new_dir]:
			sprite.texture = _textures[new_dir]
			_last_dir_key = new_dir
	else:
		if not _is_idle:
			_is_idle = true
			sprite.texture = _textures["idle"]
			
	_anim_timer += delta
	if _anim_timer >= (1.0 / target_fps):
		_anim_timer = 0.0
		_current_frame = (_current_frame + 1) % sprite.hframes
		sprite.frame = _current_frame

func _sync_visuals(delta, vel_len):
	if not sprite.texture: return
	
	var frame_width = sprite.texture.get_size().x / sprite.hframes
	var base_scale = 128.0 / frame_width
	
	# 1. 惯性起伏 (Bobbing)
	var speed_factor = clamp(vel_len / move_speed, 0.0, 1.0)
	var target_bob_y = sin(_step_oscillator) * (bob_amplitude * speed_factor if vel_len > 10.0 else 0.8)
	sprite.offset.y = lerp(sprite.offset.y, target_bob_y, delta * 10.0)
	
	# 2. 挤压变形 (Squash)
	var current_squash = sin(_step_oscillator) * squash_amount * (speed_factor if vel_len > 10.0 else 0.2)
	sprite.scale.x = base_scale + current_squash
	sprite.scale.y = base_scale - current_squash
	
	# 3. 倾斜反馈 (Tilt)
	var target_rot = clamp(velocity.x * 0.0004, -0.12, 0.12)
	sprite.rotation = lerp_angle(sprite.rotation, target_rot, delta * 5.0)

func _toggle_terminal_input_mode():
	var now = Time.get_ticks_msec()
	if now - _last_terminal_toggle_time < TOGGLE_COOLDOWN_MS: return
	_last_terminal_toggle_time = now
	clicked.emit()
	if is_instance_valid(terminal_instance):
		if not terminal_instance.get("_is_input_mode"):
			if terminal_instance.has_method("enter_input_mode"): terminal_instance.enter_input_mode()
		else:
			if terminal_instance.has_method("exit_input_mode"): terminal_instance.exit_input_mode()

func set_cinematic_freeze(freeze: bool):
	_is_cinematic_freeze = freeze

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _try_init_terminal():
	if Global.terminal_scene:
		terminal_instance = Global.terminal_scene.instantiate()
		get_tree().root.add_child.call_deferred(terminal_instance)
		if terminal_instance.has_signal("text_updated"):
			terminal_instance.text_updated.connect(func(t): last_message = t)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_terminal)

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	global_position = Vector2(16.0, 16.0) * tile_grid_ref.scale.x
	if not fsm:
		fsm = FiniteStateMachine.new()
		add_child(fsm)
		var ds = Node.new(); ds.set_script(load("res://FSM/DeathState.gd")); ds.name = "Death"
		var ids = Node.new(); ids.set_script(load("res://FSM/State.gd")); ids.name = "Idle"
		fsm.add_child(ds); fsm.add_child(ids)
		fsm.initial_state = ids
		fsm.init_fsm()
	get_tree().create_timer(0.2).timeout.connect(func(): _is_ready_for_death = true)
