extends CharacterBody2D

signal clicked

@export var move_speed: float = 350.0
@export var acceleration: float = 0.08
@export var run_speed_threshold: float = 335.0

# 惯性偏移配置
@export var bob_amplitude: float = 1.5
@export var bob_frequency: float = 0.012
@export var squash_amount: float = 0.03

var sprite: Sprite2D
var terminal_instance: Control = null
var tile_grid_ref: Node2D = null
var joystick_ref = null
var fsm: Node = null

var _is_cinematic_freeze: bool = false
var _is_ready_for_death: bool = false
var _dialogue_list: Array[String] = []
var _current_dialogue_index: int = 0
var _active_bubble: Control = null
var bubble_scene = load("res://bubble.tscn")

var _anim_timer: float = 0.0
var _textures = {}
var _is_idle: bool = true

var _audio_player: AudioStreamPlayer
const BEEP_INTERVAL = 0.07
var _pending_beeps: int = 0
var _beep_timer: float = 0.0

func is_player(): return true

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	_setup_nodes()
	_load_initial_data()
	_setup_audio()
	z_index = 10
	_try_init_terminal()

func _setup_nodes():
	_textures = {
		"down": load("res://textures/moxie_down.png"),
		"left": load("res://textures/moxie_left.png"),
		"right": load("res://textures/moxie_right.png"),
		"left_run": load("res://textures/moxie_left_run.png"),
		"right_run": load("res://textures/moxie_right_run.png"),
		"idle": load("res://textures/moxie_normal.png")
	}
	sprite = Sprite2D.new()
	sprite.hframes = 4
	sprite.texture = _textures["idle"]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new(); shape.radius = 45.0
	col.shape = shape; add_child(col)

func _setup_audio():
	_audio_player = AudioStreamPlayer.new()
	if Global.has_method("get") and Global.get("type_sound"):
		_audio_player.stream = Global.type_sound
	add_child(_audio_player)

func _load_initial_data():
	if FileAccess.file_exists("res://lines.json"):
		var file = FileAccess.open("res://lines.json", FileAccess.READ)
		var json = JSON.parse_string(file.get_as_text())
		if json and json.has("pages"):
			_dialogue_list.clear()
			for p_text in json.get("pages"):
				for l in str(p_text).split("\n"):
					if l.strip_edges() != "": _dialogue_list.append(l.strip_edges())

func _input(event):
	if _is_cinematic_freeze: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if to_local(get_global_mouse_position()).length() < 85.0:
			get_viewport().set_input_as_handled()
			clicked.emit() 
			_handle_character_click()

func _handle_character_click():
	if is_instance_valid(terminal_instance) and terminal_instance.get("_is_input_mode"):
		terminal_instance.exit_input_mode()
	else:
		_show_next_dialogue()

func _show_next_dialogue():
	# 逻辑：如果已经显示完最后一句了，这次点击就销毁气泡并重置索引
	if _current_dialogue_index >= _dialogue_list.size():
		if is_instance_valid(_active_bubble):
			_active_bubble.queue_free()
			_active_bubble = null
		_current_dialogue_index = 0
		return

	# 正常的切换逻辑
	if is_instance_valid(_active_bubble): 
		_active_bubble.queue_free()
	
	if _dialogue_list.size() == 0: return
	
	var text = _dialogue_list[_current_dialogue_index]
	_active_bubble = bubble_scene.instantiate()
	add_child(_active_bubble)
	_active_bubble.set_text(text)
	
	_pending_beeps = clamp(text.length(), 1, 15)
	_current_dialogue_index += 1

func _process(delta):
	if _pending_beeps > 0:
		_beep_timer -= delta
		if _beep_timer <= 0:
			if _audio_player.stream: _audio_player.play()
			_pending_beeps -= 1
			_beep_timer = BEEP_INTERVAL

func _physics_process(delta):
	if not tile_grid_ref: return
	var vel_len = velocity.length()

	if _is_cinematic_freeze or (is_instance_valid(terminal_instance) and terminal_instance.get("_is_input_mode")):
		velocity = velocity.lerp(Vector2.ZERO, 0.2)
	else:
		velocity = velocity.lerp(_get_input_direction() * move_speed, acceleration)
		move_and_slide()

	_update_animation_logic(delta, vel_len)
	_sync_visuals(delta, vel_len)

func _update_animation_logic(delta, vel_len):
	var target_fps: float = 3.0
	if vel_len > 10.0:
		target_fps = 1.0 if vel_len >= run_speed_threshold else 2.0
		_is_idle = false
		var angle_deg = rad_to_deg(velocity.angle())
		var is_running = vel_len >= run_speed_threshold
		var new_dir = "down"
		if angle_deg > 60 and angle_deg < 120 or angle_deg < -60 and angle_deg > -120: new_dir = "down"
		elif abs(angle_deg) <= 60: new_dir = "right_run" if is_running else "right"
		else: new_dir = "left_run" if is_running else "left"
		if sprite.texture != _textures[new_dir]: sprite.texture = _textures[new_dir]
	else:
		if not _is_idle:
			_is_idle = true
			sprite.texture = _textures["idle"]

	_anim_timer += delta
	if _anim_timer >= (1.0 / target_fps):
		_anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % sprite.hframes

func _sync_visuals(delta, vel_len):
	if not sprite.texture: return
	var speed_f = clamp(vel_len / move_speed, 0.0, 1.0)
	var time = Time.get_ticks_msec() / 1000.0
	var oscillator = time * 10.0
	
	var target_bob_y = sin(oscillator) * (bob_amplitude * speed_f if vel_len > 10.0 else 0.8)
	sprite.offset.y = lerp(sprite.offset.y, target_bob_y, delta * 10.0)
	var squash = sin(oscillator) * squash_amount * (speed_f if vel_len > 10.0 else 0.2)
	var frame_width = sprite.texture.get_size().x / sprite.hframes
	var base_scale = 128.0 / frame_width
	sprite.scale = Vector2(base_scale + squash, base_scale - squash)
	sprite.rotation = lerp_angle(sprite.rotation, clamp(velocity.x * 0.0004, -0.12, 0.12), delta * 5.0)

func set_cinematic_freeze(freeze: bool):
	_is_cinematic_freeze = freeze

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _update_dialogue_from_terminal(full_text: String):
	_dialogue_list.clear()
	for l in full_text.split("\n"):
		if l.strip_edges() != "": _dialogue_list.append(l.strip_edges())
	_current_dialogue_index = 0
	if is_instance_valid(_active_bubble): 
		_active_bubble.queue_free()
		_active_bubble = null

func _try_init_terminal():
	if Global.terminal_scene:
		terminal_instance = Global.terminal_scene.instantiate()
		get_tree().root.add_child.call_deferred(terminal_instance)
		terminal_instance.text_updated.connect(_update_dialogue_from_terminal)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_terminal)

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	global_position = Vector2(16.0, 16.0) * tile_grid_ref.scale.x
	if not fsm:
		fsm = FiniteStateMachine.new(); add_child(fsm)
		var ds = Node.new(); ds.set_script(load("res://FSM/DeathState.gd")); ds.name = "Death"
		var ids = Node.new(); ids.set_script(load("res://FSM/State.gd")); ids.name = "Idle"
		fsm.add_child(ds); fsm.add_child(ids); fsm.initial_state = ids; fsm.init_fsm()
	get_tree().create_timer(0.2).timeout.connect(func(): _is_ready_for_death = true)
