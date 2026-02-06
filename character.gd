# character.gd - 物理同步版
extends CharacterBody2D

@export var move_speed: float = 320.0
@export var bob_amount: float = 0.8
@export var bob_speed: float = 12.0

var sprite: Sprite2D
var joystick_ref = null
var tile_grid_ref = null
var current_tile_size: float = 32.0
var current_grid_pos: Vector2i = Vector2i(0, 0)
var bob_timer: float = 0.0
var keyboard_input: Vector2 = Vector2.ZERO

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
		else:
			sprite.modulate = Color(1, 0.5, 0)
	else:
		sprite.modulate = Color(1, 0.5, 0)

	z_index = 10

func setup_systems(tile_grid, joystick):
	tile_grid_ref = tile_grid
	joystick_ref = joystick
	update_scale()
	teleport_to_grid(Vector2i(0, 0))

# 必须保留：供 TileGrid.gd 调用，解决 Error 问题
func update_position_from_grid():
	if tile_grid_ref and tile_grid_ref.has_method("grid_to_world"):
		var tile_world_pos = tile_grid_ref.grid_to_world(current_grid_pos)
		var tile_size = current_tile_size
		if tile_grid_ref.has_method("get_scaled_tile_size"):
			tile_size = tile_grid_ref.get_scaled_tile_size()
		
		var tile_center = tile_world_pos + Vector2(tile_size / 2, tile_size / 2)
		global_position = tile_center

func teleport_to_grid(grid_pos: Vector2i):
	current_grid_pos = grid_pos
	update_position_from_grid()

func update_scale():
	if not sprite or not tile_grid_ref or not sprite.texture: return
	if tile_grid_ref.has_method("get_scaled_tile_size"):
		current_tile_size = tile_grid_ref.get_scaled_tile_size()
	
	var target_scale = current_tile_size / sprite.texture.get_size().x
	sprite.scale = Vector2(target_scale, target_scale)

func _physics_process(delta):
	# 自动同步缩放
	if tile_grid_ref and tile_grid_ref.has_method("get_scaled_tile_size"):
		var ts = tile_grid_ref.get_scaled_tile_size()
		if abs(ts - current_tile_size) > 0.1:
			update_scale()

	var move_vec = Vector2.ZERO
	if joystick_ref and joystick_ref.has_method("is_joystick_active") and joystick_ref.is_joystick_active():
		move_vec = joystick_ref.get_joystick_vector() * joystick_ref.get_joystick_strength()
	else:
		move_vec = keyboard_input.normalized()

	if move_vec.length() > 0:
		velocity = move_vec * move_speed
		bob_timer += delta * bob_speed
		sprite.position.y = sin(bob_timer) * bob_amount
		move_and_slide()
		update_grid_position()
	else:
		velocity = velocity.move_toward(Vector2.ZERO, move_speed * 0.2)
		move_and_slide()
		sprite.position.y = move_toward(sprite.position.y, 0, delta * 5)

func update_grid_position():
	if tile_grid_ref and tile_grid_ref.has_method("world_to_grid"):
		current_grid_pos = tile_grid_ref.world_to_grid(global_position)

func _input(event):
	if event is InputEventKey:
		if event.pressed:
			match event.keycode:
				KEY_W, KEY_UP: keyboard_input.y = -1
				KEY_S, KEY_DOWN: keyboard_input.y = 1
				KEY_A, KEY_LEFT: keyboard_input.x = -1
				KEY_D, KEY_RIGHT: keyboard_input.x = 1
				KEY_R: teleport_to_grid(Vector2i(0, 0))
		else:
			match event.keycode:
				KEY_W, KEY_UP: if keyboard_input.y == -1: keyboard_input.y = 0
				KEY_S, KEY_DOWN: if keyboard_input.y == 1: keyboard_input.y = 0
				KEY_A, KEY_LEFT: if keyboard_input.x == -1: keyboard_input.x = 0
				KEY_D, KEY_RIGHT: if keyboard_input.x == 1: keyboard_input.x = 0
