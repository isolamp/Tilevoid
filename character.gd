extends CharacterBody2D

@export var move_speed: float = 350.0
@export var acceleration: float = 0.2
@export var bob_amount: float = 0.4
@export var bob_speed: float = 12.0
@export var tilt_amount: float = 0.15 

var bubble_instance: Control = null
var last_message: String = ""
var sprite: Sprite2D
var collision_shape: CollisionShape2D
var joystick_ref = null
var tile_grid_ref = null
var current_grid_pos: Vector2i = Vector2i(0, 0)
var current_tile_size: float = 32.0

var bob_timer: float = 0.0
var last_known_zoom: float = 1.0
var last_known_offset: Vector2 = Vector2.ZERO
var _is_bubble_animating: bool = false 

# --- 离散移动关键变量 ---
var _joystick_active_time: float = 0.0
var _last_joystick_state: bool = false
var _is_discrete_moving: bool = false
var _last_valid_dir: Vector2 = Vector2.ZERO 
const SHORT_PRESS_THRESHOLD: float = 0.2
const DIAGONAL_THRESHOLD: float = 0.38 

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	input_pickable = true
	_setup_nodes()
	z_index = 10
	_try_init_bubble()

func _try_init_bubble():
	if bubble_instance: return
	if Global.bubble_scene:
		_init_bubble()
	else:
		get_tree().create_timer(0.5).timeout.connect(_try_init_bubble)

func _init_bubble():
	if bubble_instance: return
	bubble_instance = Global.bubble_scene.instantiate()
	bubble_instance.top_level = true
	bubble_instance.visible = false
	bubble_instance.scale = Vector2.ZERO
	get_tree().root.add_child.call_deferred(bubble_instance)
	bubble_instance.text_updated.connect(func(t): last_message = t)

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

func _input(event):
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			var local_pos = to_local(get_global_mouse_position())
			var shape_rect = Rect2(Vector2(-40, -40), Vector2(80, 80))
			if shape_rect.has_point(local_pos):
				if not _is_bubble_animating:
					_toggle_bubble()
					get_viewport().set_input_as_handled()

func _physics_process(delta):
	if not tile_grid_ref: return
	_handle_grid_sync()
	
	var input_vec = _get_input_direction()
	var is_currently_active = input_vec.length() > 0.1
	
	if _is_discrete_moving: return

	if is_currently_active:
		_last_valid_dir = input_vec
		_joystick_active_time += delta
		var s_val = current_tile_size / 32.0
		velocity = velocity.move_toward(input_vec * move_speed * s_val, move_speed * acceleration)
	else:
		if _last_joystick_state == true and _joystick_active_time < SHORT_PRESS_THRESHOLD:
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
	if abs(_last_valid_dir.x) > DIAGONAL_THRESHOLD: grid_dir.x = 1 if _last_valid_dir.x > 0 else -1
	if abs(_last_valid_dir.y) > DIAGONAL_THRESHOLD: grid_dir.y = 1 if _last_valid_dir.y > 0 else -1
	if grid_dir == Vector2i.ZERO:
		if abs(_last_valid_dir.x) > abs(_last_valid_dir.y): grid_dir.x = 1 if _last_valid_dir.x > 0 else -1
		else: grid_dir.y = 1 if _last_valid_dir.y > 0 else -1
	
	_is_discrete_moving = true
	current_grid_pos += grid_dir
	var target_pos = _get_current_tile_center()
	
	var move_tween = create_tween().set_parallel(true)
	move_tween.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	
	# 角色平滑移动
	move_tween.tween_property(self, "global_position", target_pos, 0.2)
	# 角色倾斜
	move_tween.tween_property(sprite, "rotation", sign(grid_dir.x) * tilt_amount, 0.1)
	
	# 关键优化：如果气泡开着，强制气泡也参与 Tween 动画，消除闪烁
	if is_instance_valid(bubble_instance) and bubble_instance.visible:
		var y_offset = -(current_tile_size * 0.5) - 10.0
		move_tween.tween_property(bubble_instance, "global_position", target_pos + Vector2(0, y_offset), 0.2)
	
	move_tween.finished.connect(func():
		_is_discrete_moving = false
		_last_valid_dir = Vector2.ZERO
		var recover = create_tween()
		recover.tween_property(sprite, "rotation", 0.0, 0.1)
	)

func _get_current_tile_center() -> Vector2:
	var tile_world_pos = tile_grid_ref.grid_to_world(current_grid_pos)
	var tile_size = tile_grid_ref.get_scaled_tile_size()
	return tile_world_pos + Vector2(tile_size / 2.0, tile_size / 2.0)

func _update_visual_positions(delta, input_vec):
	# 如果正在离散移动，不在此处手动更新气泡位置（交给 Tween）
	if _is_discrete_moving: return

	var target_rot = clamp(input_vec.x * tilt_amount, -tilt_amount, tilt_amount) if input_vec.length() > 0.1 else 0.0
	sprite.rotation = lerp_angle(sprite.rotation, target_rot, delta * 12.0)

	if not is_instance_valid(bubble_instance) or not bubble_instance.visible: return

	# 正常跟随逻辑
	var y_offset = -(current_tile_size * 0.5) - 10.0
	bubble_instance.global_position = global_position + Vector2(0, y_offset)

func _toggle_bubble():
	if not is_instance_valid(bubble_instance): return
	_is_bubble_animating = true
	if bubble_instance.visible:
		_animate_to_normal()
	else:
		_animate_show_bubble()

func _animate_show_bubble():
	bubble_instance.visible = true
	bubble_instance.scale = Vector2.ZERO
	bubble_instance.set_text(last_message)
	# 初始位置立即对齐
	var y_offset = -(current_tile_size * 0.5) - 10.0
	bubble_instance.global_position = global_position + Vector2(0, y_offset)
	
	if bubble_instance.has_method("activate_input"):
		bubble_instance.activate_input()
	
	var b_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b_tween.tween_property(bubble_instance, "scale", Vector2.ONE, 0.25)
	b_tween.finished.connect(func(): _is_bubble_animating = false)

func _animate_to_normal():
	var b_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	b_tween.tween_property(bubble_instance, "scale", Vector2.ZERO, 0.15)
	b_tween.finished.connect(func():
		bubble_instance.visible = false
		_is_bubble_animating = false
	)

func _handle_grid_sync():
	if _is_discrete_moving: return
	if abs(tile_grid_ref.get_view_zoom() - last_known_zoom) > 0.0001:
		update_position_from_grid()
		last_known_zoom = tile_grid_ref.get_view_zoom()

func update_position_from_grid():
	if not tile_grid_ref: return
	global_position = _get_current_tile_center()
	update_character_scale()

func update_character_scale():
	if not sprite or not tile_grid_ref or not sprite.texture: return
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
	var target_s = current_tile_size / sprite.texture.get_size().x
	sprite.scale = Vector2(target_s, target_s)
	collision_shape.scale = sprite.scale

func teleport_to_grid(grid_pos: Vector2i):
	current_grid_pos = grid_pos
	update_position_from_grid()

func _sync_grid_logic_pos():
	if tile_grid_ref and not _is_discrete_moving:
		current_grid_pos = tile_grid_ref.world_to_grid(global_position)

func _get_input_direction() -> Vector2:
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		return joystick_ref.get_joystick_vector()
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func setup_systems(tile_grid, _joystick):
	tile_grid_ref = tile_grid
	joystick_ref = _joystick
	teleport_to_grid(current_grid_pos)
	update_character_scale()
