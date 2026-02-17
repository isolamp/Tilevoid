extends Node

@export var tile_grid = null
@export var character = null
@export var inventory = null

var is_active: bool = false
var drag_mode: int = 0
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)

func set_active(val: bool):
	is_active = val

func _unhandled_input(event):
	if not is_active or not tile_grid: return

	# 1. 核心拦截：终端输入模式下，禁止任何地图操作
	if character and is_instance_valid(character.bubble_instance):
		if character.bubble_instance._is_input_mode:
			return

	if event is InputEventScreenTouch:
		if event.pressed:
			var v_size = get_viewport().get_visible_rect().size
			# 避开左下角摇杆区
			if event.position.distance_to(Vector2(230, v_size.y - 230)) <= 220: return

			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)

			# 2. 点击角色触发终端：仅在未处于输入模式时响应
			if character and character.visible and grid_pos == character.current_grid_pos:
				# 只有当终端还没打开时，才去执行打开逻辑
				if not character.bubble_instance._is_input_mode:
					character._toggle_bubble_input_mode()
				return

			# 3. 正常的地图拖拽逻辑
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
