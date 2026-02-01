extends Node2D

# 游戏主节点
@onready var tile_grid = $TileGrid
@onready var character = $Character
@onready var camera = $Camera2D
@onready var joystick = $UI/VirtualJoystick
@onready var inventory_system = $InventorySystem
@onready var inventory_ui = $InventoryUI
@onready var inventory_panel = $InventoryPanel

# 游戏状态
var is_inventory_open = false

func _ready():
	print("🎮 游戏启动")
	print("🧱 瓷砖大小: 100px")
	print("🧍 角色大小: 80px")
	print("📷 相机基础缩放: 1.5x")
	print("🎒 MC式物品栏系统已加载")
	print("🎨 8种基础颜色 + 自定义颜色 + 全部物品面板")
	
	# 立即获取屏幕信息
	_check_screen_info()
	
	# 延迟一帧确保所有节点初始化
	call_deferred("_setup_game_systems")

func _check_screen_info():
	var viewport = get_viewport()
	var visible_rect = viewport.get_visible_rect()
	print("🖥️  屏幕信息:")
	print("  视口大小:", viewport.size)
	print("  可见区域:", visible_rect.size)
	print("  可见比例:", visible_rect.size.x / visible_rect.size.y)

func _setup_game_systems():
	print("🔗 初始化游戏系统...")
	
	# 确保所有节点都正确获取
	await get_tree().process_frame
	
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
	
	# 设置TileGrid的物品栏引用
	if tile_grid and tile_grid.has_method("set_inventory_reference"):
		tile_grid.set_inventory_reference(inventory_system)
		print("🔗 TileGrid已连接物品栏系统")
	
	# 设置TileGrid的快捷栏UI引用
	if tile_grid and tile_grid.has_method("set_inventory_ui_reference"):
		tile_grid.set_inventory_ui_reference(inventory_ui)
		print("🔗 TileGrid已连接快捷栏UI")
	
	# 设置相机跟随角色
	if camera and camera.has_method("set_target"):
		camera.set_target(character)
		print("📷 相机跟随角色")
	
	# 连接UI信号
	if inventory_ui:
		inventory_ui.hotbar_slot_clicked.connect(_on_hotbar_slot_clicked)
		print("🔗 连接快捷栏UI信号")
	
	if inventory_panel:
		inventory_panel.add_item_to_hotbar.connect(_on_add_item_to_hotbar)
		inventory_panel.delete_item_requested.connect(_on_delete_item_requested)
		print("🔗 连接完整物品面板信号")
	
	# 测试：打印当前选中颜色
	if inventory_system:
		var selected_color = inventory_system.get_selected_color()
		var selected_item = inventory_system.get_selected_item()
		print("🎯 初始选中物品:", selected_item.item_name if selected_item else "无")
		print("🎨 初始选中颜色:", selected_color)
	
	print("✅ 所有系统初始化完成")

func _on_hotbar_slot_clicked(slot_index: int):
	print("🎯 主游戏: Hotbar槽位点击", slot_index)
	
	# 第9个槽位是"..."特殊槽位，用于打开完整物品面板
	if slot_index == 8:
		if inventory_panel:
			is_inventory_open = inventory_panel.toggle_panel()
		else:
			print("⚠️ 主游戏: InventoryPanel未找到")
	else:
		# 其他槽位由快捷栏UI自己处理选择
		pass

func _on_add_item_to_hotbar(item_index: int):
	print("🎒 主游戏: 添加物品到快捷栏", item_index)
	
	# 简单的实现：添加到第一个空槽位
	var hotbar = inventory_system.get_hotbar()
	for i in range(8):  # 只检查前8个槽位，最后一个槽位是特殊的
		if not hotbar[i] or hotbar[i].get("is_special", false):
			inventory_system.add_to_hotbar(item_index, i)
			print("✅ 已添加到快捷栏槽位", i)
			return
	
	print("⚠️ 快捷栏已满，请先清空一个槽位")

func _on_delete_item_requested(item_index: int):
	print("🗑️ 主游戏: 删除物品请求", item_index)
	
	# 确认删除
	inventory_system.remove_item(item_index)
	print("✅ 物品已删除")

func _input(event):
	# 首先让UI模块处理输入
	if inventory_ui and inventory_ui.process_hotbar_input(event):
		get_viewport().set_input_as_handled()
		return
	
	if inventory_panel and inventory_panel.process_panel_input(event):
		get_viewport().set_input_as_handled()
		return
	
	# 游戏全局输入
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
			
			# 物品栏控制
			KEY_I:
				if inventory_panel:
					is_inventory_open = inventory_panel.toggle_panel()
				else:
					print("⚠️ 主游戏: InventoryPanel未找到")
			KEY_C:
				if inventory_panel:
					inventory_panel.toggle_color_picker()
			
			# 快捷栏切换
			KEY_E:
				if inventory_system:
					inventory_system.select_next_slot()
			KEY_Q:
				if inventory_system:
					inventory_system.select_previous_slot()
			
			# 测试添加自定义颜色
			KEY_F8:
				if inventory_system:
					# 添加随机颜色作为测试
					var random_color = Color(randf(), randf(), randf(), 1.0)
					var color_names = ["深红", "海洋", "森林", "日落", "紫罗兰", "琥珀", "翡翠", "天蓝"]
					var random_name = color_names[randi() % color_names.size()]
					inventory_system.add_custom_color(random_color, random_name)
					print("🎨 添加随机自定义颜色:", random_name, random_color)
			
			# 调试：打印系统状态
			KEY_F10:
				print("=== 系统调试信息 ===")
				print("角色:", "存在" if character else "不存在")
				print("摇杆:", "存在" if joystick else "不存在")
				print("物品栏系统:", "存在" if inventory_system else "不存在")
				print("快捷栏UI:", "存在" if inventory_ui else "不存在")
				print("完整物品面板:", "存在" if inventory_panel else "不存在")
				
				if inventory_system:
					var selected = inventory_system.get_selected_item()
					print("当前选中物品:", selected.item_name if selected else "无")
					print("当前选中槽位:", inventory_system.get_selected_slot_index())
					print("快捷栏槽位数:", inventory_system.get_hotbar().size())
					print("所有物品数:", inventory_system.get_all_items().size())
				
				# 打印坐标信息
				if tile_grid:
					print("瓷砖网格调试:")
					print("  角色世界位置:", character.position)
					print("  角色网格位置:", tile_grid.world_to_grid(character.position))
			
			# 测试放置功能
			KEY_P:
				if inventory_system and tile_grid:
					var selected_color = inventory_system.get_selected_color()
					print("🧪 测试放置瓷砖，颜色:", selected_color)
					# 在角色位置放置瓷砖
					var grid_pos = tile_grid.world_to_grid(character.position)
					tile_grid.activate_tile(grid_pos, selected_color)
