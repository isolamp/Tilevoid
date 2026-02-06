extends Node2D

var slot_size = 72
var slot_margin = 6  # 稍微收紧间距
var hotbar_count = 9
var total_slots = 10
var current_selected = 0
var tile_types = null
var tile_grid = null

var slot_rects = []

func setup(tt, tg):
	tile_types = tt
	tile_grid = tg
	queue_redraw()

func get_slot_at_position(screen_pos: Vector2) -> int:
	var local_pos = to_local(screen_pos)
	for i in range(slot_rects.size()):
		if slot_rects[i].has_point(local_pos):
			return i
	return -1

func _draw():
	if not tile_types: return

	var view_size = get_viewport_rect().size
	
	# --- 响应式尺寸计算 ---
	# 如果窗口太窄，自动缩小卡槽（最小不低于 48）
	var ideal_width = total_slots * (72 + slot_margin) + slot_margin
	var current_slot_size = 72
	if ideal_width > view_size.x * 0.95:
		current_slot_size = clamp((view_size.x * 0.95 - (total_slots + 1) * slot_margin) / total_slots, 48, 72)
	
	var total_w = total_slots * (current_slot_size + slot_margin) + slot_margin
	var total_h = current_slot_size + (slot_margin * 2)
	
	# --- 安全定位 ---
	# 居中对齐
	var start_x = (view_size.x - total_w) / 2
	# 底部留出 40 像素左右的安全区（避开手势栏），加上总高度，反推 y_pos
	var safe_margin_bottom = 40 
	var bg_y = view_size.y - total_h - safe_margin_bottom
	var slot_y = bg_y + slot_margin

	# 绘制紧凑底板
	var bg_rect = Rect2(start_x, bg_y, total_w, total_h)
	draw_rect(bg_rect, Color(0, 0, 0, 0.7), true) 
	draw_rect(bg_rect, Color(1, 1, 1, 0.2), false, 1.5)

	slot_rects.clear()

	var all_ids = []
	if tile_types.has_method("get_all_tile_ids"):
		all_ids = tile_types.get_all_tile_ids()

	for i in range(total_slots):
		var rect = Rect2(start_x + slot_margin + i * (current_slot_size + slot_margin), slot_y, current_slot_size, current_slot_size)
		slot_rects.append(rect)

		var is_more_btn = (i == 9)
		var bg_color = Color(0.15, 0.15, 0.15, 0.9)
		
		if not is_more_btn and i == current_selected:
			bg_color = Color(0.35, 0.35, 0.45, 1.0)
			draw_rect(rect.grow(2), Color.GOLD, false, 2) 
		
		draw_rect(rect, bg_color, true)
		draw_rect(rect, Color(1, 1, 1, 0.05), false, 1)

		if is_more_btn:
			var center = rect.get_center()
			var dot_size = current_slot_size * 0.08
			var dot_spacing = current_slot_size * 0.2
			for dot in [-1, 0, 1]:
				draw_circle(center + Vector2(dot * dot_spacing, 0), dot_size, Color.WHITE)
		else:
			if i < all_ids.size():
				var tid = all_ids[i]
				var icon_rect = rect.grow(-current_slot_size * 0.15)
				draw_rect(icon_rect, tile_types.get_color_by_id(tid), true)
				draw_rect(icon_rect, tile_types.get_border_by_id(tid), false, 2)

func select_slot(index):
	if index == 9:
		var menu = get_parent().get_node_or_null("InventoryMenu")
		if menu:
			menu.visible = !menu.visible
			if menu.visible:
				menu.update_menu(tile_types, self)
		return

	if index >= 0 and index < hotbar_count:
		current_selected = index
		var all_ids = []
		if tile_types.has_method("get_all_tile_ids"):
			all_ids = tile_types.get_all_tile_ids()
		if index < all_ids.size() and tile_grid:
			tile_grid.set_current_tile_type_id(all_ids[index])
	
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		queue_redraw()
