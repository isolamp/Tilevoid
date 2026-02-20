extends Node

var tile_grid = null
var character = null
var inventory = null

var is_active: bool = false
var active_drag_touch_index: int = -1
var drag_mode: int = 0 
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)

func set_active(val: bool):
	is_active = val

func _input(event):
	if not is_active or not tile_grid: return
	if inventory and inventory.get("is_dragging"): return

	if event is InputEventScreenTouch:
		if event.pressed:
			var v_size = get_viewport().get_visible_rect().size
			if Rect2(0, v_size.y - 500, 500, 500).has_point(event.position): return
			if inventory and inventory.get("inventory_rect").has_point(event.position): return
			var menu = get_parent().get_node_or_null("InventoryMenu")
			if menu and menu.visible: return

			active_drag_touch_index = event.index
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			
			if character and character.visible and grid_pos == character.current_grid_pos:
				character._toggle_bubble_input_mode()
				active_drag_touch_index = -1
				return
			
			# 模式1: 放置/覆盖; 模式2: 擦除 (Shift点击)
			drag_mode = 2 if tile_grid.has_tile_at(grid_pos) and Input.is_key_pressed(KEY_SHIFT) else 1 
			_do_action(grid_pos, event.position)
		else:
			if event.index == active_drag_touch_index:
				active_drag_touch_index = -1
				drag_mode = 0
	
	elif event is InputEventScreenDrag:
		if event.index == active_drag_touch_index and drag_mode != 0:
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			if grid_pos != last_handled_grid_pos:
				_do_action(grid_pos, event.position)

func _do_action(grid_pos: Vector2i, screen_pos: Vector2):
	if drag_mode == 1:
		# 即使原本有瓷砖，只要类型不同也会进入这里覆盖
		tile_grid.activate_tile(grid_pos)
		if inventory:
			inventory.spawn_pixel_burst(screen_pos, 4, 0.7)
	elif drag_mode == 2:
		if tile_grid.has_tile_at(grid_pos):
			tile_grid.deactivate_tile(grid_pos, true)
			if inventory:
				inventory.spawn_pixel_burst(screen_pos, 8, 1.2)
	
	last_handled_grid_pos = grid_pos
