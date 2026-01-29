# character.gd - 俯视角度角色控制器（走路质感）
extends Sprite2D

@export var move_speed: float = 320.0  # 适中的移动速度
@export var bob_amount: float = 0.8    # 上下浮动幅度（像素）
@export var bob_speed: float = 12.0    # 上下浮动速度

# 状态
var joystick_ref = null
var tile_grid_ref = null
var current_tile_size: float = 32.0
var current_grid_pos: Vector2i = Vector2i(0, 0)
var bob_timer: float = 0.0  # 用于上下浮动的计时器
var original_y_offset: float = 0.0  # 原始Y轴偏移

# 添加：视图参数同步
var current_view_offset: Vector2 = Vector2.ZERO
var current_view_zoom: float = 1.0

# 添加：键盘输入状态
var keyboard_input: Vector2 = Vector2.ZERO

func _ready():
	print("🧍 俯视角角色控制器启动")

	# 加载贴图
	var tex_path = "res://textures/parky.png"
	if ResourceLoader.exists(tex_path):
		var tex = load(tex_path)
		if tex:
			texture = tex
			print("✅ 角色贴图加载成功")
			centered = true
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		else:
			print("❌ 贴图加载失败，使用默认颜色")
			modulate = Color(1, 0.5, 0)
	else:
		print("⚠️ 贴图文件不存在，使用默认颜色")
		modulate = Color(1, 0.5, 0)

	# 设置初始缩放（基于32x32瓷砖）
	if texture:
		var texture_size = texture.get_size()
		var target_scale = 32.0 / texture_size.x
		scale = Vector2(target_scale, target_scale)

	z_index = 10
	print("✅ 角色初始化完成")

func setup_systems(tile_grid, joystick):
	print("🔗 连接角色系统")
	tile_grid_ref = tile_grid
	joystick_ref = joystick

	if tile_grid_ref:
		if tile_grid_ref.has_method("get_scaled_tile_size"):
			current_tile_size = tile_grid_ref.get_scaled_tile_size()
			update_scale()

		if tile_grid_ref.has_method("get_view_offset"):
			current_view_offset = tile_grid_ref.get_view_offset()

		if tile_grid_ref.has_method("get_view_zoom"):
			current_view_zoom = tile_grid_ref.get_view_zoom()

		teleport_to_grid(Vector2i(0, 0))
	else:
		var viewport = get_viewport_rect()
		position = viewport.size / 2

	print("📍 角色位置:", position)

func teleport_to_grid(grid_pos: Vector2i):
	current_grid_pos = grid_pos

	if tile_grid_ref:
		if tile_grid_ref.has_method("grid_to_world"):
			var tile_world_pos = tile_grid_ref.grid_to_world(grid_pos)

			var tile_size = current_tile_size
			if tile_grid_ref.has_method("get_scaled_tile_size"):
				tile_size = tile_grid_ref.get_scaled_tile_size()

			var tile_center = tile_world_pos + Vector2(tile_size / 2, tile_size / 2)
			position = Vector2(floor(tile_center.x), floor(tile_center.y))
			update_scale()

			print("🚀 传送到网格:", grid_pos, "位置:", position)

func update_scale():
	if not tile_grid_ref or not texture:
		return

	if tile_grid_ref.has_method("get_scaled_tile_size"):
		current_tile_size = tile_grid_ref.get_scaled_tile_size()

	var texture_size = texture.get_size()
	var target_scale = current_tile_size / texture_size.x
	scale = Vector2(target_scale, target_scale)

func _process(delta):
	# 检查视图参数是否改变
	if tile_grid_ref:
		if tile_grid_ref.has_method("get_scaled_tile_size"):
			var new_tile_size = tile_grid_ref.get_scaled_tile_size()
			if abs(new_tile_size - current_tile_size) > 0.1:
				current_tile_size = new_tile_size
				update_scale()

		if tile_grid_ref.has_method("get_view_offset") and tile_grid_ref.has_method("get_view_zoom"):
			var new_offset = tile_grid_ref.get_view_offset()
			var new_zoom = tile_grid_ref.get_view_zoom()
			
			if new_offset != current_view_offset or abs(new_zoom - current_view_zoom) > 0.001:
				current_view_offset = new_offset
				current_view_zoom = new_zoom
				update_position_from_grid()

	# 处理输入和移动
	var is_moving = false
	var movement_vector = Vector2.ZERO
	
	# 处理摇杆输入（移动端）
	if joystick_ref and joystick_ref.has_method("is_joystick_active"):
		if joystick_ref.is_joystick_active():
			var joy_vec = joystick_ref.get_joystick_vector()
			var joy_strength = joystick_ref.get_joystick_strength()

			if joy_strength > 0.1:
				is_moving = true
				movement_vector = joy_vec * joy_strength
	else:
		# 处理键盘输入（桌面端）
		if keyboard_input.length() > 0:
			is_moving = true
			movement_vector = keyboard_input.normalized()

	# 应用移动
	if is_moving:
		# 更新浮动计时器
		bob_timer += delta * bob_speed * movement_vector.length()
		
		# 计算移动量
		var move_amount = movement_vector * move_speed * delta
		var new_position = position + move_amount
		
		# 添加上下浮动效果
		if movement_vector.length() > 0.3:  # 只在中高速移动时添加浮动
			var bob_offset = sin(bob_timer) * bob_amount
			new_position.y += bob_offset
		
		# 更新位置
		position = Vector2(floor(new_position.x), floor(new_position.y))
		update_grid_position()
	else:
		# 停止时重置浮动
		bob_timer = 0.0

func update_position_from_grid():
	if tile_grid_ref and tile_grid_ref.has_method("grid_to_world"):
		var tile_world_pos = tile_grid_ref.grid_to_world(current_grid_pos)
		var tile_center = tile_world_pos + Vector2(current_tile_size / 2, current_tile_size / 2)
		position = Vector2(floor(tile_center.x), floor(tile_center.y))

func update_grid_position():
	if tile_grid_ref and tile_grid_ref.has_method("world_to_grid"):
		var new_grid_pos = tile_grid_ref.world_to_grid(position)
		if new_grid_pos != current_grid_pos:
			current_grid_pos = new_grid_pos

func _input(event):
	if event is InputEventKey:
		if event.pressed:
			match event.keycode:
				KEY_W, KEY_UP:
					keyboard_input.y = -1
				KEY_S, KEY_DOWN:
					keyboard_input.y = 1
				KEY_A, KEY_LEFT:
					keyboard_input.x = -1
				KEY_D, KEY_RIGHT:
					keyboard_input.x = 1
		else:
			match event.keycode:
				KEY_W, KEY_UP:
					if keyboard_input.y == -1:
						keyboard_input.y = 0
				KEY_S, KEY_DOWN:
					if keyboard_input.y == 1:
						keyboard_input.y = 0
				KEY_A, KEY_LEFT:
					if keyboard_input.x == -1:
						keyboard_input.x = 0
				KEY_D, KEY_RIGHT:
					if keyboard_input.x == 1:
						keyboard_input.x = 0

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_R:
				teleport_to_grid(Vector2i(0, 0))
				bob_timer = 0.0
				print("🔄 角色位置重置")
			KEY_F7:
				print("🧍 角色调试信息:")
				print("  位置:", position)
				print("  网格位置:", current_grid_pos)
				print("  移动速度:", move_speed)
				print("  浮动幅度:", bob_amount)
				print("  浮动速度:", bob_speed)
