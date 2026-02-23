extends Control
signal user_skipped

var tiles: Array = []
var tile_size: float = 18.0
var spacing: float = 4.0
var time_passed: float = 0.0
var container_node: Control

var is_skipping: bool = false
var can_skip: bool = false
var is_transitioning: bool = false

var display_state: int = 0
const LOGO_TEXT = "TILEVOID"
const AUTHOR_TEXT = "Mona Gale"

var tile_palette = [
	[Color("ff9999"), Color("990000")],
	[Color("ffcc99"), Color("994c00")],
	[Color("ffff99"), Color("999900")],
	[Color("99ff99"), Color("009900")],
	[Color("99ffff"), Color("009999")],
	[Color("9999ff"), Color("000099")],
	[Color("cc99ff"), Color("6600cc")],
	[Color("ff99ff"), Color("990000")]
]

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	
	container_node = Control.new()
	container_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container_node)
	
	_show_logo()
	resized.connect(_center_node)
	_center_node()

func enable_skip():
	can_skip = true

func _input(event):
	if not can_skip or is_skipping or is_transitioning: return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			_handle_click()
			get_viewport().set_input_as_handled()

func _handle_click():
	if display_state == 0:
		_transition_logic(_show_author_sequentially)
	elif display_state == 1:
		_transition_logic(_trigger_game_start)

func _transition_logic(next_step_callable: Callable):
	is_transitioning = true
	is_skipping = true 
	var tw = create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(container_node, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		is_skipping = false
		_clear_tiles()
		container_node.modulate.a = 1.0
		next_step_callable.call()
	)

func _show_logo():
	display_state = 0
	_clear_tiles()
	for char_idx in range(LOGO_TEXT.length()):
		_generate_char_tiles_at_pos(LOGO_TEXT[char_idx], char_idx, tile_palette[char_idx % tile_palette.size()], true, true, char_idx * 7)
	_center_node()

func _show_author_sequentially():
	display_state = 1
	var white_pair = [Color.WHITE, Color.DARK_GRAY]
	var temp_offset = 0.0
	for c in AUTHOR_TEXT:
		if c == " ": temp_offset += 4
		elif c == "l" or c == "i": temp_offset += 4
		else: temp_offset += 6
	_center_node_custom(temp_offset)

	var current_x_offset = 0.0
	for char_idx in range(AUTHOR_TEXT.length()):
		var char_str = AUTHOR_TEXT[char_idx]
		if char_str == " ":
			current_x_offset += 4
			continue
		
		var this_offset = current_x_offset
		var delay = char_idx * 0.05
		get_tree().create_timer(delay).timeout.connect(func():
			_generate_char_tiles_at_pos(char_str, char_idx, white_pair, false, true, this_offset)
		)
		
		if char_str == "l" or char_str == "i": current_x_offset += 4
		else: current_x_offset += 6
	
	var total_wait = AUTHOR_TEXT.length() * 0.05 + 0.3
	get_tree().create_timer(total_wait).timeout.connect(func(): is_transitioning = false)

func _trigger_game_start():
	user_skipped.emit()

func _clear_tiles():
	tiles.clear()
	for child in container_node.get_children(): child.queue_free()

func _generate_char_tiles_at_pos(char_str: String, char_idx: int, color_pair: Array, has_anim: bool, flash_in: bool, x_pos: float):
	for gy in range(5):
		for gx in range(5):
			if _is_pixel_in_grid(char_str, gx, gy):
				var tile = _create_tile(Vector2(gx + x_pos, gy), color_pair, char_idx, has_anim)
				if flash_in:
					tile.modulate.a = 0
					var stw = create_tween()
					stw.tween_property(tile, "modulate:a", 2.0, 0.05)
					stw.tween_property(tile, "modulate:a", 1.0, 0.15)

func _is_pixel_in_grid(c: String, gx: int, gy: int) -> bool:
	var dict = {
		"T": [1,1,1,1,1, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0],
		"I": [0,1,1,1,0, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0, 0,1,1,1,0],
		"L": [1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,1,1,1,1],
		"E": [1,1,1,1,1, 1,0,0,0,0, 1,1,1,1,0, 1,0,0,0,0, 1,1,1,1,1],
		"V": [1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 0,1,0,1,0, 0,0,1,0,0],
		"O": [0,1,1,1,0, 1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 0,1,1,1,0],
		"D": [1,1,1,1,0, 1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 1,1,1,1,0],
		"M": [1,0,0,0,1, 1,1,0,1,1, 1,0,1,0,1, 1,0,0,0,1, 1,0,0,0,1],
		"o": [0,0,0,0,0, 0,1,1,1,0, 1,0,0,0,1, 1,0,0,0,1, 0,1,1,1,0],
		"n": [0,0,0,0,0, 1,1,1,0,0, 1,0,0,1,0, 1,0,0,1,0, 1,0,0,1,0],
		"a": [0,0,0,0,0, 0,1,1,1,0, 1,0,0,1,0, 1,0,0,1,0, 0,1,1,1,1],
		"G": [0,1,1,1,0, 1,0,0,0,0, 1,0,1,1,0, 1,0,0,1,0, 0,1,1,1,0],
		"l": [1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,1,0,0,0],
		"e": [0,0,0,0,0, 0,1,1,1,0, 1,1,1,1,1, 1,0,0,0,0, 0,1,1,1,0]
	}
	var grid = dict.get(c, [])
	return grid[gy * 5 + gx] == 1 if not grid.is_empty() else false

func _create_tile(grid_pos: Vector2, color_pair: Array, char_idx: int, has_anim: bool) -> Control:
	var tile_root = Control.new()
	tile_root.position = grid_pos * (tile_size + spacing)
	container_node.add_child(tile_root)
	var border = ColorRect.new()
	border.size = Vector2(tile_size, tile_size)
	border.color = color_pair[1]
	tile_root.add_child(border)
	var inner = ColorRect.new()
	inner.size = Vector2(tile_size - 4, tile_size - 4)
	inner.position = Vector2(2, 2)
	inner.color = color_pair[0]
	border.add_child(inner)
	tiles.append({"border": border, "char_index": char_idx, "rand_seed": randf(), "has_anim": has_anim})
	return tile_root

func _center_node():
	if display_state == 0:
		_center_node_custom((LOGO_TEXT.length() * 7 - 2))

func _center_node_custom(content_width_units: float):
	var total_width = content_width_units * (tile_size + spacing)
	var total_height = 5 * (tile_size + spacing)
	container_node.position = (size / 2.0) - Vector2(total_width / 2.0, total_height / 2.0)

func _process(_delta):
	time_passed += _delta
	var clock_rate = 7.0
	var tick = floor(time_passed * clock_rate)
	var scan_speed = 5.0
	var sync_tick = int(floor(time_passed * 14.0)) % 2 == 0
	for t in tiles:
		var mod_val = 1.0
		if is_skipping:
			mod_val = 2.5 if sync_tick else 0.4
		else:
			if not t.has_anim: 
				t.border.modulate.a = 1.0
				continue
			if (time_passed * scan_speed) > t.char_index:
				var noise = sin(tick + t.rand_seed * 50.0)
				mod_val = 1.0 if noise > -0.2 else 0.3
		t.border.modulate.a = mod_val
