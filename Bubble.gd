extends Control

@onready var input: TextEdit = %Input
@onready var panel: PanelContainer = %Panel
@onready var visuals: Node2D = $Visuals

const SHORT_W = 220.0
const SHORT_H = 80.0

signal text_updated(new_text)

var _audio_player: AudioStreamPlayer
var _pending_beeps: int = 0
var _beep_timer: float = 0.0
const BEEP_INTERVAL = 0.07 

var _last_text_len: int = 0
var _is_long_mode: bool = false
var _is_ready: bool = false

func _ready():
	# 初始状态完全静止
	set_process(false)
	visible = false
	_setup_audio()
	call_deferred("_finalize_init")

func _finalize_init():
	if not input: return
	
	# 核心优化：在修改样式前禁用重绘
	input.set_block_signals(true) 
	input.scroll_fit_content_height = false
	input.add_theme_font_override("font", Global.chat_font)
	input.add_theme_font_size_override("font_size", Global.font_size)
	input.set_block_signals(false)
	
	if not input.text_changed.is_connected(_on_text_changed):
		input.text_changed.connect(_on_text_changed)
	if not input.draw.is_connected(_on_input_draw):
		input.draw.connect(_on_input_draw)
	
	_apply_layout(true)
	_is_ready = true
	visible = true
	set_process(true)

# 外部调用回收
func release():
	Global.recycle_bubble(self)

func activate_input():
	if not _is_ready: return
	input.grab_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_show(input.text)
	input.set_caret_column(input.text.length())

func set_text(t: String):
	if input:
		input.text = t
		if _is_ready: _on_text_changed()

func _process(delta):
	if not _is_ready: return
	if _pending_beeps > 0:
		_beep_timer -= delta
		if _beep_timer <= 0:
			if _audio_player and _audio_player.stream: _audio_player.play()
			_pending_beeps -= 1
			_beep_timer = BEEP_INTERVAL
	
	if _is_long_mode:
		_update_long_mode_pos()
	queue_redraw()

func _draw():
	if not _is_long_mode and _is_ready:
		var base_center = panel.position + Vector2(panel.size.x / 2.0, panel.size.y)
		var tri_points = PackedVector2Array([
			base_center + Vector2(-16.0, 0.0),
			base_center + Vector2(16.0, 0.0),
			visuals.position + Vector2(0.0, -15.0)
		])
		draw_colored_polygon(tri_points, Color.BLACK)
		draw_colored_polygon(PackedVector2Array([
			base_center + Vector2(-12.0, -2.0),
			base_center + Vector2(12.0, -2.0),
			visuals.position + Vector2(0.0, -11.0)
		]), Color.WHITE)

func _on_input_draw():
	var caret_pos = input.get_caret_draw_pos()
	input.draw_rect(Rect2(Vector2(caret_pos.x, caret_pos.y - Global.font_size + 4.0), Vector2(12.0, Global.font_size - 4.0)), Color.BLACK)

func _setup_audio():
	if not _audio_player:
		_audio_player = AudioStreamPlayer.new()
		add_child(_audio_player)
	_audio_player.stream = Global.type_sound

func _on_text_changed():
	var length = input.text.length()
	_pending_beeps = clamp(_pending_beeps + (length - _last_text_len), 0, 8)
	_last_text_len = length
	
	var new_mode = length > 20
	if new_mode != _is_long_mode:
		_is_long_mode = new_mode
		_apply_layout(false)
	
	text_updated.emit(input.text)

func _apply_layout(immediate: bool):
	var screen = get_viewport_rect().size
	var target_size: Vector2
	var target_pos: Vector2
	
	if not _is_long_mode:
		target_size = Vector2(SHORT_W, SHORT_H)
		target_pos = Vector2(-SHORT_W / 2.0, -SHORT_H - 25.0)
	else:
		target_size = Vector2(screen.x * 0.75, screen.y * 0.6)
	
	if immediate:
		panel.size = target_size
		if not _is_long_mode: panel.position = target_pos
	else:
		var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "size", target_size, 0.25)
		if not _is_long_mode:
			tween.tween_property(panel, "position", target_pos, 0.25)

func _update_long_mode_pos():
	var screen = get_viewport_rect().size
	var xform_inv = get_viewport().get_canvas_transform().affine_inverse()
	var target_screen_pos = (screen - panel.size) / 2.0
	target_screen_pos.y -= 50.0 
	panel.global_position = xform_inv * target_screen_pos

func get_is_long_mode() -> bool:
	return _is_long_mode
