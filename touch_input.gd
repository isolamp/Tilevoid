extends Node

var tile_grid = null
var character = null
var inventory = null
var joystick_node = null
var menu_node = null
var terminal = null
var player_hud = null
var start_screen = null

var is_active: bool = false
var active_drag_touch_index: int = -1
var drag_mode: int = 0
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)
var last_screen_pos: Vector2 = Vector2.ZERO

const MAX_INTERPOLATION_STEPS = 10
const CHARACTER_INTERACT_RADIUS = 75.0 # 判定区域大小

# 粒子系统专用层
var _particle_layer: CanvasLayer

func set_active(val: bool):
	is_active = val
	if not val: _clear_drag()

func _ready():
	_particle_layer = CanvasLayer.new()
	_particle_layer.layer = 100
	add_child(_particle_layer)

func _process(_delta):
	if not is_active or active_drag_touch_index == -1: return
	
	# 如果是纯点击角色模式（drag_mode 0），不执行滑动放砖
	if drag_mode == 0: return

	var world_pos = get_viewport().get_canvas_transform().affine_inverse() * last_screen_pos
	var grid_pos = tile_grid.world_to_grid(world_pos)

	if grid_pos != last_handled_grid_pos:
		_handle_line_action(grid_pos, last_screen_pos)

func _input(event):
	if not is_active or not tile_grid: return
	
	# 获取引用
	if not player_hud:
		player_hud = get_tree().root.find_child("PlayerHUD", true, false)
	if not terminal:
		terminal = get_tree().root.find_child("Terminal", true, false)
	if not joystick_node:
		joystick_node = get_tree().root.find_child("VirtualJoystick", true, false)
	if not menu_node:
		menu_node = get_tree().root.find_child("InventoryMenu", true, false)
	if not start_screen:
		start_screen = get_tree().root.find_child("StartScreen", true, false)

	# 开场动画拦截
	if start_screen and start_screen.visible:
		return

	# 终端拦截
	if terminal and terminal.visible and terminal.get("_is_input_mode") == true:
		if (terminal as Control).get_global_rect().has_point(event.position):
			return

	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# 统一在这里拦截所有UI元素
		if _is_pos_blocked(event.position, event.index):
			if event is InputEventScreenTouch and not event.pressed:
				if event.index == active_drag_touch_index: _clear_drag()
			return

	# 处理瓷砖放置和删除
	if event is InputEventScreenTouch:
		if event.pressed:
			active_drag_touch_index = event.index
			last_screen_pos = event.position
			
			var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var grid_pos = tile_grid.world_to_grid(world_pos)
			
			# --- 角色判定逻辑 ---
			var is_near_character = false
			if character and character.visible:
				var char_screen_pos = get_viewport().get_canvas_transform() * character.global_position
				if event.position.distance_to(char_screen_pos) < CHARACTER_INTERACT_RADIUS:
					is_near_character = true
					character._toggle_terminal_input_mode()
			
			if is_near_character:
				# 点击角色时，设置 drag_mode 为 0 (无效模式)，防止点击瞬间放砖
				drag_mode = 0 
				last_handled_grid_pos = grid_pos
			else:
				# 正常点击瓷砖逻辑
				var key = "%d,%d" % [grid_pos.x, grid_pos.y]
				var existing_id = ""
				if tile_grid.data_manager:
					existing_id = tile_grid.data_manager.active_tiles.get(key, "")
				
				var current_id = tile_grid.current_tile_type_id
				drag_mode = 2 if (existing_id != "" and existing_id == current_id) else 1
				
				_do_action(grid_pos, event.position, true)
				last_handled_grid_pos = grid_pos
		else:
			if event.index == active_drag_touch_index:
				_clear_drag()

	elif event is InputEventScreenDrag:
		if event.index == active_drag_touch_index:
			# 如果当前是无效模式（点角色开始的滑动），在离开角色区域后恢复模式
			if drag_mode == 0 and character:
				var char_screen_pos = get_viewport().get_canvas_transform() * character.global_position
				if event.position.distance_to(char_screen_pos) >= CHARACTER_INTERACT_RADIUS:
					# 离开角色区域，根据当前格点状态决定是“放”还是“删”
					var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
					var grid_pos = tile_grid.world_to_grid(world_pos)
					var key = "%d,%d" % [grid_pos.x, grid_pos.y]
					var existing_id = tile_grid.data_manager.active_tiles.get(key, "")
					drag_mode = 2 if (existing_id != "" and existing_id == tile_grid.current_tile_type_id) else 1
			
			last_screen_pos = event.position

func _is_pos_blocked(screen_pos: Vector2, touch_idx: int) -> bool:
	# 摇杆拦截
	if not joystick_node:
		joystick_node = get_tree().root.find_child("VirtualJoystick", true, false)
	if joystick_node and joystick_node.is_visible_in_tree():
		if joystick_node.get_global_rect().has_point(screen_pos) or touch_idx == joystick_node.get("touch_index"):
			return true

	# 菜单拦截
	if not menu_node:
		menu_node = get_tree().root.find_child("InventoryMenu", true, false)
	if menu_node and menu_node.is_visible_in_tree():
		if menu_node.get_global_rect().has_point(screen_pos) or touch_idx == menu_node.get("touch_index"):
			return true

	# 物品栏拦截
	if inventory:
		if inventory.get("is_dragging") or inventory.get("inventory_rect").has_point(screen_pos):
			return true

	# HUD拦截 - 和摇杆、物品栏一样的处理方式
	if player_hud and player_hud.visible:
		var hud_panel = player_hud.find_child("HUD_Panel", true, false)
		if hud_panel and hud_panel.get_global_rect().has_point(screen_pos):
			return true

	return false

func _clear_drag():
	active_drag_touch_index = -1
	drag_mode = 0
	last_handled_grid_pos = Vector2i(-999, -999)

func _handle_line_action(current_grid: Vector2i, screen_pos: Vector2):
	if last_handled_grid_pos == Vector2i(-999, -999):
		_do_action(current_grid, screen_pos, true)
	else:
		var start = last_handled_grid_pos
		var end = current_grid
		var dist = max(abs(end.x - start.x), abs(end.y - start.y))
		var steps = min(dist, MAX_INTERPOLATION_STEPS)
		for i in range(1, steps + 1):
			var t = float(i) / steps
			var ix = int(round(lerp(float(start.x), float(end.x), t)))
			var iy = int(round(lerp(float(start.y), float(end.y), t)))
			_do_action(Vector2i(ix, iy), screen_pos, i == steps)
	last_handled_grid_pos = current_grid

func _do_action(grid_pos: Vector2i, screen_pos: Vector2, spawn_visuals: bool):
	if drag_mode == 1:
		tile_grid.activate_tile(grid_pos)
		if spawn_visuals and randf() > 0.7:
			_spawn_juice_burst(screen_pos, Color(1, 1, 1, 0.8), 8)
	elif drag_mode == 2:
		if tile_grid.has_tile_at(grid_pos):
			tile_grid.deactivate_tile(grid_pos, true)
			if spawn_visuals and randf() > 0.7:
				_spawn_juice_burst(screen_pos, Color(1, 1, 1, 0.8), 10)

func _spawn_juice_burst(pos: Vector2, color: Color, count: int):
	for i in range(count):
		var p = ColorRect.new()
		p.color = color
		var size = randf_range(8, 14)
		p.size = Vector2(size, size)
		p.pivot_offset = p.size / 2.0
		p.position = pos - p.pivot_offset
		_particle_layer.add_child(p)

		var angle = randf() * PI * 2
		var speed = randf_range(200, 500)
		var velocity = Vector2(cos(angle), sin(angle)) * speed

		var tween = create_tween()
		tween.set_parallel(true)
		var start_p = p.position
		var duration = 0.5
		tween.tween_method(func(t):
			var cur_p = start_p + velocity * t
			cur_p.y += 0.5 * 1200 * t * t
			p.position = cur_p
		, 0.0, duration, duration)

		tween.tween_property(p, "rotation", randf() * 10, duration)
		tween.tween_property(p, "modulate:a", 0.0, duration).set_delay(0.1)
		tween.tween_property(p, "scale", Vector2.ZERO, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

		tween.set_parallel(false)
		tween.tween_callback(p.queue_free)
