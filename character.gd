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

var _is_transitioning: bool = false

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	input_pickable = true
	_setup_nodes()
	z_index = 10
	input_event.connect(_on_input_event)
	
	if Global._is_loaded:
		_init_bubble()
	else:
		Global.resources_fully_loaded.connect(_init_bubble, CONNECT_ONE_SHOT)

func _init_bubble():
	# 使用统一后的变量名 bubble_scene
	if not Global.bubble_scene: return
	bubble_instance = Global.bubble_scene.instantiate()
	bubble_instance.top_level = true 
	bubble_instance.visible = false
	bubble_instance.scale = Vector2.ZERO
	get_tree().root.add_child(bubble_instance)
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
	shape.radius = 35.0
	collision_shape.shape = shape
	add_child(collision_shape)

func _physics_process(delta):
	if not tile_grid_ref: return
	_handle_grid_sync()
	var input_vec = _get_input_direction()
	
	if input_vec.length() > 0:
		var s_val = current_tile_size / 32.0
		velocity = velocity.move_toward(input_vec * move_speed * s_val, move_speed * acceleration)
		bob_timer += delta * bob_speed
	else:
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 0.5)

	move_and_slide()
	_sync_grid_logic_pos()
	
	if not _is_transitioning:
		_update_visual_positions(delta, input_vec)

func _update_visual_positions(delta, input_vec):
	if not is_instance_valid(bubble_instance) or not bubble_instance.visible: 
		sprite.rotation = lerp_angle(sprite.rotation, input_vec.x * tilt_amount, delta * 10.0)
		return
		
	if not bubble_instance.has_method("get_is_long_mode"):
		return

	var is_long = bubble_instance.get_is_long_mode()
	var xform_inv = get_viewport().get_canvas_transform().affine_inverse()
	
	if is_long:
		var screen_size = get_viewport_rect().size
		var target_world_pos = xform_inv * (screen_size - Vector2(160, 160))
		sprite.global_position = target_world_pos
		collision_shape.global_position = target_world_pos
		bubble_instance.global_position = xform_inv * Vector2.ZERO 
	else:
		sprite.position = sprite.position.lerp(Vector2.ZERO, delta * 15.0)
		collision_shape.position = Vector2.ZERO
		var y_offset = -(current_tile_size * 0.5) - 10.0
		bubble_instance.global_position = global_position + Vector2(0, y_offset)
	
	sprite.rotation = lerp_angle(sprite.rotation, input_vec.x * tilt_amount, delta * 10.0)

func _on_input_event(_viewport, event, _shape_idx):
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_toggle_bubble()
		get_viewport().set_input_as_handled()

func _toggle_bubble():
	if not is_instance_valid(bubble_instance): return
	if bubble_instance.visible and bubble_instance.scale.x > 0.5:
		_animate_to_normal()
	else:
		_animate_show_bubble()

func _animate_show_bubble():
	bubble_instance.visible = true
	bubble_instance.set_text(last_message)
	if bubble_instance.has_method("activate_input"):
		bubble_instance.activate_input()
	
	var b_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b_tween.tween_property(bubble_instance, "scale", Vector2.ONE, 0.3)

func _animate_to_normal():
	_is_transitioning = true
	var b_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	b_tween.tween_property(bubble_instance, "scale", Vector2.ZERO, 0.2)
	await b_tween.finished
	bubble_instance.visible = false
	_is_transitioning = false

func _handle_grid_sync():
	var curr_zoom = tile_grid_ref.get_view_zoom()
	var curr_offset = tile_grid_ref.get_view_offset()
	if abs(curr_zoom - last_known_zoom) > 0.0001 or curr_offset.distance_to(last_known_offset) > 0.1:
		update_position_from_grid()
		last_known_zoom = curr_zoom
		last_known_offset = curr_offset

func update_position_from_grid():
	if not tile_grid_ref: return
	var tile_world_pos = tile_grid_ref.grid_to_world(current_grid_pos)
	var tile_size = tile_grid_ref.get_scaled_tile_size()
	global_position = tile_world_pos + Vector2(tile_size / 2.0, tile_size / 2.0)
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
	if tile_grid_ref:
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
