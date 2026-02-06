extends Node2D

var slot_size = 72
var slot_margin = 8
var slots_count = 9
var current_selected = 0
var tile_types = null
var tile_grid = null

# 缓存槽位区域用于点击检测
var slot_rects = []

func setup(tt, tg):
	tile_types = tt
	tile_grid = tg
	queue_redraw()

func get_slot_at_position(screen_pos: Vector2) -> int:
	# 将屏幕坐标转换为本地坐标
	var local_pos = to_local(screen_pos)
	for i in range(slot_rects.size()):
		if slot_rects[i].has_point(local_pos):
			return i
	return -1

func _draw():
	if not tile_types: return
	
	var view_size = get_viewport_rect().size
	var total_w = slots_count * (slot_size + slot_margin) - slot_margin
	var start_x = (view_size.x - total_w) / 2
	var y_pos = view_size.y - 110 # 稍微抬高一点，防止挡住系统手势
	
	slot_rects.clear()
	
	# 动态获取所有可用的瓷砖 ID
	var all_ids = []
	if tile_types.has_method("get_all_tile_ids"):
		all_ids = tile_types.get_all_tile_ids()
	else:
		# 后备方案：如果 tile_types 还没准备好，先生成基础 ID
		for i in range(slots_count): all_ids.append("tile_" + str(i))

	for i in range(slots_count):
		var rect = Rect2(start_x + i * (slot_size + slot_margin), y_pos, slot_size, slot_size)
		slot_rects.append(rect)
		
		# 背景（未选中暗色，选中高亮）
		var bg_color = Color(0.15, 0.15, 0.15, 0.85)
		if i == current_selected:
			bg_color = Color(0.3, 0.3, 0.3, 0.9)
			draw_rect(rect.grow(4), Color.YELLOW, false, 3) # 外框高亮
			
		draw_rect(rect, bg_color, true)
		draw_rect(rect, Color.BLACK, false, 2) # 黑色边框

		# 渲染图标
		if i < all_ids.size():
			var tid = all_ids[i]
			var icon_rect = rect.grow(-10)
			var main_c = tile_types.get_color_by_id(tid)
			var bord_c = tile_types.get_border_by_id(tid)
			
			draw_rect(icon_rect, main_c, true)
			draw_rect(icon_rect, bord_c, false, 2)
			
			# 调试文字（可选：可以显示 ID 缩写）
			# draw_string(ThemeDB.fallback_font, rect.position + Vector2(5, 20), tid.replace("tile_",""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)

func select_slot(index):
	if index < 0 or index >= slots_count: return
	current_selected = index
	
	# 获取对应槽位的 ID 并通知网格
	var all_ids = []
	if tile_types.has_method("get_all_tile_ids"):
		all_ids = tile_types.get_all_tile_ids()
		
	if index < all_ids.size() and tile_grid:
		var selected_id = all_ids[index]
		tile_grid.set_current_tile_type_id(selected_id)
		print("🎒 切换到物品: ", selected_id)
	
	queue_redraw()
