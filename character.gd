extends CharacterBody2D

@export var move_speed: float = 300.0
@export var acceleration: float = 0.25 
# 统一动画帧率
@export var global_fps: float = 2.0

var sprite: Sprite2D
var collision_shape: CollisionShape2D
var bubble_instance: Control = null
var tile_grid_ref: Node2D = null
var joystick_ref = null
var fsm: Node = null

var _is_ready_for_death: bool = false
var last_message: String = ""
var _last_bubble_toggle_time: int = 0
const TOGGLE_COOLDOWN_MS: int = 250

# 动画控制
var _anim_timer: float = 0.0
var _current_frame: int = 0
var _textures = {}
var _last_dir_key: String = "down"
var _is_idle: bool = true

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
	camera.zoom = Vector2(1.15, 1.15)

func _setup_nodes():
	_textures["down"] = load("res://textures/moxie_down.png")
	_textures["left"] = load("res://textures/moxie_left.png")
	_textures["right"] = load("res://textures/moxie_right.png")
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

func _try_init_bubble():
	if Global.bubble_scene:
		bubble_instance = Global.bubble_scene.instantiate()
		get_tree().root.add_child.call_deferred(bubble_instance)
		if bubble_instance.has_signal("text_updated"):
			bubble_instance.text_updated.connect(func(t): last_message = t)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_bubble)

func _physics_process(delta):
	if not tile_grid_ref: return

	if is_instance_valid(bubble_instance) and bubble_instance.get("_is_input_mode"):
		velocity = Vector2.ZERO
		_update_animation(delta)
		return

	var input_vec = _get_input_direction()
	velocity = velocity.lerp(input_vec * move_speed, acceleration)
	move_and_slide()

	if _is_ready_for_death and fsm and fsm.current_state and fsm.current_state.name != "Death":
		if fsm.current_state.has_method("check_void_death"):
			if fsm.current_state.check_void_death(self, tile_grid_ref):
				fsm.force_change_state("Death")
				return

	_update_animation(delta)
	_sync_visuals()

func _update_animation(delta):
	var current_velocity_len = velocity.length()
	# 每一帧强制停留 0.5 秒 (2 FPS)
	var frame_duration: float = 1.0 / global_fps

	if current_velocity_len > 20.0: # 移动状态
		if _is_idle:
			_is_idle = false
			_anim_timer = 0.0 # 状态切换时重置计时
			_current_frame = 0

		var angle_deg = rad_to_deg(velocity.angle())
		var new_dir = _last_dir_key

		if angle_deg > 50 and angle_deg < 130:
			new_dir = "down"
		elif angle_deg < -50 and angle_deg > -130:
			new_dir = "down"
		elif abs(angle_deg) <= 50:
			new_dir = "right"
		else:
			new_dir = "left"

		if new_dir != _last_dir_key:
			_last_dir_key = new_dir
			# 转向时维持当前帧进度，避免瞬间切帧
		
		sprite.texture = _textures[new_dir]
		
	else: # 待机状态
		if not _is_idle:
			_is_idle = true
			_anim_timer = 0.0
			_current_frame = 0
		
		sprite.texture = _textures["idle"]

	# 统一逻辑：不论移动还是待机，全都 2 FPS
	_anim_timer += delta
	if _anim_timer >= frame_duration:
		_anim_timer = 0.0
		_current_frame = (_current_frame + 1) % sprite.hframes
		sprite.frame = _current_frame

func _sync_visuals():
	if sprite.texture:
		var frame_width = sprite.texture.get_size().x / sprite.hframes
		var target_s = 128.0 / frame_width
		sprite.scale = Vector2(target_s, target_s)
	collision_shape.scale = sprite.scale
	sprite.rotation = 0

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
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
