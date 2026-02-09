# touch_input.gd - 修复点击冲突，支持角色气泡检测
extends Node

@export var tile_grid = null
@export var inventory = null
@export var character = null
var zoom_level: float = 1.0
var min_zoom: float = 0.3
var max_zoom: float = 5.0
var grid_offset = Vector2.ZERO
var touch_points = {}
var last_pinch_distance: float = 0.0
var last_pinch_center: Vector2 = Vector2.ZERO
var is_pinching: bool = false
var single_touch_start_pos: Vector2 = Vector2.ZERO
var single_touch_start_time: float = 0.0
var is_single_touch_active: bool = false
var breaking_start_pos: Vector2 = Vector2.ZERO
var is_breaking: bool = false
var last_placed_pos: Vector2i = Vector2i.ZERO
var min_place_distance: float = 0.5

func _ready():
	print("📱 触摸输入处理器初始化 (角色气泡兼容版)")
	reset_view()

func screen_to_world(screen_pos: Vector2) -> Vector2:
	if not is_inside_tree(): return screen_pos
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos

func reset_view():
	zoom_level = 1.0
	var viewport_size = get_viewport().size
	grid_offset = viewport_size / 2.0
	grid_offset.x = floor(grid_offset.x)
	grid_offset.y = floor(grid_offset.y)
	update_tile_grid_view()

func update_tile_grid_view():
	if tile_grid:
		tile_grid.apply_view_settings(grid_offset, zoom_level)
	if character:
		character.call_deferred("update_position_from_grid")

# 新增：检测点击是否命中角色
func is_hitting_character(screen_pos: Vector2) -> bool:
	if not character or not character.sprite: return false
	var world_pos = screen_to_world(screen_pos)
	# 将世界坐标转换为角色的本地坐标
	var local_pos = character.to_local(world_pos)
	# 根据 Sprite 的 Rect 进行碰撞检测
	var s_size = character.sprite.get_rect().size * character.sprite.scale
	var rect = Rect2(-s_size/2, s_size)
	return rect.has_point(local_pos)

func handle_single_tap(screen_pos: Vector2):
	# 优先判定气泡逻辑
	if is_hitting_character(screen_pos):
		if character.has_method("_toggle_bubble"):
			character._toggle_bubble()
			return # 拦截，不再处理地块

	if not tile_grid: return

	var world_pos = screen_to_world(screen_pos)
	var grid_pos = tile_grid.world_to_grid(world_pos)

	if tile_grid.has_tile_at(grid_pos):
		tile_grid.start_breaking(grid_pos)
		breaking_start_pos = screen_pos
		is_breaking = true
	else:
		tile_grid.activate_tile(grid_pos)
		last_placed_pos = grid_pos

func handle_single_drag(screen_pos: Vector2):
	if not tile_grid or is_breaking: return
	
	# 如果正在打字，不处理拖动放置
	if character and character.get("is_typing"): return

	var world_pos = screen_to_world(screen_pos)
	var grid_pos = tile_grid.world_to_grid(world_pos)
	if tile_grid.has_tile_at(grid_pos): return

	var distance = Vector2(grid_pos - last_placed_pos).length()
	if distance >= min_place_distance:
		tile_grid.activate_tile(grid_pos)
		last_placed_pos = grid_pos

func check_breaking_cancel(screen_pos: Vector2):
	if not is_breaking or not tile_grid: return
	var move_distance = screen_pos.distance_to(breaking_start_pos)
	var tile_size = tile_grid.get_scaled_tile_size()
	if move_distance > tile_size * 0.3:
		tile_grid.reset_breaking()
		is_breaking = false

func is_in_joystick_area(screen_pos: Vector2) -> bool:
	var viewport = get_viewport()
	if not viewport: return false
	var viewport_size = viewport.size
	var joystick_size = 360
	var detection_radius = 216
	var joystick_pos = Vector2(50, viewport_size.y - joystick_size - 50)
	var joystick_center = joystick_pos + Vector2(joystick_size * 0.5, joystick_size * 0.5)
	return screen_pos.distance_to(joystick_center) <= detection_radius

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if is_in_joystick_area(event.position): return
			
			touch_points[event.index] = event.position

			if touch_points.size() == 1 and event.index == 0:
				if inventory and inventory.visible:
					var slot_index = inventory.get_slot_at_position(event.position)
					if slot_index >= 0:
						inventory.select_slot(slot_index)
						return

				# 优先检测角色，如果是点击角色，则不进入“地块破坏”模式
				if is_hitting_character(event.position):
					single_touch_start_pos = event.position
					single_touch_start_time = Time.get_ticks_msec()
					is_single_touch_active = true
					is_breaking = false # 确保不触发破坏瓷砖
					return

				single_touch_start_pos = event.position
				single_touch_start_time = Time.get_ticks_msec()
				is_single_touch_active = true

				if tile_grid:
					var world_pos = screen_to_world(event.position)
					var grid_pos = tile_grid.world_to_grid(world_pos)
					last_placed_pos = grid_pos
					if tile_grid.has_tile_at(grid_pos):
						tile_grid.start_breaking(grid_pos)
						breaking_start_pos = event.position
						is_breaking = true

			if touch_points.size() == 2:
				is_single_touch_active = false
				if is_breaking:
					tile_grid.reset_breaking()
					is_breaking = false
				var keys = touch_points.keys()
				var pos1 = touch_points[keys[0]]
				var pos2 = touch_points[keys[1]]
				last_pinch_distance = pos1.distance_to(pos2)
				last_pinch_center = (pos1 + pos2) / 2.0
				is_pinching = true
		else:
			if touch_points.has(event.index):
				touch_points.erase(event.index)
			if is_in_joystick_area(event.position): return
			if event.index == 0 and touch_points.size() == 0 and is_single_touch_active:
				var current_time = Time.get_ticks_msec()
				var time_diff = current_time - single_touch_start_time
				var pos_diff = event.position.distance_to(single_touch_start_pos)
				if time_diff < 300 and pos_diff < 20:
					handle_single_tap(event.position)
				is_single_touch_active = false
				is_breaking = false
			if touch_points.size() < 2:
				is_pinching = false

	elif event is InputEventScreenDrag:
		if is_in_joystick_area(event.position): return
		if touch_points.has(event.index):
			touch_points[event.index] = event.position
			if touch_points.size() == 2 and is_pinching:
				var keys = touch_points.keys()
				var current_distance = touch_points[keys[0]].distance_to(touch_points[keys[1]])
				if last_pinch_distance > 0:
					var scale_factor = current_distance / last_pinch_distance
					zoom_level = clamp(zoom_level * scale_factor, min_zoom, max_zoom)
					last_pinch_distance = current_distance
					update_tile_grid_view()
			elif touch_points.size() == 1 and event.index == 0 and is_single_touch_active:
				# 如果点击的是角色，拖动时不进行地块放置
				if is_hitting_character(single_touch_start_pos): return
				if is_breaking:
					check_breaking_cancel(event.position)
				else:
					handle_single_drag(event.position)

func _on_window_resized():
	reset_view()
