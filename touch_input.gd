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
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return

	var v_size = get_viewport().get_visible_rect().size
	var joystick_forbidden_rect = Rect2(0, v_size.y - 500, 500, 500)

	if event is InputEventScreenTouch:
		if event.pressed:
			if joystick_forbidden_rect.has_point(event.position) and active_drag_touch_index == -1:
				return
			
			if active_drag_touch_index == -1:
				active_drag_touch_index = event.index
				var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
				var grid_pos = tile_grid.world_to_grid(world_pos)
				
				# 核心修改：点击角色位置触发切换（无论当前气泡状态如何）
				if character and character.visible and grid_pos == character.current_grid_pos:
					character._toggle_bubble_input_mode()
					active_drag_touch_index = -1
					return
				
				# 如果气泡正在输入模式，拦截瓷砖放置
				if character and character.bubble_instance and character.bubble_instance.get("_is_input_mode"):
					active_drag_touch_index = -1
					return

				drag_mode = 2 if tile_grid.has_tile_at(grid_pos) else 1
				_do_action(grid_pos)
		else:
			if event.index == active_drag_touch_index:
				active_drag_touch_index = -1
				drag_mode = 0

	elif event is InputEventScreenDrag:
		if event.index == active_drag_touch_index and drag_mode != 0:
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			if grid_pos != last_handled_grid_pos:
				_do_action(grid_pos)

func _do_action(grid_pos: Vector2i):
	if drag_mode == 1:
		tile_grid.activate_tile(grid_pos)
	elif drag_mode == 2:
		tile_grid.deactivate_tile(grid_pos, true)
	last_handled_grid_pos = grid_pos
