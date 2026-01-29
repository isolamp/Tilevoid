# inventory.gd - 修复版，添加缺失的方法

extends Node2D

# 物品栏参数
var slot_size = 64  # 槽位大小
var slot_margin = 6  # 槽位间距
var slots = 9  # 9个槽位（白+灰+红橙黄绿青蓝紫）
var current_selected = 0

# 正确顺序：白色第一，灰色第二，然后彩虹七色
var slot_colors = [
	Color("FFFFFF"),  # 白色 (1)
	Color("CCCCCC"),  # 灰色 (2)
	Color("FF9999"),  # 浅红色 (3)
	Color("FFCC99"),  # 浅橙色 (4)
	Color("FFFF99"),  # 浅黄色 (5)
	Color("99FF99"),  # 浅绿色 (6)
	Color("99FFFF"),  # 浅青色 (7)
	Color("9999FF"),  # 浅蓝色 (8)
	Color("FF99FF")   # 浅紫色 (9)
]

# 边框颜色 - 明显对比度
var border_colors = [
	Color("999999"),  # 白色边框 (深灰)
	Color("666666"),  # 灰色边框 (深灰)
	Color("990000"),  # 深红
	Color("994C00"),  # 深橙
	Color("999900"),  # 深黄
	Color("009900"),  # 深绿
	Color("009999"),  # 深青
	Color("000099"),  # 深蓝
	Color("990099")   # 深紫
]

# 位置参数
var vertical_offset = 150  # 距离底部150像素

# 外部系统引用
var tile_types = null
var tile_grid = null

func _ready():
	print("🎒 物品栏系统初始化 - 正确颜色顺序")
	visible = true
	z_index = 10

func setup(tile_types_ref, tile_grid_ref):
	tile_types = tile_types_ref
	tile_grid = tile_grid_ref
	print("🔗 物品栏已连接到系统")
	queue_redraw()

func _draw():
	# 计算物品栏位置（屏幕底部上方，居中）
	var viewport_size = get_viewport().size
	var total_width = slots * (slot_size + slot_margin) - slot_margin
	var start_x = (viewport_size.x - total_width) / 2
	var y_pos = viewport_size.y - vertical_offset

	# 绘制物品栏背景
	var bg_rect = Rect2(start_x - 10, y_pos - 10, total_width + 20, slot_size + 20)
	draw_rect(bg_rect, Color(0.1, 0.1, 0.1, 0.9), true)

	# 绘制所有槽位
	for i in range(slots):
		var x = start_x + i * (slot_size + slot_margin)
		var rect = Rect2(x, y_pos, slot_size, slot_size)

		# 槽位背景
		var slot_bg_color = Color(0.15, 0.15, 0.15, 0.8)
		draw_rect(rect, slot_bg_color, true)

		# 如果被选中，绘制选中效果
		if i == current_selected:
			var highlight_rect = rect.grow(3)
			draw_rect(highlight_rect, Color(1.0, 1.0, 1.0, 0.8), false, 2)

		# 普通边框
		draw_rect(rect, Color(0.4, 0.4, 0.4, 0.8), false, 2)

		# 绘制颜色块
		var color_index = i % slot_colors.size()
		var color_rect = rect.grow(-8)

		# 填充颜色
		draw_rect(color_rect, slot_colors[color_index], true)

		# 内部边框
		draw_rect(color_rect, border_colors[color_index], false, 3)

func select_slot(index):
	if index >= 0 and index < slots:
		current_selected = index

		# 设置瓷砖类型
		if tile_grid:
			# 使用正确的瓷砖类型ID
			var tile_type_id = "tile_" + str(index)

			# 调用新的方法设置当前瓷砖类型
			if tile_grid.has_method("set_current_tile_type_id"):
				tile_grid.set_current_tile_type_id(tile_type_id)
			else:
				# 回退到旧方法
				print("⚠️  TileGrid 没有 set_current_tile_type_id 方法，尝试设置 data_manager")
				if tile_grid.has_method("_set_current_tile_type"):
					tile_grid.call("_set_current_tile_type", tile_type_id)
				else:
					push_error("❌ 无法设置瓷砖类型ID: " + tile_type_id)

		queue_redraw()
		print("✅ 选中槽位 ", index + 1, " (颜色: ", get_color_name(index), ")")
		return true
	return false

# 添加缺失的方法
func get_selected_tile_type():
	# 返回当前选中的瓷砖类型索引
	return current_selected + 1  # 转换为1-9

func get_color_name(index):
	var names = ["白色", "灰色", "红色", "橙色", "黄色", "绿色", "青色", "蓝色", "紫色"]
	return names[index] if index < names.size() else "未知"

func get_slot_at_position(screen_pos):
	var viewport_size = get_viewport().size
	var total_width = slots * (slot_size + slot_margin) - slot_margin
	var start_x = (viewport_size.x - total_width) / 2
	var y_pos = viewport_size.y - vertical_offset

	for i in range(slots):
		var x = start_x + i * (slot_size + slot_margin)
		var rect = Rect2(x, y_pos, slot_size, slot_size)

		if rect.has_point(screen_pos):
			return i

	return -1

func _on_window_resized():
	queue_redraw()
