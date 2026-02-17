extends Control
signal user_skipped

var tiles: Array = []
var tile_size: float = 18.0
var spacing: float = 4.0
var time_passed: float = 0.0
var container_node: Control
var is_skipping: bool = false
var can_skip: bool = false

const LOGO_TEXT = "TILEVOID"

var tile_palette = [
	[Color("ff9999"), Color("990000")],
	[Color("ffcc99"), Color("994c00")],
	[Color("ffff99"), Color("999900")],
	[Color("99ff99"), Color("009900")],
	[Color("99ffff"), Color("009999")],
	[Color("9999ff"), Color("000099")],
	[Color("cc99ff"), Color("6600cc")],
	[Color("ff99ff"), Color("990099")]
]

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	container_node = Control.new()
	add_child(container_node)
	_generate_logo()
	
	# 核心修复：监听 resized 信号，保证窗口缩放时 Logo 始终居中
	resized.connect(_center_logo)
	_center_logo()

func enable_skip():
	can_skip = true

func _input(event):
	if not can_skip: return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			is_skipping = true
			user_skipped.emit()
			get_viewport().set_input_as_handled()

func _generate_logo():
	for char_idx in range(LOGO_TEXT.length()):
		var char_str = LOGO_TEXT[char_idx]
		var char_offset_x = char_idx * 7
		var color_pair = tile_palette[char_idx % tile_palette.size()]
		for gy in range(5):
			for gx in range(5):
				if _is_pixel_in_grid(char_str, gx, gy):
					_create_tile(Vector2(gx + char_offset_x, gy), color_pair, char_idx)

func _is_pixel_in_grid(c: String, gx: int, gy: int) -> bool:
	var dict = {
		"T": [1,1,1,1,1, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0],
		"I": [0,1,1,1,0, 0,0,1,0,0, 0,0,1,0,0, 0,0,1,0,0, 0,1,1,1,0],
		"L": [1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,0,0,0,0, 1,1,1,1,1],
		"E": [1,1,1,1,1, 1,0,0,0,0, 1,1,1,1,0, 1,0,0,0,0, 1,1,1,1,1],
		"V": [1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 0,1,0,1,0, 0,0,1,0,0],
		"O": [0,1,1,1,0, 1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 0,1,1,1,0],
		"D": [1,1,1,1,0, 1,0,0,0,1, 1,0,0,0,1, 1,0,0,0,1, 1,1,1,1,0]
	}
	var grid = dict.get(c, [])
	return grid[gy * 5 + gx] == 1 if not grid.is_empty() else false

func _create_tile(grid_pos: Vector2, color_pair: Array, char_idx: int):
	var tile_root = Control.new()
	tile_root.position = grid_pos * (tile_size + spacing)
	container_node.add_child(tile_root)
	var particles = []
	for i in range(3):
		var p = ColorRect.new()
		p.size = Vector2(4, 4)
		p.color = color_pair[0].lightened(0.6)
		p.show_behind_parent = true
		tile_root.add_child(p)
		particles.append(p)
	var border = ColorRect.new()
	border.size = Vector2(tile_size, tile_size)
	border.color = color_pair[1]
	tile_root.add_child(border)
	var inner = ColorRect.new()
	inner.size = Vector2(tile_size - 4, tile_size - 4)
	inner.position = Vector2(2, 2)
	inner.color = color_pair[0]
	border.add_child(inner)
	tiles.append({"root": tile_root, "border": border, "inner": inner, "particles": particles, "char_index": char_idx, "rand_seed": randf()})

func _center_logo():
	var total_width = (LOGO_TEXT.length() * 7 - 2) * (tile_size + spacing)
	var total_height = 5 * (tile_size + spacing)
	# 使用 size 而不是 get_viewport_rect().size，因为 Container 已经 PRESET_FULL_RECT
	container_node.position = (size / 2.0) - Vector2(total_width / 2.0, total_height / 2.0)

func _process(_delta):
	time_passed += _delta
	var clock_rate = 7.0
	var tick = floor(time_passed * clock_rate)
	var scan_speed = 5.0

	var is_overloading = is_skipping
	var global_sync_on = false
	if is_overloading:
		var sync_tick = floor(time_passed * 14.0)
		global_sync_on = (int(sync_tick) % 2 == 0)

	for t in tiles:
		var is_on = false
		var mod_val = 0.2

		if is_overloading:
			if global_sync_on:
				is_on = true
				mod_val = 1.8
			else:
				is_on = false
				mod_val = 0.4
		else:
			if (time_passed * scan_speed) > t.char_index:
				var noise = sin(tick + t.rand_seed * 50.0)
				if noise > -0.2:
					is_on = true
					mod_val = 1.0
				else:
					mod_val = 0.3

		t.border.modulate.a = mod_val

		for i in range(t.particles.size()):
			var p = t.particles[i]
			if is_on:
				p.visible = true
				var p_seed = (tick + i) if is_overloading else (tick + t.rand_seed + i)
				var pos_noise = sin(p_seed * 1.5)
				var dir = Vector2(cos(pos_noise * 6.28), sin(pos_noise * 6.28))
				var dist = 8.0 if is_overloading else 4.0

				p.position = (Vector2(tile_size, tile_size)/2.0) + (dir * dist).floor() - Vector2(2, 2)
				p.modulate.a = 0.8 if is_overloading else 0.4
			else:
				p.visible = false
