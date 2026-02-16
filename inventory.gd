extends Control

var slot_size = 72
var slot_margin = 6
var hotbar_count = 9
var total_slots = 10
var current_selected = 0
var tile_types = null
var tile_grid = null
var slot_rects = []

func _ready():
	# 必须撑满全屏，否则收不到 GUI 事件
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_PASS 

func setup(tt, tg):
	tile_types = tt
	tile_grid = tg
	queue_redraw()

func _draw():
	if not tile_types: return
	var view_size = get_viewport_rect().size
	var current_slot_size = 72
	var total_w = total_slots * (current_slot_size + slot_margin) + slot_margin
	var total_h = current_slot_size + (slot_margin * 2)

	var start_x = (view_size.x - total_w) / 2
	var bg_y = view_size.y - total_h - 40
	var slot_y = bg_y + slot_margin

	draw_rect(Rect2(start_x, bg_y, total_w, total_h), Color(0, 0, 0, 0.7), true)

	slot_rects.clear()
	var all_ids = tile_types.get_all_tile_ids()

	for i in range(total_slots):
		var rect = Rect2(start_x + slot_margin + i * (current_slot_size + slot_margin), slot_y, current_slot_size, current_slot_size)
		slot_rects.append(rect)
		
		var bg_color = Color(0.15, 0.15, 0.15, 0.9)
		if i < 9 and i == current_selected:
			bg_color = Color(0.35, 0.35, 0.45, 1.0)
			draw_rect(rect.grow(2), Color.GOLD, false, 2)
		
		draw_rect(rect, bg_color, true)
		
		if i == 9: # 更多按钮
			var center = rect.get_center()
			for dot in [-1, 0, 1]:
				draw_circle(center + Vector2(dot * 15, 0), 4, Color.WHITE)
		elif i < all_ids.size():
			var tid = all_ids[i]
			var icon_rect = rect.grow(-12)
			draw_rect(icon_rect, tile_types.get_color_by_id(tid), true)

func _gui_input(event):
	if event is InputEventScreenTouch and event.pressed:
		for i in range(slot_rects.size()):
			if slot_rects[i].has_point(event.position):
				select_slot(i)
				accept_event()
				return

func select_slot(index):
	if index == 9:
		var menu = get_parent().get_node_or_null("InventoryMenu")
		if menu:
			menu.visible = !menu.visible
			if menu.visible: menu.update_menu(tile_types, self)
	elif index < hotbar_count:
		current_selected = index
		var all_ids = tile_types.get_all_tile_ids()
		if index < all_ids.size() and tile_grid:
			tile_grid.set_current_tile_type_id(all_ids[index])
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_WM_SIZE_CHANGED: queue_redraw()
