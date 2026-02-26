extends Control

var tile_types = null
var inventory_ref = null
var grid_container: GridContainer
var scroll_container: ScrollContainer
var slot_size: float = 64.0

const GLOW_LAYERS = 3
const GLOW_MAX_MARGIN = 10.0
const PIXEL_SIZE = 4

var touch_index: int = -1
var is_repositioning = false
var press_time = 0.0
const DRAG_THRESHOLD = 0.3
var anim_scale: float = 0.0
var has_been_positioned: bool = false

var glow_time: float = 0.0
const GLOW_CYCLE_SPEED = 2.0

func _ready():
	visible = false
	mouse_filter = MOUSE_FILTER_STOP

	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 15)
	margin.add_theme_constant_override("margin_right", 15)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 15)

	var label = Label.new()
	label.text = "MENU"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	var font_res = load("res://fonts/unifont.ttf")
	if font_res: label.add_theme_font_override("font", font_res)
	label.add_theme_font_size_override("font_size", 24)

	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	grid_container = GridContainer.new()
	grid_container.columns = 5
	grid_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid_container.add_theme_constant_override("h_separation", 15)
	grid_container.add_theme_constant_override("v_separation", 15)

	scroll_container.add_child(grid_container)
	var vbox = VBoxContainer.new()
	vbox.add_child(label)
	vbox.add_child(scroll_container)
	margin.add_child(vbox)
	add_child(margin)

func _process(delta):
	if not visible: return
	anim_scale = lerp(anim_scale, 1.0, delta * 15.0)
	scale = Vector2(anim_scale, anim_scale)
	glow_time += delta * GLOW_CYCLE_SPEED

	if touch_index != -1 and not is_repositioning:
		press_time += delta
		if press_time > DRAG_THRESHOLD:
			is_repositioning = true
	queue_redraw()

func _input(event):
	if not visible: return
	if event is InputEventScreenTouch and event.pressed:
		var local_pos = get_local_mouse_position()
		if not Rect2(Vector2.ZERO, size).has_point(local_pos):
			if inventory_ref and inventory_ref.get("slot_rects").size() > 9:
				if inventory_ref.get("slot_rects")[9].has_point(event.position):
					return
			get_tree().process_frame.connect(func(): visible = false, CONNECT_ONE_SHOT)

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			var on_button = false
			for btn in grid_container.get_children():
				if btn is Button and btn.get_global_rect().has_point(event.position):
					on_button = true
					break
			if not on_button:
				touch_index = event.index
				press_time = 0.0
				accept_event()
		else:
			if event.index == touch_index:
				_reset_drag()
	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			if is_repositioning:
				global_position += event.relative
				var screen_res = get_viewport_rect().size
				global_position.x = clamp(global_position.x, 10, screen_res.x - size.x - 10)
				global_position.y = clamp(global_position.y, 10, screen_res.y - size.y - 10)
				accept_event()

func _reset_drag():
	touch_index = -1
	is_repositioning = false
	press_time = 0.0

func update_menu(tt, inv):
	tile_types = tt
	inventory_ref = inv
	anim_scale = 0.0
	_reset_drag()

	for child in grid_container.get_children(): child.queue_free()
	var all_ids = tile_types.get_all_tile_ids()
	for id in all_ids:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(slot_size, slot_size)
		btn.flat = true
		var icon = ColorRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.offset_left = 6; icon.offset_right = -6
		icon.offset_top = 6; icon.offset_bottom = -6
		icon.color = tile_types.get_color_by_id(id)
		btn.add_child(icon)
		btn.pressed.connect(_on_item_selected.bind(id))
		grid_container.add_child(btn)

	var menu_w = (slot_size + 15) * 5 + 40
	var menu_h = 420.0
	size = Vector2(menu_w, menu_h)
	pivot_offset = size / 2.0

	if not has_been_positioned:
		if inventory_ref and inventory_ref.get("slot_rects").size() > 9:
			var dot_rect = inventory_ref.get("slot_rects")[9]
			var screen_h = get_viewport_rect().size.y
			var screen_w = get_viewport_rect().size.x
			
			var target_x = dot_rect.get_center().x - menu_w / 2.0
			var target_y = 0.0
			
			# 如果快捷栏在中线以上，菜单向下弹出；否则向上弹出
			if dot_rect.get_center().y < screen_h / 2.0:
				target_y = dot_rect.end.y + 20.0 # 下方
			else:
				target_y = dot_rect.position.y - menu_h - 20.0 # 上方
				
			global_position = Vector2(
				clamp(target_x, 10, screen_w - menu_w - 10),
				clamp(target_y, 10, screen_h - menu_h - 10)
			)
			has_been_positioned = true

func _on_item_selected(id):
	if inventory_ref and inventory_ref.get("tile_grid"):
		inventory_ref.get("tile_grid").set_current_tile_type_id(id)
	var all_ids = tile_types.get_all_tile_ids()
	var idx = all_ids.find(id)
	if idx != -1 and idx < inventory_ref.get("hotbar_count"):
		inventory_ref.set("current_selected", idx)
		inventory_ref.queue_redraw()
	visible = false

func _draw():
	var rect = Rect2(Vector2.ZERO, size)
	var glow_col = _get_current_cycle_color()
	if is_repositioning: glow_col = Color.RED

	for i in range(1, GLOW_LAYERS + 1):
		var alpha = 0.2 / i
		var breathe = sin(glow_time * 2.0) * 2.0
		var ext = (GLOW_MAX_MARGIN / GLOW_LAYERS) * i + breathe
		draw_rect(rect.grow(max(0, ext)), Color(glow_col, alpha), false, 2.0)

	draw_rect(rect, Color(0.1, 0.1, 0.1, 0.95), true)
	draw_rect(rect, Color(0.4, 0.4, 0.4), false, PIXEL_SIZE)

func _get_current_cycle_color() -> Color:
	if not tile_types: return Color.WHITE
	var all_ids = tile_types.get_all_tile_ids()
	if all_ids.is_empty(): return Color.WHITE
	var count = all_ids.size()
	var f_idx = fmod(glow_time, float(count))
	var idx1 = int(f_idx)
	var idx2 = (idx1 + 1) % count
	var weight = fmod(f_idx, 1.0)
	var col1 = tile_types.get_color_by_id(all_ids[idx1])
	var col2 = tile_types.get_color_by_id(all_ids[idx2])
	return col1.lerp(col2, weight)
