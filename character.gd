extends CharacterBody2D

signal clicked

@export var move_speed: float = 350.0
@export var acceleration: float = 0.08
@export var run_speed_threshold: float = 335.0

@export var bob_amplitude: float = 1.5
@export var bob_frequency: float = 0.012
@export var squash_amount: float = 0.03

var sprite: Sprite2D
var terminal_instance: Node = null
var tile_grid_ref: Node2D = null
var joystick_ref = null
var fsm: Node = null

var _is_ready_for_death: bool = false
var _dialogue_list: Array = []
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
		"idle": load("res://textures/moxie_normal.png"),
		"talk": load("res://textures/moxie_talk.png")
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
	if Global.type_sound:
		_audio_player.stream = Global.type_sound
	add_child(_audio_player)

func _input(event):
	# 如果开始界面（start.gd）可见，禁止点击角色对话
	var start_nodes = get_tree().root.find_children("*", "Control", true, false)
	for node in start_nodes:
		if node.get_script() and node.get_script().resource_path == "res://start.gd":
			if node.is_visible_in_tree():
				return  # 开始界面可见，忽略本次点击
			break

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if to_local(get_global_mouse_position()).length() < 85.0:
			get_viewport().set_input_as_handled()
			_handle_character_click()

func _handle_character_click():
	_show_next_dialogue()

func _show_next_dialogue():
	if _dialogue_list.size() == 0: return
	if _current_dialogue_index >= _dialogue_list.size():
		if is_instance_valid(_active_bubble):
			_active_bubble.queue_free()
			_active_bubble = null
		_current_dialogue_index = 0
		if terminal_instance and terminal_instance.has_method("switch_to_next_page"):
			terminal_instance.switch_to_next_page()
		clicked.emit("")
		return
	if is_instance_valid(_active_bubble):
		_active_bubble.queue_free()
	var text = str(_dialogue_list[_current_dialogue_index])
	_active_bubble = bubble_scene.instantiate()
	add_child(_active_bubble)
	_active_bubble.set_text(text)
	clicked.emit(text)
	_pending_beeps = clamp(text.length(), 1, 20)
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

	# --- 核心：死亡检测逻辑回归 ---
	if _is_ready_for_death and fsm and fsm.current_state and fsm.current_state.name != "Death":
		# 调用 State.gd 里的工具函数
		if fsm.current_state.has_method("check_void_death"):
			if fsm.current_state.check_void_death(self, tile_grid_ref):
				fsm.force_change_state("death")
				return # 死了就不跑后面的移动逻辑了

	var vel_len = velocity.length()
	velocity = velocity.lerp(_get_input_direction() * move_speed, acceleration)
	move_and_slide()
	_update_animation_logic(delta, vel_len)
	_sync_visuals(delta, vel_len)

func _update_animation_logic(delta, vel_len):
	var target_fps: float = 3.0
	if _pending_beeps > 0:
		target_fps = 8.0
		if sprite.texture != _textures["talk"]: sprite.texture = _textures["talk"]
	elif vel_len > 10.0:
		# 根据速度和方向设置帧率
		var is_running = vel_len >= run_speed_threshold
		var angle_deg = rad_to_deg(velocity.angle())
		var is_vertical = (angle_deg > 60 and angle_deg < 120) or (angle_deg < -60 and angle_deg > -120)
		
		if is_vertical:
			# 上下移动：走6fps，跑8fps
			target_fps = 8.0 if is_running else 6.0
		else:
			# 左右移动：走2fps，跑4fps
			target_fps = 4.0 if is_running else 2.0
		
		_is_idle = false
		var new_dir = "down"
		if angle_deg > 60 and angle_deg < 120 or angle_deg < -60 and angle_deg > -120: new_dir = "down"
		elif abs(angle_deg) <= 60: new_dir = "right_run" if is_running else "right"
		else: new_dir = "left_run" if is_running else "left"
		if sprite.texture != _textures[new_dir]: sprite.texture = _textures[new_dir]
	else:
		if not _is_idle or sprite.texture == _textures["talk"]:
			_is_idle = true
			sprite.texture = _textures["idle"]
	_anim_timer += delta
	if _anim_timer >= (1.0 / target_fps):
		_anim_timer = 0.0
		sprite.frame = (sprite.frame + 1) % sprite.hframes

func _sync_visuals(_delta, vel_len):
	if not sprite.texture: return
	var speed_f = clamp(vel_len / move_speed, 0.0, 1.0)
	var time = Time.get_ticks_msec() / 1000.0
	var oscillator = time * 10.0

	# 删除上下浮动，固定垂直偏移为0
	sprite.offset.y = 0

	var squash = sin(oscillator) * squash_amount * (speed_f if vel_len > 10.0 else 0.2)
	var frame_width = sprite.texture.get_size().x / sprite.hframes
	var base_scale = 128.0 / frame_width
	sprite.scale = Vector2(base_scale + squash, base_scale - squash)

	# 删除旋转效果，固定旋转为0
	sprite.rotation = 0

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _update_dialogue_from_terminal(lines: Array):
	_dialogue_list = lines
	_current_dialogue_index = 0

func _try_init_terminal():
	if Global.terminal_script:
		terminal_instance = Global.terminal_script.new()
		add_child(terminal_instance)
		terminal_instance.text_updated.connect(_update_dialogue_from_terminal)
		if terminal_instance.has_method("get_initial_page"):
			_dialogue_list = terminal_instance.get_initial_page()
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_terminal)

func set_cinematic_freeze(_freeze: bool):
	pass

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	global_position = Vector2(16.0, 16.0) * tile_grid_ref.scale

	if not fsm:
		fsm = FiniteStateMachine.new()
		add_child(fsm)
		var ds = Node.new(); ds.set_script(load("res://FSM/DeathState.gd")); ds.name = "Death"
		var ids = Node.new(); ids.set_script(load("res://FSM/State.gd")); ids.name = "Idle"
		fsm.add_child(ds); fsm.add_child(ids)
		fsm.initial_state = ids
		fsm.init_fsm()

	# 给 0.5s 缓冲时间，防止刚出生就因为还没加载完地砖而判定死亡
	get_tree().create_timer(0.5).timeout.connect(func(): _is_ready_for_death = true)
