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

func _center_self():
	# 无论窗口怎么变，这行代码强制角色在屏幕正中心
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
	
	# 每一帧都强制对齐中心，防止窗口缩放导致的位移
	_center_self()

	if is_instance_valid(bubble_instance) and bubble_instance._is_input_mode:
		return

	var input_vec = _get_input_direction()
	var is_currently_active = input_vec.length() > 0.1

	if not _is_discrete_moving:
		if is_currently_active:
			_last_valid_dir = input_vec
			_joystick_active_time += delta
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

	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v): tile_grid_ref.apply_view_settings(v, tile_grid_ref.get_view_zoom()), start_offset, target_offset, 0.15)
	tween.tween_property(sprite, "rotation", sign(grid_dir.x) * tilt_amount * 2.0, 0.1)

	tween.finished.connect(func():
		_is_discrete_moving = false
		create_tween().tween_property(sprite, "rotation", 0.0, 0.1)
	)

func _sync_logic_state(delta, input_vec):
	current_grid_pos = tile_grid_ref.world_to_grid(global_position)
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
	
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

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	
	# --- 强行定位逻辑 ---
	_center_self() # 先确定玩家在哪
	var screen_center = global_position
	var zoom = tile_grid_ref.get_view_zoom()
	var scaled_tile = tile_grid_ref.tile_size * zoom
	
	# 计算让 (0,0) 瓷砖中心重合在屏幕中心所需的 Offset
	# Offset = 目标位置 - (网格坐标 * 尺寸) - (半个尺寸)
	# 既然我们要定位 (0,0)，那么 (网格坐标 * 尺寸) 就是 0
	var perfect_offset = screen_center - Vector2(scaled_tile * 0.5, scaled_tile * 0.5)
	
	tile_grid_ref.apply_view_settings(perfect_offset, zoom)
