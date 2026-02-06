# touch_input.gd - 修复相机偏移后的坐标转换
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
	print("📱 触摸输入处理器初始化 (相机兼容版)")
	reset_view()

# 新增辅助函数：将触摸坐标转换为世界坐标（考虑相机影响）
func screen_to_world(screen_pos: Vector2) -> Vector2:
	if not is_inside_tree(): return screen_pos
	# 核心修复：使用画布变换的反矩阵来获取真实的世界位置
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

func handle_single_tap(screen_pos: Vector2):
	if not tile_grid:
		return

	# 修复点：转换为世界坐标再计算网格
	var world_pos = screen_to_world(screen_pos)
	var grid_pos = tile_grid.world_to_grid(world_pos)

	if tile_grid.has_tile_at(grid_pos):
		tile_grid.start_breaking(grid_pos)
		breaking_start_pos = screen_pos
		is_breaking = true
		print("🔨 开始破坏瓷砖")
	else:
		tile_grid.activate_tile(grid_pos)
		last_placed_pos = grid_pos
		print("🧱 放置瓷砖")

func handle_single_drag(screen_pos: Vector2):
	if not tile_grid or is_breaking:
		return

	# 修复点：转换为世界坐标再计算网格
	var world_pos = screen_to_world(screen_pos)
	var grid_pos = tile_grid.world_to_grid(world_pos)

	if tile_grid.has_tile_at(grid_pos):
		return

	var distance = Vector2(grid_pos - last_placed_pos).length()
	if distance >= min_place_distance:
		tile_grid.activate_tile(grid_pos)
		last_placed_pos = grid_pos
		print("🧱 滑动连续放置")

func check_breaking_cancel(screen_pos: Vector2):
	if not is_breaking or not tile_grid:
		return

	var move_distance = screen_pos.distance_to(breaking_start_pos)
	var tile_size = tile_grid.get_scaled_tile_size()

	if move_distance > tile_size * 0.3:
		tile_grid.reset_breaking()
		is_breaking = false
		print("❌ 取消破坏（移动太远）")

func is_in_joystick_area(screen_pos: Vector2) -> bool:
	var viewport = get_viewport()
	if not viewport:
		return false

	var viewport_size = viewport.size
	var joystick_size = 360
	var detection_radius = 216
	var joystick_pos = Vector2(50, viewport_size.y - joystick_size - 50)
	var joystick_center = joystick_pos + Vector2(joystick_size * 0.5, joystick_size * 0.5)

	var distance = screen_pos.distance_to(joystick_center)
	return distance <= detection_radius

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if is_in_joystick_area(event.position):
				return

			touch_points[event.index] = event.position

			if touch_points.size() == 1 and event.index == 0:
				if inventory and inventory.visible:
					var slot_index = inventory.get_slot_at_position(event.position)
					if slot_index >= 0:
						inventory.select_slot(slot_index)
						return

				single_touch_start_pos = event.position
				single_touch_start_time = Time.get_ticks_msec()
				is_single_touch_active = true

				# 修复点：初次按下时也使用转换后的世界坐标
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

			if is_in_joystick_area(event.position):
				return

			if event.index == 0 and touch_points.size() == 0 and is_single_touch_active:
				var current_time = Time.get_ticks_msec()
				var time_diff = current_time - single_touch_start_time
				var pos_diff = event.position.distance_to(single_touch_start_pos)

				if time_diff < 300 and pos_diff < 20:
					if is_breaking:
						if tile_grid and tile_grid.is_breaking and tile_grid.breaking_timer < tile_grid.tile_breaking_time:
							tile_grid.reset_breaking()
					else:
						handle_single_tap(event.position)

				is_single_touch_active = false
				is_breaking = false

			if touch_points.size() < 2:
				is_pinching = false

	elif event is InputEventScreenDrag:
		if is_in_joystick_area(event.position):
			return

		if touch_points.has(event.index):
			touch_points[event.index] = event.position

			if touch_points.size() == 2 and is_pinching:
				var keys = touch_points.keys()
				var pos1 = touch_points[keys[0]]
				var pos2 = touch_points[keys[1]]

				var current_distance = pos1.distance_to(pos2)
				var current_center = (pos1 + pos2) / 2.0

				if last_pinch_distance > 0:
					var scale_factor = current_distance / last_pinch_distance
					zoom_level = clamp(zoom_level * scale_factor, min_zoom, max_zoom)
					
					# 视角移动不需要转换，直接操作 offset
					var center_offset = current_center - last_pinch_center
					grid_offset += center_offset

					last_pinch_distance = current_distance
					last_pinch_center = current_center
					update_tile_grid_view()

			elif touch_points.size() == 1 and event.index == 0 and is_single_touch_active:
				if is_breaking:
					check_breaking_cancel(event.position)
				else:
					handle_single_drag(event.position)

func _on_window_resized():
	reset_view()
