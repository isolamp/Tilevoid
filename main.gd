extends Node2D
# 游戏主节点 - 修复信号连接

@onready var tile_grid = $TileGrid
@onready var character = $Character
@onready var camera = $Camera2D
@onready var joystick = $UI/VirtualJoystick
@onready var inventory_system = $InventorySystem
@onready var inventory_ui = $InventoryUI
@onready var inventory_panel = $InventoryPanel

func _ready():
	print("🎮 游戏启动")
	print("🧱 瓷砖大小: 100px")
	print("🧍 角色大小: 80px")
	print("📷 相机基础缩放: 1.5x")
	print("🎒 MC式物品栏系统已加载")
	print("🎨 8种基础颜色 + 自定义颜色")

	call_deferred("_setup_game_systems")

func _setup_game_systems():
	print("🔗 初始化游戏系统...")

	await get_tree().process_frame

	if tile_grid:
		print("🧱 初始3x3瓷砖已放置于世界原点周围")

	# 设置角色系统
	if character and character.has_method("setup_systems"):
		character.setup_systems(tile_grid, joystick)

	# 设置TileGrid的引用
	if tile_grid and tile_grid.has_method("set_joystick_reference"):
		tile_grid.set_joystick_reference(joystick)

	if tile_grid and tile_grid.has_method("set_inventory_reference"):
		tile_grid.set_inventory_reference(inventory_system)
		print("🔗 TileGrid已连接物品栏系统")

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
		# 连接面板信号 - 只连接存在的信号
		inventory_panel.add_item_to_hotbar.connect(_on_add_item_to_hotbar)
		print("🔗 连接添加物品到快捷栏信号")
		
		# 注意：delete_item_requested 信号已经被删除，所以不再连接

	print("✅ 所有系统初始化完成")

func _on_hotbar_slot_clicked(slot_index: int):
	print("🎯 主游戏: Hotbar槽位点击", slot_index)

	# 第9个槽位是"..."特殊槽位，用于打开完整物品面板
	if slot_index == 8:
		if inventory_panel:
			print("📦 打开/关闭物品面板")
			var is_open = inventory_panel.toggle_panel()
			print("📦 面板状态:", "打开" if is_open else "关闭")
		else:
			print("⚠️ 主游戏: InventoryPanel未找到")

func _on_add_item_to_hotbar(item_index: int):
	print("🎒 主游戏: 添加物品到快捷栏", item_index)

	# 简单的实现：添加到第一个空槽位
	var hotbar = inventory_system.get_hotbar()
	for i in range(8):  # 只检查前8个槽位，最后一个槽位是特殊的
		if not hotbar[i] or hotbar[i].get("is_special", false):
			inventory_system.add_to_hotbar(item_index, i)
			print("✅ 已添加到快捷栏槽位", i)
			return

	print("⚠️ 快捷栏已满")

func _input(event):
	# 快捷栏UI处理输入
	if inventory_ui and inventory_ui.process_hotbar_input(event):
		get_viewport().set_input_as_handled()
		return

	# 面板处理输入
	if inventory_panel and inventory_panel.process_panel_input(event):
		get_viewport().set_input_as_handled()
		return

	# 游戏全局输入
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F2:
				if tile_grid:
					tile_grid.clear_all_tiles()
					print("🧹 清除所有非初始瓷砖")

			KEY_F3:
				if camera and camera.has_method("reset_zoom"):
					camera.reset_zoom()
			KEY_PLUS, KEY_EQUAL:
				if camera and camera.has_method("zoom_in"):
					camera.zoom_in()
			KEY_MINUS:
				if camera and camera.has_method("zoom_out"):
					camera.zoom_out()

			KEY_F9:
				if joystick and joystick.has_method("toggle_visibility"):
					joystick.toggle_visibility()
					print("🎮 摇杆可见性切换")

			KEY_I:
				if inventory_panel:
					inventory_panel.toggle_panel()

			KEY_E:
				if inventory_system:
					inventory_system.select_next_slot()
			KEY_Q:
				if inventory_system:
					inventory_system.select_previous_slot()

			KEY_P:
				if inventory_system and tile_grid:
					var selected_color = inventory_system.get_selected_color()
					print("🧪 测试放置瓷砖，颜色:", selected_color)
					var grid_pos = tile_grid.world_to_grid(character.position)
					tile_grid.activate_tile(grid_pos, selected_color)
