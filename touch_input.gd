# touch_input.gd - 修正：适配长文本模式下的视觉位置检测
extends Node

@export var tile_grid = null
@export var inventory = null
@export var character = null

var is_active: bool = false
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)
var drag_mode: int = 0 

func set_active(val: bool):
	is_active = val
	if val and tile_grid:
		var v_size = get_viewport().get_visible_rect().size
		tile_grid.apply_view_settings(v_size / 2.0, 5.0)

func _unhandled_input(event):
	if not is_active or not tile_grid: return

	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_in_joystick(event.position): return
			
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			
			# 角色检测逻辑
			if character and character.visible:
				var is_character_clicked = false
				
				# 检查1：长文本模式下的视觉位置检测（此时角色在右下角）
				if character.bubble_instance and character.bubble_instance.visible and character.bubble_instance.get_is_long_mode():
					# character.sprite.global_position 是其实际视觉位置
					if world_pos.distance_to(character.sprite.global_position) < 80: # 给予一定容错半径
						is_character_clicked = true
				
				# 检查2：普通模式下的网格坐标检测
				elif grid_pos == character.current_grid_pos:
					is_character_clicked = true
				
				if is_character_clicked:
					character._toggle_bubble()
					get_viewport().set_input_as_handled()
					return

			drag_mode = 2 if tile_grid.has_tile_at(grid_pos) else 1
			_do_action(grid_pos)
		else:
			drag_mode = 0
			last_handled_grid_pos = Vector2i(-999, -999)

	elif event is InputEventScreenDrag:
		if drag_mode == 0 or _is_in_joystick(event.position): return
		var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
		var grid_pos = tile_grid.world_to_grid(world_pos)
		
		# 拖拽时避开逻辑网格和物理视觉位置
		if character and character.visible:
			if grid_pos == character.current_grid_pos: return
			if character.bubble_instance and character.bubble_instance.visible and character.bubble_instance.get_is_long_mode():
				if world_pos.distance_to(character.sprite.global_position) < 80: return
			
		if grid_pos != last_handled_grid_pos:
			_do_action(grid_pos)

func _do_action(grid_pos: Vector2i):
	if drag_mode == 1:
		if not tile_grid.has_tile_at(grid_pos): tile_grid.activate_tile(grid_pos)
	elif drag_mode == 2:
		if tile_grid.has_tile_at(grid_pos): tile_grid.deactivate_tile(grid_pos, true)
	last_handled_grid_pos = grid_pos

func _is_in_joystick(pos: Vector2) -> bool:
	var v_size = get_viewport().get_visible_rect().size
	return pos.distance_to(Vector2(50 + 180, v_size.y - 360 - 50 + 180)) <= 220
