extends Sprite2D

@export var move_speed: float = 320.0  # 适中的移动速度
@export var bob_amount: float = 0.8    # 上下浮动幅度（像素）
@export var bob_speed: float = 12.0    # 上下浮动速度

# 状态
var joystick_ref = null
var tile_grid_ref = null
var bob_timer: float = 0.0  # 用于上下浮动的计时器
var movement_vector: Vector2 = Vector2.ZERO

# 键盘输入状态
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
			texture_filter = TEXTURE_FILTER_NEAREST
		else:
			print("❌ 贴图加载失败，使用默认颜色")
			modulate = Color(1, 0.5, 0)
	else:
		print("⚠️ 贴图文件不存在，使用默认颜色")
		modulate = Color(1, 0.5, 0)
	
	# 设置初始缩放（角色大小80px，从96px改为80px）
	if texture:
		var texture_size = texture.get_size()
		var target_scale = 80.0 / texture_size.x
		scale = Vector2(target_scale, target_scale)
	
	z_index = 10
	print("✅ 角色初始化完成")

func setup_systems(tile_grid, joystick):
	print("🔗 连接角色系统")
	tile_grid_ref = tile_grid
	joystick_ref = joystick
	
	# 初始位置在世界原点(0,0)，正好是3x3初始瓷砖的中心
	position = Vector2(0, 0)
	print("📍 角色位置:", position)
	print("🎮 摇杆连接:", "成功" if joystick_ref else "失败")

func _process(delta):
	# 处理输入和移动
	var input_vector = Vector2.ZERO
	
	# 处理摇杆输入（移动端）- 优先
	if joystick_ref and joystick_ref.has_method("is_joystick_active"):
		if joystick_ref.is_joystick_active():
			var joy_vec = joystick_ref.get_joystick_vector()
			var joy_strength = joystick_ref.get_joystick_strength()

			if joy_strength > 0.1:
				input_vector = joy_vec * joy_strength
	
	# 如果没有摇杆输入或摇杆强度不足，使用键盘输入
	if input_vector.length() == 0 and keyboard_input.length() > 0:
		input_vector = keyboard_input.normalized()
	
	# 应用移动
	if input_vector.length() > 0:
		# 更新浮动计时器
		bob_timer += delta * bob_speed * input_vector.length()
		
		# 计算移动量
		var move_amount = input_vector * move_speed * delta
		position += move_amount
		
		# 添加上下浮动效果
		if input_vector.length() > 0.3:  # 只在中高速移动时添加浮动
			var bob_offset = sin(bob_timer) * bob_amount
			position.y += bob_offset
		
		# 记录移动向量
		movement_vector = input_vector
	else:
		# 停止时重置浮动
		bob_timer = 0.0
		movement_vector = Vector2.ZERO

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
				# 重置角色位置到世界原点
				position = Vector2(0, 0)
				bob_timer = 0.0
				keyboard_input = Vector2.ZERO
				print("🔄 角色位置重置到世界原点")
			KEY_F7:
				print("🧍 角色调试信息:")
				print("  位置:", position)
				print("  移动速度:", move_speed)
				print("  浮动幅度:", bob_amount)
				print("  浮动速度:", bob_speed)
				print("  摇杆连接:", "已连接" if joystick_ref else "未连接")
				if joystick_ref:
					print("  摇杆激活:", joystick_ref.is_joystick_active())
					print("  摇杆向量:", joystick_ref.get_joystick_vector())
					print("  摇杆强度:", joystick_ref.get_joystick_strength())
