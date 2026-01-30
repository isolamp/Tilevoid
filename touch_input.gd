# touch_input.gd - 清晰版：单指=瓷砖操作，双指=视角操作

extends Node

@export var tile_grid = null
@export var inventory = null
@export var character = null

# 视图参数
var zoom_level: float = 1.0
var min_zoom: float = 0.3
var max_zoom: float = 5.0
var grid_offset = Vector2.ZERO

# 触摸状态
var touch_points = {}
var last_pinch_distance: float = 0.0
var last_pinch_center: Vector2 = Vector2.ZERO
var is_pinching: bool = false

# 单指状态
var single_touch_start_pos: Vector2 = Vector2.ZERO
var single_touch_start_time: float = 0.0
var single_touch_moved: bool = false
var breaking_start_pos: Vector2 = Vector2.ZERO
var is_breaking: bool = false
var last_placed_pos: Vector2i = Vector2i.ZERO

func _ready():
	print("📱 清晰版触摸输入初始化")
	reset_view()

func reset_view():
	zoom_level = 1.0
	var viewport_size = get_viewport().size
	grid_offset = viewport_size / 2.0
	grid_offset.x = floor(grid_offset.x)
	grid_offset.y = floor(grid_offset.y)
	update_tile_grid_view()

func update_tile_grid_view():
	if tile_grid and tile_grid.has_method("apply_view_settings"):
		tile_grid.apply_view_settings(grid_offset, zoom_level)

func handle_single_tap(world_pos: Vector2):
	if not tile_grid:
		return
	
	var grid_pos = tile_grid.world_to_grid(world_pos)
	
	if tile_grid.has_tile_at(grid_pos):
		tile_grid.start_breaking(grid_pos)
		breaking_start_pos = world_pos
		is_breaking = true
		print("🔨 开始破坏瓷砖")
	else:
		tile_grid.activate_tile(grid_pos)
		last_placed_pos = grid_pos
		print("🧱 放置瓷砖")

func handle_single_drag(world_pos: Vector2):
	if not tile_grid or is_breaking:
		return
	
	var grid_pos = tile_grid.world_to_grid(world_pos)
	
	if tile_grid.has_tile_at(grid_pos):
		return
	
	# 简单连续放置，不加距离限制
	tile_grid.activate_tile(grid_pos)
	last_placed_pos = grid_pos

func check_breaking_cancel(world_pos: Vector2):
	if not is_breaking or not tile_grid:
		return
	
	var move_distance = world_pos.distance_to(breaking_start_pos)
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
	# 处理触摸事件
	if event is InputEventScreenTouch:
		if event.pressed:
			# 先检查是否在摇杆区域内
			if is_in_joystick_area(event.position):
				return
			
			touch_points[event.index] = event.position
			
			# 双指按下：进入双指模式
			if touch_points.size() == 2:
				is_pinching = true
				
				# 取消单指破坏状态
				if is_breaking:
					tile_grid.reset_breaking()
					is_breaking = false
				
				# 记录初始双指信息
				var keys = touch_points.keys()
				var pos1 = touch_points[keys[0]]
				var pos2 = touch_points[keys[1]]
				last_pinch_distance = pos1.distance_to(pos2)
				last_pinch_center = (pos1 + pos2) / 2.0
				
			# 单指按下（并且不是双指模式下）
			elif touch_points.size() == 1 and event.index == 0 and not is_pinching:
				# 检查是否点击物品栏
				if inventory and inventory.visible:
					var slot_index = inventory.get_slot_at_position(event.position)
					if slot_index >= 0:
						inventory.select_slot(slot_index)
						return
				
				single_touch_start_pos = event.position
				single_touch_start_time = Time.get_ticks_msec()
				single_touch_moved = false
				
				if tile_grid:
					var grid_pos = tile_grid.world_to_grid(event.position)
					last_placed_pos = grid_pos
					
					# 检查是否点击在瓷砖上（破坏）
					if tile_grid.has_tile_at(grid_pos):
						tile_grid.start_breaking(grid_pos)
						breaking_start_pos = event.position
						is_breaking = true
					else:
						# 点击空白处立即放置
						tile_grid.activate_tile(grid_pos)
						print("🧱 点击放置瓷砖")
		else:
			# 手指抬起
			if touch_points.has(event.index):
				touch_points.erase(event.index)
			
			# 双指抬起
			if touch_points.size() < 2:
				is_pinching = false
			
			# 单指抬起（并且不是双指模式下）
			if event.index == 0 and not is_pinching:
				if is_in_joystick_area(event.position):
					return
				
				var current_time = Time.get_ticks_msec()
				var time_diff = current_time - single_touch_start_time
				var pos_diff = event.position.distance_to(single_touch_start_pos)
				
				# 短按且未移动：检查破坏取消
				if time_diff < 300 and pos_diff < 20 and is_breaking:
					tile_grid.reset_breaking()
					print("❌ 取消破坏（点击释放）")
				
				is_breaking = false
				single_touch_moved = false
	
	elif event is InputEventScreenDrag:
		# 摇杆区域内不处理
		if is_in_joystick_area(event.position):
			return
		
		if touch_points.has(event.index):
			touch_points[event.index] = event.position
			
			# 双指操作：缩放和移动视角
			if touch_points.size() == 2 and is_pinching:
				var keys = touch_points.keys()
				var pos1 = touch_points[keys[0]]
				var pos2 = touch_points[keys[1]]
				
				var current_distance = pos1.distance_to(pos2)
				var current_center = (pos1 + pos2) / 2.0
				
				if last_pinch_distance > 0:
					# 计算缩放因子
					var scale_factor = current_distance / last_pinch_distance
					zoom_level = clamp(zoom_level * scale_factor, min_zoom, max_zoom)
					
					# 计算视角移动
					var center_offset = current_center - last_pinch_center
					grid_offset += center_offset
					
					last_pinch_distance = current_distance
					last_pinch_center = current_center
					
					update_tile_grid_view()
			
			# 单指操作：滑动放置或检查破坏
			elif touch_points.size() == 1 and event.index == 0 and not is_pinching:
				if is_breaking:
					check_breaking_cancel(event.position)
				else:
					handle_single_drag(event.position)
					single_touch_moved = true

func _on_window_resized():
	reset_view()
