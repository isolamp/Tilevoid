extends Node2D

# 游戏主节点
@onready var tile_grid = $TileGrid
@onready var background = $Background
@onready var stars = $Stars
@onready var character = $Character
@onready var camera = $Camera2D
@onready var joystick = $UI/VirtualJoystick

func _ready():
	print("🎮 游戏启动 - 瓷砖大小: 128px")
	print("🧍 角色大小: 96px")
	print("📷 相机缩放: 1.5x")
	
	# 延迟一帧确保所有节点初始化
	call_deferred("_setup_game_systems")

func _setup_game_systems():
	print("🔗 初始化游戏系统...")
	
	# 获取瓷砖数量
	if tile_grid:
		print("🧱 初始3x3瓷砖已放置于世界原点周围")
		print("🧱 总瓷砖数量: ", tile_grid.get_active_tile_count())
	
	# 设置角色系统
	if character and character.has_method("setup_systems"):
		print("🔗 连接角色和摇杆...")
		character.setup_systems(tile_grid, joystick)
	
	# 设置TileGrid的摇杆引用
	if tile_grid and tile_grid.has_method("set_joystick_reference"):
		tile_grid.set_joystick_reference(joystick)
	
	# 设置相机跟随角色
	if camera and camera.has_method("set_target"):
		camera.set_target(character)
		print("📷 相机跟随角色")
	
	# 设置背景和星星的引用（如果需要）
	if background and background.has_method("set_tile_grid"):
		background.tile_grid = tile_grid
	if stars and stars.has_method("set_tile_grid"):
		stars.tile_grid = tile_grid
	
	print("✅ 所有系统初始化完成")

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F2:
				# 清除所有非初始瓷砖
				if tile_grid:
					tile_grid.clear_all_tiles()
					print("🧹 清除所有非初始瓷砖")
					print("🧱 剩余瓷砖数量: ", tile_grid.get_active_tile_count())
			
			# 相机控制
			KEY_F3:
				if camera and camera.has_method("reset_zoom"):
					camera.reset_zoom()
			KEY_PLUS, KEY_EQUAL:
				if camera and camera.has_method("zoom_in"):
					camera.zoom_in()
			KEY_MINUS:
				if camera and camera.has_method("zoom_out"):
					camera.zoom_out()
			
			# 摇杆可见性切换（测试用）
			KEY_F9:
				if joystick and joystick.has_method("toggle_visibility"):
					joystick.toggle_visibility()
					print("🎮 摇杆可见性切换")
			
			# 调试：打印系统状态
			KEY_F10:
				print("=== 系统调试信息 ===")
				print("角色:", "存在" if character else "不存在")
				print("摇杆:", "存在" if joystick else "不存在")
				if character and joystick:
					print("摇杆连接:", "已连接")
					print("摇杆激活:", joystick.is_joystick_active())
					print("摇杆向量:", joystick.get_joystick_vector())
					print("摇杆强度:", joystick.get_joystick_strength())
				
				# 打印坐标信息
				if tile_grid:
					print("瓷砖网格调试:")
					print("  角色世界位置:", character.position)
					print("  角色网格位置:", tile_grid.world_to_grid(character.position))
					
					# 检查3x3初始瓷砖位置
					for x in range(-1, 2):
						for y in range(-1, 2):
							var grid_pos = Vector2i(x, y)
							var world_pos = tile_grid.grid_to_world(grid_pos)
							print("  瓷砖", grid_pos, " -> 世界", world_pos)
