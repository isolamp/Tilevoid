extends Control

var slot_size = 84
var hotbar_count = 9
var total_slots = 10
var current_selected = 0
var tile_types = null
var tile_grid = null
var slot_rects = []

var is_dragging = false
var drag_from_slot = -1
var drag_pos = Vector2.ZERO
var inventory_rect = Rect2()
var interaction_origin_in_ui = false

# --- 长按与移动逻辑 ---
var press_time = 0.0
const LONG_PRESS_THRESHOLD = 0.25 # 长按阈值（秒）
var is_moving_inventory = false
var inventory_offset = Vector2.ZERO # 用于存储拖拽带来的偏移量

# --- 动画与光晕配置 ---
var particles = []
const PARTICLE_LIFETIME = 0.5
var slot_flash_intensities = []
const GLOW_LAYERS = 3
const GLOW_MAX_MARGIN = 12.0
const BASE_GLOW_ALPHA = 0.25

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in range(total_slots):
		slot_flash_intensities.append(0.0)

func setup(tt, tg):
	tile_types = tt
	tile_grid = tg
	queue_redraw()

func _process(delta):
	var redraw_needed = false

	if interaction_origin_in_ui and drag_from_slot == 9 and not is_moving_inventory:
		press_time += delta
		if press_time > LONG_PRESS_THRESHOLD:
			is_moving_inventory = true
			redraw_needed = true

	for i in range(slot_flash_intensities.size()):
		if slot_flash_intensities[i] > 0:
			slot_flash_intensities[i] = move_toward(slot_flash_intensities[i], 0.0, delta * 5.0)
			redraw_needed = true

	var i = particles.size() - 1
	while i >= 0:
		var p = particles[i]
		p.life -= delta
		if p.life <= 0:
			particles.remove_at(i)
		else:
			p.pos += p.vel * delta
			p.vel.y += 1200 * delta
			p.rot += 10 * delta
		i -= 1
		redraw_needed = true

	if redraw_needed or is_dragging or is_moving_inventory:
		queue_redraw()

func spawn_pixel_burst(pos: Vector2, count: int = 3, size_mult: float = 1.0, is_extreme: bool = false):
	for i in range(count):
		var angle = randf() * PI * 2
		var speed = randf_range(300, 600) if is_extreme else randf_range(150, 400)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"life": PARTICLE_LIFETIME,
			"size": randf_range(6, 12) * size_mult,
			"rot": randf() * PI
		})

func _input(event):
	if not tile_types: return

	if event is InputEventScreenTouch:
		if event.pressed:
			if inventory_rect.has_point(event.position):
				interaction_origin_in_ui = true
				press_time = 0.0
				_check_slot_interaction(event.position, true)
			else:
				interaction_origin_in_ui = false
		else:
			# 抬起逻辑
			if drag_from_slot == 9 and not is_moving_inventory and press_time < LONG_PRESS_THRESHOLD:
				toggle_inventory_menu()

			if is_dragging:
				_handle_drop(event.position)

			is_dragging = false
			is_moving_inventory = false
			drag_from_slot = -1
			interaction_origin_in_ui = false
			press_time = 0.0
			queue_redraw()

	elif event is InputEventScreenDrag:
		drag_pos = event.position
		if not interaction_origin_in_ui: return

		if is_moving_inventory:
			# 整体移动并增加边界检测，防止飞出屏幕
			inventory_offset += event.relative
			var view_size = get_viewport_rect().size
			var total_w = total_slots * slot_size
			var base_x = (view_size.x - total_w) / 2
			# 底部边距改为窗口高度的6% (原为12%)
			var base_y = view_size.y - slot_size - (view_size.y * 0.06)

			# 限制偏移量，保证整个矩形在屏幕内 (留出一点边距)
			inventory_offset.x = clamp(inventory_offset.x, -base_x + 10, view_size.x - base_x - total_w - 10)
			inventory_offset.y = clamp(inventory_offset.y, -base_y + 10, view_size.y - base_y - slot_size - 10)

			queue_redraw()
			return

		if inventory_rect.has_point(event.position):
			var local_x = event.position.x - inventory_rect.position.x
			var idx = int(floor(local_x / slot_size))
			idx = int(clamp(idx, 0, hotbar_count - 1))

			if not is_dragging and drag_from_slot != 9:
				if idx != current_selected:
					select_slot(idx)
					trigger_slot_feedback(idx, false)
			elif is_dragging and drag_from_slot != 9:
				if idx != current_selected:
					select_slot(idx)
					drag_from_slot = idx
					trigger_slot_feedback(idx, false)

			if is_dragging:
				queue_redraw()

func _draw():
	if not tile_types: return
	var view_size = get_viewport_rect().size
	slot_size = clamp(view_size.x / 13.0, 80, 100)
	var p_size = 4
	var total_w = total_slots * slot_size

	var base_start_x = (view_size.x - total_w) / 2
	# 底部边距改为窗口高度的6% (原为12%)
	var bottom_margin = view_size.y * 0.06
	var base_slot_y = view_size.y - slot_size - bottom_margin
	var current_inventory_pos = Vector2(base_start_x, base_slot_y) + inventory_offset
	inventory_rect = Rect2(current_inventory_pos, Vector2(total_w, slot_size))

	_draw_inventory_glow(inventory_rect.grow(p_size))
	draw_rect(inventory_rect.grow(p_size), Color.BLACK, true)

	slot_rects.clear()
	var all_ids = tile_types.get_all_tile_ids()

	for i in range(total_slots):
		var rect = Rect2(current_inventory_pos.x + i * slot_size, current_inventory_pos.y, slot_size, slot_size)
		slot_rects.append(rect)

		var bg_col = Color(0.12, 0.12, 0.14)
		if slot_flash_intensities[i] > 0:
			bg_col = bg_col.lerp(Color.WHITE, slot_flash_intensities[i])
		draw_rect(rect, bg_col, true)

		if i == current_selected and i < 9:
			_draw_static_border(rect)

		if i < total_slots - 1:
			draw_rect(Rect2(rect.end.x - 2, rect.position.y, 2, slot_size), Color.BLACK)

		if i == 9:
			var center = rect.get_center()
			var dot_col = Color.BLACK if slot_flash_intensities[i] > 0.5 else Color.WHITE
			for dot in [-1, 0, 1]:
				draw_rect(Rect2(center.x + (dot * 18) - 4, center.y - 4, 8, 8), dot_col)
		elif i < all_ids.size():
			var icon_color = tile_types.get_color_by_id(all_ids[i])
			_draw_retro_tile_ui(rect.grow(-slot_size/6), icon_color, 1.0)

	if is_dragging and drag_from_slot != -1 and not inventory_rect.has_point(drag_pos):
		_draw_ghost_tile_external()

	for p in particles:
		var alpha = p.life / PARTICLE_LIFETIME
		draw_set_transform(p.pos, p.rot, Vector2.ONE)
		draw_rect(Rect2(-p.size/2, -p.size/2, p.size, p.size), Color(1, 1, 1, alpha), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_inventory_glow(base_rect: Rect2):
	var all_ids = tile_types.get_all_tile_ids()
	var theme_color = Color(0.6, 0.7, 1.0)
	if current_selected < all_ids.size():
		theme_color = tile_types.get_color_by_id(all_ids[current_selected])
	for i in range(1, GLOW_LAYERS + 1):
		var ext = (GLOW_MAX_MARGIN / GLOW_LAYERS) * i
		var alpha = BASE_GLOW_ALPHA / i
		draw_rect(base_rect.grow(ext), Color(theme_color, alpha), false, 2.0)

func _draw_static_border(rect: Rect2):
	var thick = 4.0
	var inset_rect = rect.grow(-2)
	draw_rect(inset_rect, Color.WHITE, false, thick)

func _draw_ghost_tile_external():
	var all_ids = tile_types.get_all_tile_ids()
	if drag_from_slot >= all_ids.size(): return
	var color = tile_types.get_color_by_id(all_ids[drag_from_slot])
	var canvas_inv = get_viewport().get_canvas_transform().affine_inverse()
	var grid_pos = tile_grid.world_to_grid(canvas_inv * drag_pos)
	var world_pos = tile_grid.grid_to_world(grid_pos)
	var screen_pos = get_viewport().get_canvas_transform() * world_pos
	var s_size = tile_grid.get_scaled_tile_size()
	var target_rect = Rect2(screen_pos, Vector2(s_size, s_size))
	_draw_retro_tile_ui(target_rect, color, 0.8, tile_grid.get_view_zoom())
	draw_rect(target_rect.grow(2), Color(1, 1, 1, 0.3), false, 2.0)

func _draw_retro_tile_ui(rect: Rect2, base_color: Color, alpha: float, z: float = 1.0):
	var color = Color(base_color, alpha)
	var l_s = 2.0 * z
	var s_h = 1.5 * z
	draw_rect(rect, color, true)
	var high = color.lightened(0.4)
	var shad = color.darkened(0.3)
	draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, s_h), high, true)
	draw_rect(Rect2(rect.end.x - s_h, rect.position.y, s_h, rect.size.y), high, true)
	draw_rect(Rect2(rect.position.x, rect.position.y, l_s, rect.size.y), shad, true)
	draw_rect(Rect2(rect.position.x, rect.end.y - l_s, rect.size.x, l_s), shad, true)

func trigger_slot_feedback(idx: int, extreme: bool):
	slot_flash_intensities[idx] = 1.0
	var pos = slot_rects[idx].get_center()
	spawn_pixel_burst(pos, 10 if extreme else 5, 0.8 if extreme else 0.4, extreme)

func _check_slot_interaction(pos: Vector2, is_initial_press: bool):
	for i in range(slot_rects.size()):
		if slot_rects[i].has_point(pos):
			drag_from_slot = i
			drag_pos = pos
			if i == 9:
				trigger_slot_feedback(9, true)
			else:
				is_dragging = true
				select_slot(i)
				trigger_slot_feedback(i, is_initial_press)
			return

func _handle_drop(pos: Vector2):
	if not inventory_rect.has_point(pos):
		spawn_pixel_burst(pos, 10, 1.4)
		var world_pos = get_viewport().get_canvas_transform().affine_inverse() * pos
		var grid_pos = tile_grid.world_to_grid(world_pos)
		tile_grid.activate_tile(grid_pos)

func select_slot(index):
	if index < hotbar_count:
		current_selected = index
		var all_ids = tile_types.get_all_tile_ids()
		if index < all_ids.size() and tile_grid:
			tile_grid.set_current_tile_type_id(all_ids[index])
		queue_redraw()

func toggle_inventory_menu():
	var menu = get_parent().get_node_or_null("InventoryMenu")
	if menu:
		menu.visible = !menu.visible
		if menu.visible: menu.update_menu(tile_types, self)
		queue_redraw()
