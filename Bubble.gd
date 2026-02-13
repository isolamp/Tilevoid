extends Control

@onready var input = %Input
@onready var panel = %Panel

@export var min_w: float = 180.0
@export var max_chars: int = 150 

signal text_updated(new_text)

var _last_text_len: int = 0
var _audio_player: AudioStreamPlayer
var _pending_beeps: int = 0
var _beep_timer: float = 0.0

const BASE_INTERVAL = 0.07 
var _current_interval = 0.07

func _ready():
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_audio_player.stream = Global.type_sound
	_audio_player.bus = &"SFX"

	input.add_theme_font_override("font", Global.chat_font)
	input.add_theme_font_size_override("font_size", Global.font_size)
	input.add_theme_constant_override("line_spacing", Global.line_spacing)
	input.add_theme_color_override("caret_color", Color(0,0,0,0))
	
	input.text_changed.connect(_on_text_changed)
	panel.gui_input.connect(_on_gui_input)
	
	_update_dimensions()
	_last_text_len = input.text.length()
	
	scale = Vector2.ZERO
	var tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08) 
	input.grab_focus()

func _on_gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		input.grab_focus()
		get_viewport().set_input_as_handled()

func _process(delta):
	if _pending_beeps > 0:
		_beep_timer -= delta
		if _beep_timer <= 0:
			_play_type_sound()
			_pending_beeps -= 1
			_current_interval = BASE_INTERVAL + randf_range(-0.015, 0.015)
			_beep_timer = _current_interval

func _play_type_sound():
	if _audio_player.playing:
		_audio_player.stop()
	_audio_player.pitch_scale = randf_range(0.92, 1.08)
	_audio_player.play()

func set_text(t: String):
	input.text = t
	_last_text_len = t.length()
	_update_dimensions()

func _on_text_changed():
	var current_len = input.text.length()
	if current_len > _last_text_len:
		_pending_beeps += (current_len - _last_text_len)
		if _pending_beeps > 0 and _beep_timer <= 0:
			_beep_timer = 0.01
	
	_last_text_len = current_len
	if current_len > max_chars:
		input.text = input.text.left(max_chars)
		input.set_caret_column(max_chars)
		
	_update_dimensions()
	text_updated.emit(input.text)

func _update_dimensions():
	var text_content = input.text
	if text_content == "": text_content = " "
	
	var screen_w = get_viewport_rect().size.x
	var absolute_max_w = screen_w * 0.8
	
	var dynamic_w = min_w + (text_content.length() * 10.0)
	var target_w = clamp(dynamic_w, min_w, absolute_max_w)
	
	var inner_w = target_w - 48
	var text_size = Global.chat_font.get_multiline_string_size(text_content, HORIZONTAL_ALIGNMENT_CENTER, inner_w, Global.font_size)
	
	var final_w = max(min_w, min(target_w, text_size.x + 60))
	
	var line_count = input.get_line_count()
	var extra_spacing = (line_count - 1) * Global.line_spacing
	
	var total_h = floor(text_size.y + 40 + extra_spacing)
	
	panel.custom_minimum_size = Vector2(final_w, total_h)
	panel.size = panel.custom_minimum_size
	panel.position = Vector2(floor(-final_w / 2.0), floor(-total_h - 18))
	
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_check_screen_boundary()

func _check_screen_boundary():
	if not is_inside_tree(): return
	var screen_rect = get_viewport_rect()
	var p_half_w = panel.size.x / 2.0
	var p_left = global_position.x - p_half_w
	var p_right = global_position.x + p_half_w
	if p_left < 10:
		global_position.x = floor(p_half_w + 10)
	elif p_right > screen_rect.size.x - 10:
		global_position.x = floor(screen_rect.size.x - 10 - p_half_w)
