# character.gd - 修复单击误触冲刺，改为长按触发
extends CharacterBody2D

@export var move_speed: float = 200.0
@export var bob_amount: float = 0.4
@export var bob_speed: float = 10.0
@export var acceleration: float = 0.2

# --- 爆发力参数 ---
@export var dash_multiplier: float = 2.5
@export var dash_duration: float = 0.3
@export var dash_cooldown: float = 1.8
@export var dash_accel: float = 0.95
@export var dash_hold_threshold: float = 0.2  # 新增：长按多久触发冲刺（秒）

# --- 残影参数 ---
@export var ghost_interval: float = 0.03
var ghost_timer: float = 0.0

var sprite: Sprite2D
var joystick_ref = null
var tile_grid_ref = null

# 核心：实时维护当前的网格坐标
var current_grid_pos: Vector2i = Vector2i(0, 0)
var current_tile_size: float = 32.0
var bob_timer: float = 0.0
var keyboard_input: Vector2 = Vector2.ZERO

var last_known_zoom: float = 1.0
var last_known_offset: Vector2 = Vector2.ZERO

var is_dashing: bool = false
var dash_timer: float = 0.0
var cooldown_timer: float = 0.0
var is_recovering: bool = false
var input_hold_time: float = 0.0  # 新增：记录按住时间

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	sprite = Sprite2D.new()
	add_child(sprite)

	var tex_path = "res://textures/parky.png"
	if ResourceLoader.exists(tex_path):
		var tex = load(tex_path)
		if tex:
			sprite.texture = tex
			sprite.centered = true
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 10

func setup_systems(tile_grid, joystick):
	tile_grid_ref = tile_grid
	joystick_ref = joystick
	teleport_to_grid(Vector2i(0, 0))
	update_scale()

func update_position_from_grid():
	if not tile_grid_ref: return
	var tile_world_pos = tile_grid_ref.grid_to_world(current_grid_pos)
	var tile_size = tile_grid_ref.get_scaled_tile_size()
	global_position = tile_world_pos + Vector2(tile_size / 2.0, tile_size / 2.0)
	update_scale()

func update_scale():
	if not sprite or not tile_grid_ref or not sprite.texture: return
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
	var tex_size = sprite.texture.get_size().x
	if tex_size > 0:
		var s = current_tile_size / tex_size
		sprite.scale = Vector2(s, s)

func teleport_to_grid(grid_pos: Vector2i):
	current_grid_pos = grid_pos
	update_position_from_grid()

func _physics_process(delta):
	if not tile_grid_ref: return

	# 1. 视图变化监控
	var curr_zoom = tile_grid_ref.get_view_zoom()
	var curr_offset = tile_grid_ref.get_view_offset()

	if abs(curr_zoom - last_known_zoom) > 0.0001 or curr_offset.distance_to(last_known_offset) > 0.1:
		update_position_from_grid()
		last_known_zoom = curr_zoom
		last_known_offset = curr_offset

	# 2. 冲刺逻辑计时
	if cooldown_timer > 0: cooldown_timer -= delta
	
	if is_dashing:
		dash_timer -= delta
		ghost_timer -= delta
		if ghost_timer <= 0:
			add_ghost()
			ghost_timer = ghost_interval
		if dash_timer <= 0: end_dash()

	# 3. 移动计算
	var speed_scale = current_tile_size / 32.0
	var input_vec = _get_input_direction()

	# --- 修改点：冲刺触发检测 ---
	if input_vec.length() > 0:
		if not is_dashing and cooldown_timer <= 0:
			input_hold_time += delta
			if input_hold_time >= dash_hold_threshold:
				start_dash()
				input_hold_time = 0.0 # 触发后重置
	else:
		input_hold_time = 0.0 # 松开按键重置计时器

	var current_accel = dash_accel if is_dashing else acceleration
	if is_recovering:
		current_accel *= 0.2
		if velocity.length() > move_speed * 0.4: is_recovering = false

	if input_vec.length() > 0:
		var target_speed = move_speed * speed_scale
		if is_dashing: target_speed *= dash_multiplier
		velocity = velocity.lerp(input_vec * target_speed, current_accel)

		if not is_dashing:
			bob_timer += delta * bob_speed
			sprite.position.y = sin(bob_timer) * bob_amount
		else:
			sprite.position.y = 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * speed_scale * 0.2)
		sprite.position.y = move_toward(sprite.position.y, 0, delta * 5)

	move_and_slide()
	_sync_grid_logic_pos()

func _sync_grid_logic_pos():
	if tile_grid_ref and tile_grid_ref.has_method("world_to_grid"):
		var new_grid_pos = tile_grid_ref.world_to_grid(global_position)
		if new_grid_pos != current_grid_pos:
			current_grid_pos = new_grid_pos

func add_ghost():
	var ghost = Sprite2D.new()
	get_parent().add_child(ghost)
	ghost.texture = sprite.texture
	ghost.global_position = sprite.global_position
	ghost.rotation = sprite.rotation
	ghost.scale = sprite.scale
	ghost.texture_filter = sprite.texture_filter
	ghost.z_index = z_index - 1
	ghost.modulate = Color(0.7, 0.9, 1.0, 0.4)

	var gt = create_tween().set_parallel(true)
	gt.tween_property(ghost, "modulate:a", 0.0, 0.25)
	gt.tween_property(ghost, "scale", ghost.scale * 1.15, 0.25)
	gt.chain().tween_callback(ghost.queue_free)

func start_dash():
	is_dashing = true
	is_recovering = false
	dash_timer = dash_duration
	ghost_timer = 0
	cooldown_timer = dash_cooldown
	var t = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, "rotation_degrees", 25.0, 0.1)

func end_dash():
	is_dashing = false
	is_recovering = true
	var t = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, "rotation_degrees", -10.0, 0.1)
	t.tween_property(sprite, "rotation_degrees", 0.0, 0.2)

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return keyboard_input.normalized()

func _input(event):
	if event is InputEventKey:
		var dir = Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
		keyboard_input = dir
		if event.pressed and event.keycode == KEY_R:
			teleport_to_grid(Vector2i(0, 0))
