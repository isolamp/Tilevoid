extends CharacterBody2D

@export var move_speed: float = 300.0
@export var acceleration: float = 0.2
@export var tilt_amount: float = 0.2
@export var short_press_threshold: float = 0.2
@export var diagonal_threshold: float = 0.38

var sprite: Sprite2D
var collision_shape: CollisionShape2D
var bubble_instance: Control = null
var tile_grid_ref = null
var joystick_ref = null

var current_grid_pos: Vector2i = Vector2i.ZERO
var current_tile_size: float = 32.0
var last_known_zoom: float = 1.0
var last_message: String = ""

var _joystick_active_time: float = 0.0
var _last_joystick_state: bool = false
var _is_discrete_moving: bool = false
var _last_valid_dir: Vector2 = Vector2.ZERO

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	_setup_nodes()
	z_index = 10
	_try_init_bubble()
	# 初始位置锁定在视口中央
	_center_self()

func _center_self():
	global_position = get_viewport_rect().size / 2.0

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
		bubble_instance.text_updated.connect(func(t): last_message = t)
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_bubble)

func _physics_process(delta):
	if not tile_grid_ref: return
	
	# 强力锁定中心，防止任何物理挤压导致的偏移
	_center_self()

	if is_instance_valid(bubble_instance) and bubble_instance._is_input_mode:
		return

	var input_vec = _get_input_direction()
	var is_currently_active = input_vec.length() > 0.1

	if not _is_discrete_moving:
		if is_currently_active:
			_last_valid_dir = input_vec
			_joystick_active_time += delta
			
			# 平滑移动地图：使用 delta 保证帧率无关性
			var move_vec = input_vec * move_speed * (current_tile_size / 32.0) * delta
			var new_offset = tile_grid_ref.get_view_offset() - move_vec
			tile_grid_ref.apply_view_settings(new_offset, tile_grid_ref.get_view_zoom())
		else:
			if _last_joystick_state and _joystick_active_time < short_press_threshold:
				_handle_discrete_step()
			_joystick_active_time = 0.0

	_last_joystick_state = is_currently_active
	_sync_logic_state(delta, input_vec)

func _handle_discrete_step():
	var grid_dir = Vector2i.ZERO
	if abs(_last_valid_dir.x) > diagonal_threshold: grid_dir.x = sign(_last_valid_dir.x)
	if abs(_last_valid_dir.y) > diagonal_threshold: grid_dir.y = sign(_last_valid_dir.y)
	if grid_dir == Vector2i.ZERO: return

	_is_discrete_moving = true
	var scaled_size = tile_grid_ref.get_scaled_tile_size()
	var start_offset = tile_grid_ref.get_view_offset()
	var target_offset = start_offset - Vector2(grid_dir) * scaled_size
	
	# 使用 TRANS_SINE 或 TRANS_QUAD 减少视觉抖动
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v): tile_grid_ref.apply_view_settings(v, tile_grid_ref.get_view_zoom()), start_offset, target_offset, 0.15)
	tween.tween_property(sprite, "rotation", sign(grid_dir.x) * tilt_amount * 2.0, 0.1)
	
	tween.finished.connect(func():
		_is_discrete_moving = false
		create_tween().tween_property(sprite, "rotation", 0.0, 0.1)
	)

func _sync_logic_state(delta, input_vec):
	# 更新逻辑位置
	current_grid_pos = tile_grid_ref.world_to_grid(global_position)
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
	
	# 平滑处理缩放和旋转
	if sprite.texture:
		var target_s = current_tile_size / sprite.texture.get_size().x
		sprite.scale = sprite.scale.lerp(Vector2(target_s, target_s), delta * 15.0)
		collision_shape.scale = sprite.scale

	if not _is_discrete_moving:
		var target_rot = clamp(input_vec.x * tilt_amount * 2.0, -tilt_amount, tilt_amount)
		sprite.rotation = lerp_angle(sprite.rotation, target_rot, delta * 10.0)

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _toggle_bubble_input_mode():
	if not is_instance_valid(bubble_instance): return
	bubble_instance.set_text(last_message)
	if not bubble_instance._is_input_mode: bubble_instance.enter_input_mode()
	else: bubble_instance.exit_input_mode()

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	
	# 关键：对齐初始瓷砖中心
	# 屏幕中心 - (0.5 * 缩放后的瓷砖大小) = 网格 0,0 的左上角起始偏移
	var v_size = get_viewport_rect().size
	var scaled_half_tile = (tile_grid_ref.tile_size * tile_grid_ref.get_view_zoom()) * 0.5
	var center_offset = (v_size / 2.0) - Vector2(scaled_half_tile, scaled_half_tile)
	
	tile_grid_ref.apply_view_settings(center_offset, tile_grid_ref.get_view_zoom())
	_center_self()
