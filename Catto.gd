extends CharacterBody2D

@export var move_speed: float = 2.5 
@export var detection_range: int = 15

var tile_grid_ref: Node2D = null
var sprite: Sprite2D
var current_grid_pos: Vector2i = Vector2i.ZERO
var _target_grid_pos: Vector2i = Vector2i.ZERO
var _is_moving: bool = false

func _ready():
	z_index = 15 # 略高于玩家
	_setup_visuals()
	tile_grid_ref = get_tree().root.find_child("TileGrid", true, false)

func _setup_visuals():
	sprite = Sprite2D.new()
	add_child(sprite)
	var tex = load("res://textures/catto.png")
	if tex:
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		# 临时占位图：红色方块
		var p = GradientTexture2D.new()
		p.width = 32; p.height = 32
		p.fill = GradientTexture2D.FILL_SQUARE
		sprite.texture = p
		sprite.modulate = Color(1, 0, 0) # 红色

func _process(delta):
	if not tile_grid_ref: return
	
	# 视觉尺寸缩放对齐
	var s_size = tile_grid_ref.get_scaled_tile_size()
	if sprite.texture:
		var target_s = (s_size * 0.8) / sprite.texture.get_size().x
		sprite.scale = sprite.scale.lerp(Vector2(target_s, target_s), delta * 10.0)

func _physics_process(delta):
	if not tile_grid_ref: return
	
	if not _is_moving:
		_decide_next_move()
	
	if _is_moving:
		_perform_move(delta)

func _decide_next_move():
	var player = get_tree().root.find_child("Character", true, false)
	if not player: return
	
	var p_grid = tile_grid_ref.world_to_grid(player.global_position)
	var diff = p_grid - current_grid_pos
	
	# 如果玩家在范围内
	if diff != Vector2i.ZERO and diff.length() < detection_range:
		# 简单的轴向寻路：先水平后垂直
		var step = Vector2i.ZERO
		if abs(diff.x) > abs(diff.y):
			step.x = sign(diff.x)
		else:
			step.y = sign(diff.y)
			
		var next = current_grid_pos + step
		# 关键：猫只能走在有瓷砖的地方
		if tile_grid_ref.has_tile_at(next):
			_target_grid_pos = next
			_is_moving = true

func _perform_move(delta):
	var target_world = tile_grid_ref.grid_to_world(_target_grid_pos) + (Vector2(16, 16) * tile_grid_ref.scale.x)
	var move_vec = global_position.move_toward(target_world, move_speed * tile_grid_ref.get_view_zoom() * 20.0 * delta)
	global_position = move_vec
	
	# 转向
	if _target_grid_pos.x != current_grid_pos.x:
		sprite.flip_h = (_target_grid_pos.x < current_grid_pos.x)

	if global_position.distance_to(target_world) < 1.0:
		global_position = target_world
		current_grid_pos = _target_grid_pos
		_is_moving = false
