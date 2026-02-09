extends CharacterBody2D

@export var move_speed: float = 350.0 
@export var acceleration: float = 0.2
@export var bob_amount: float = 0.4
@export var bob_speed: float = 12.0
@export var tilt_amount: float = 0.15 

var bubble_instance: Control = null
var last_message: String = ""
var bubble_scene: PackedScene = preload("res://Bubble.tscn")

var sprite: Sprite2D
var joystick_ref = null
var tile_grid_ref = null
var current_grid_pos: Vector2i = Vector2i(0, 0)
var current_tile_size: float = 32.0
var bob_timer: float = 0.0
var last_known_zoom: float = 1.0
var last_known_offset: Vector2 = Vector2.ZERO

func _ready():
	motion_mode = MOTION_MODE_FLOATING
	input_pickable = true 
	_setup_sprite()
	z_index = 10
	input_event.connect(_on_input_event)

func _setup_sprite():
	sprite = Sprite2D.new()
	add_child(sprite)
	var tex = load("res://textures/parky.png")
	if tex:
		sprite.texture = tex
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var col = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 28.0 
	col.shape = shape
	add_child(col)

func _physics_process(delta):
	if not tile_grid_ref: return
	_handle_grid_sync()
	_update_bubble_transform()

	var input_vec = _get_input_direction()
	var target_tilt = 0.0
	if input_vec.length() > 0:
		var speed_scale = current_tile_size / 32.0
		velocity = velocity.move_toward(input_vec * move_speed * speed_scale, move_speed * acceleration)
		bob_timer += delta * bob_speed
		sprite.position.y = sin(bob_timer) * bob_amount
		target_tilt = input_vec.x * tilt_amount
	else:
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 0.5)
		sprite.position.y = move_toward(sprite.position.y, 0, delta * 5)
	
	sprite.rotation = lerp_angle(sprite.rotation, target_tilt, delta * 10.0)
	move_and_slide()
	_sync_grid_logic_pos()

func _on_input_event(_viewport, event, _shape_idx):
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_toggle_bubble()
		get_viewport().set_input_as_handled()

func _toggle_bubble():
	if is_instance_valid(bubble_instance):
		bubble_instance.queue_free()
		bubble_instance = null
	else:
		bubble_instance = bubble_scene.instantiate()
		bubble_instance.top_level = true
		get_tree().root.add_child(bubble_instance)
		bubble_instance.set_text(last_message)
		bubble_instance.text_updated.connect(func(t): last_message = t)

func _update_bubble_transform():
	if is_instance_valid(bubble_instance):
		var y_offset = -(current_tile_size * 0.5) - 10.0
		bubble_instance.global_position = global_position + Vector2(0, y_offset)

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
	update_scale()

func update_scale():
	if not sprite or not tile_grid_ref or not sprite.texture: return
	current_tile_size = tile_grid_ref.get_scaled_tile_size()
	var s = current_tile_size / sprite.texture.get_size().x
	sprite.scale = Vector2(s, s)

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

func setup_systems(tile_grid, joystick):
	tile_grid_ref = tile_grid
	joystick_ref = joystick
	teleport_to_grid(Vector2i(0, 0))
	update_scale()
