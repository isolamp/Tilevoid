extends Node

# 移除强类型限制，防止 main.gd 赋值报错
var tile_grid = null
var character = null
var inventory = null

var is_active: bool = false
var drag_mode: int = 0
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)

func set_active(val: bool):
	is_active = val

func _unhandled_input(event):
	if not is_active or not tile_grid: return

	var is_touch = event is InputEventScreenTouch or event is InputEventScreenDrag
	if not is_touch: return

	# 检查终端拦截
	var bubble = character.bubble_instance if character else null
	if bubble and bubble._is_input_mode:
		if event.position.x >= bubble.position.x:
			return

	if event is InputEventScreenTouch:
		if event.pressed:
			var v_size = get_viewport().get_visible_rect().size
			# 摇杆区屏蔽
			if event.position.distance_to(Vector2(230, v_size.y - 230)) <= 220: return

			# 使用 CanvasTransform 转换获取正确的世界坐标
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)

			# 点击角色自身触发终端
			if character and character.visible and grid_pos == character.current_grid_pos:
				if not bubble._is_input_mode:
					character._toggle_bubble_input_mode()
				return

			drag_mode = 2 if tile_grid.has_tile_at(grid_pos) else 1
			_do_action(grid_pos)
		else:
			drag_mode = 0

	elif event is InputEventScreenDrag:
		if drag_mode == 0: return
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
