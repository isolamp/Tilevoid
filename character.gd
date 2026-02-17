extends CharacterBody2D

# --- 核心配置 (保留原始参数) ---
@export var move_speed: float = 250.0
@export var acceleration: float = 0.15
@export var tilt_amount: float = 0.25
@export var short_press_threshold: float = 0.2
@export var diagonal_threshold: float = 0.38

var sprite: Sprite2D
var collision_shape: CollisionShape2D
var bubble_instance: Control = null
var tile_grid_ref = null
var joystick_ref = null

var current_grid_pos: Vector2i = Vector2i(0, 0)
var current_tile_size: float = 32.0
var last_known_zoom: float = 1.0
var last_message: String = ""

var _joystick_active_time: float = 0.0
var _last_joystick_state: bool = false
var _is_discrete_moving: bool = false
var _last_valid_dir: Vector2 = Vector2.ZERO

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	input_pickable = true
	_setup_nodes()
	z_index = 10
	_try_init_bubble()

func _setup_nodes():
	sprite = Sprite2D.new()
	add_child(sprite)
	var tex = load("res://textures/parky.png")
	if tex:
		sprite.texture = tex
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	collision_shape = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 45.0
	collision_shape.shape = shape
	add_child(collision_shape)

func _try_init_bubble():
	if Global.bubble_scene:
		bubble_instance = Global.bubble_scene.instantiate()
		# 修正：初始不设置 visible=false，由 bubble 内部 canvas 控制
		get_tree().root.add_child.call_deferred(bubble_instance)
		bubble_instance.text_updated.connect(func(t):
			last_message = t
		)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_bubble)

func _input(event):
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if is_instance_valid(bubble_instance) and bubble_instance._is_input_mode:
			return

		var local_pos = to_local(get_global_mouse_position())
		if Rect2(Vector2(-60, -60), Vector2(120, 120)).has_point(local_pos):
			_toggle_bubble_input_mode()
			get_viewport().set_input_as_handled()

func _physics_process(delta):
	if not tile_grid_ref: return

	# 输入模式下只锁定速度，不干涉显示逻辑
	if is_instance_valid(bubble_instance) and bubble_instance._is_input_mode:
		velocity = Vector2.ZERO
		return

	_handle_grid_sync()
	var input_vec = _get_input_direction()
	var is_currently_active = input_vec.length() > 0.1
	
	if _is_discrete_moving: return

	if is_currently_active:
		_last_valid_dir = input_vec
		_joystick_active_time += delta
		var s_val = (current_tile_size / 32.0) * 0.8
		velocity = velocity.move_toward(input_vec * move_speed * s_val, move_speed * acceleration)
	else:
		if _last_joystick_state == true and _joystick_active_time < short_press_threshold:
			if _last_valid_dir.length() > 0.3:
				_handle_discrete_step()
		_joystick_active_time = 0.0
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 0.5)

	_last_joystick_state = is_currently_active
	move_and_slide()
	_sync_grid_logic_pos()
	_update_visual_positions(delta, input_vec)

func _handle_discrete_step():
	var grid_dir = Vector2i(0, 0)
	if abs(_last_valid_dir.x) > diagonal_threshold: grid_dir.x = sign(_last_valid_dir.x)
	if abs(_last_valid_dir.y) > diagonal_threshold: grid_dir.y = sign(_last_valid_dir.y)
	if grid_dir == Vector2i.ZERO: return
	
	_is_discrete_moving = true
	current_grid_pos += grid_dir
	var target_pos = _get_tile_center_physically(current_grid_pos)

	var move_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(self, "global_position", target_pos, 0.2)
	# 保留原始旋转动画
	move_tween.tween_property(sprite, "rotation", sign(grid_dir.x) * tilt_amount * 1.5, 0.1)

	move_tween.finished.connect(func():
		_is_discrete_moving = false
		create_tween().tween_property(sprite, "rotation", 0.0, 0.1)
	)

func _get_tile_center_physically(g_pos: Vector2i) -> Vector2:
	var base_pos = tile_grid_ref.grid_to_world(g_pos)
	var offset = current_tile_size / 2.0
	return base_pos + Vector2(offset, offset)

func _handle_grid_sync():
	var zoom = tile_grid_ref.get_view_zoom()
	if abs(zoom - last_known_zoom) > 0.0001:
		current_tile_size = tile_grid_ref.get_scaled_tile_size()
		if not _is_discrete_moving:
			global_position = _get_tile_center_physically(current_grid_pos)

		if sprite.texture:
			var target_s = current_tile_size / sprite.texture.get_size().x
			sprite.scale = Vector2(target_s, target_s)
			collision_shape.scale = sprite.scale
		last_known_zoom = zoom

func _sync_grid_logic_pos():
	if tile_grid_ref and not _is_discrete_moving:
		var check_pos = global_position - Vector2(current_tile_size/2.0, current_tile_size/2.0)
		current_grid_pos = tile_grid_ref.world_to_grid(check_pos)

func _update_visual_positions(delta, input_vec):
	if _is_discrete_moving: return
	var speed_factor = velocity.length() / (move_speed * (current_tile_size / 32.0 + 0.1))
	var target_rot = clamp(input_vec.x * tilt_amount * speed_factor * 2.0, -tilt_amount, tilt_amount)
	sprite.rotation = lerp_angle(sprite.rotation, target_rot, delta * 10.0)

func _toggle_bubble_input_mode():
	if not is_instance_valid(bubble_instance): return

	if not bubble_instance._is_input_mode:
		# 修改点：不再改变 sprite 和 tile_grid 的 visible
		# 只传递文本并打开终端界面
		bubble_instance.set_text(last_message)
		bubble_instance.enter_input_mode()
	else:
		bubble_instance.exit_input_mode()

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	current_grid_pos = Vector2i.ZERO
	_handle_grid_sync()
	global_position = _get_tile_center_physically(current_grid_pos)
