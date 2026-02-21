extends Node

var tile_grid = null
var character = null
var inventory = null
var joystick_node = null
var menu_node = null

var is_active: bool = false
var active_drag_touch_index: int = -1
var drag_mode: int = 0 
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)

func set_active(val: bool):
	is_active = val

func _input(event):
	if not is_active or not tile_grid: return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return

	# 1. 摇杆拦截
	if not joystick_node:
		joystick_node = get_tree().root.find_child("VirtualJoystick", true, false)
	if joystick_node and joystick_node.is_visible_in_tree():
		if joystick_node.get_global_rect().has_point(event.position) or event.index == joystick_node.get("touch_index"):
			return

	# 2. 菜单拦截
	if not menu_node:
		menu_node = get_tree().root.find_child("InventoryMenu", true, false)
	
	if menu_node and menu_node.is_visible_in_tree():
		var is_menu_touch = menu_node.get_global_rect().has_point(event.position)
		var is_menu_finger = (event.index == menu_node.get("touch_index"))
		
		# 拦截判定：
		# 如果点在菜单里，或者正在操作菜单，拦截。
		# 此外，如果用户点在外面（为了关闭菜单），这一帧也要拦截，防止关闭菜单的同时在地上放了个砖。
		if is_menu_touch or is_menu_finger or (event is InputEventScreenTouch and event.pressed):
			return

	# 3. 物品栏拦截
	if inventory:
		if inventory.get("is_dragging") or inventory.get("inventory_rect").has_point(event.position):
			return

	# --- 瓷砖逻辑 ---
	if event is InputEventScreenTouch:
		if event.pressed:
			active_drag_touch_index = event.index
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			
			if character and character.visible and grid_pos == character.current_grid_pos:
				character._toggle_bubble_input_mode()
				active_drag_touch_index = -1
				return
			
			var key = "%d,%d" % [grid_pos.x, grid_pos.y]
			var existing_id = ""
			if tile_grid.data_manager:
				existing_id = tile_grid.data_manager.active_tiles.get(key, "")
			
			var current_id = tile_grid.current_tile_type_id
			drag_mode = 2 if (existing_id != "" and existing_id == current_id) else 1
			_do_action(grid_pos, event.position)
		else:
			if event.index == active_drag_touch_index:
				_clear_drag()
	
	elif event is InputEventScreenDrag:
		if event.index == active_drag_touch_index and drag_mode != 0:
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			if grid_pos != last_handled_grid_pos:
				_do_action(grid_pos, event.position)

func _clear_drag():
	active_drag_touch_index = -1
	drag_mode = 0
	last_handled_grid_pos = Vector2i(-999, -999)

func _do_action(grid_pos: Vector2i, screen_pos: Vector2):
	if drag_mode == 1:
		tile_grid.activate_tile(grid_pos)
		if inventory: inventory.spawn_pixel_burst(screen_pos, 4, 0.7)
	elif drag_mode == 2:
		if tile_grid.has_tile_at(grid_pos):
			tile_grid.deactivate_tile(grid_pos, true)
			if inventory: inventory.spawn_pixel_burst(screen_pos, 8, 1.2)
	last_handled_grid_pos = grid_pos
