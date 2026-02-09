extends Control

@onready var input = %Input
@onready var panel = %Panel

@export var max_w: float = 450.0
@export var min_w: float = 160.0
@export var max_chars: int = 100 

signal text_updated(new_text)

var _last_text_len: int = 0
var _audio_player: AudioStreamPlayer
var _pending_beeps: int = 0
var _beep_timer: float = 0.0
const BEEP_INTERVAL = 0.06 # 连发时的最小间隔秒数

func _ready():
	# 初始化音频播放器
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_audio_player.stream = Global.type_sound
	_audio_player.bus = &"SFX" # 建议在混音器创建一个SFX通道

	input.add_theme_font_override("font", Global.chat_font)
	input.add_theme_font_size_override("font_size", Global.font_size)
	input.add_theme_constant_override("line_spacing", Global.line_spacing)
	
	# 隐藏光标：设置颜色透明度为0
	input.add_theme_color_override("caret_color", Color(0,0,0,0))
	
	input.text_changed.connect(_on_text_changed)
	_update_dimensions()
	_last_text_len = input.text.length()
	
	scale = Vector2.ZERO
	var tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08) 
	input.grab_focus()

func _process(delta):
	# 处理连发音效：如果一次打出多个字，按频率播放
	if _pending_beeps > 0:
		_beep_timer -= delta
		if _beep_timer <= 0:
			_play_type_sound()
			_pending_beeps -= 1
			_beep_timer = BEEP_INTERVAL

func _play_type_sound():
	if _audio_player.playing:
		_audio_player.stop()
	# 随机微调音高，让像素音效不那么机械
	_audio_player.pitch_scale = randf_range(0.95, 1.05)
	_audio_player.play()

func set_text(t: String):
	input.text = t
	_last_text_len = t.length()
	_update_dimensions()

func _on_text_changed():
	var current_len = input.text.length()
	
	# 逻辑：只有新增文字才触发（删除不响）
	if current_len > _last_text_len:
		var added_count = current_len - _last_text_len
		# 如果是输入法一次上屏多个字，增加待播放计数
		_pending_beeps += added_count
	
	_last_text_len = current_len
	
	if current_len > max_chars:
		input.text = input.text.left(max_chars)
		input.set_caret_column(max_chars)
		
	_update_dimensions()
	text_updated.emit(input.text)

func _update_dimensions():
	var text_content = input.text
	if text_content == "": text_content = " "
	
	var line_w = Global.chat_font.get_string_size(text_content, HORIZONTAL_ALIGNMENT_LEFT, -1, Global.font_size).x
	var target_w = floor(clamp(line_w + 60, min_w, max_w))
	
	var inner_w = target_w - 40
	var text_size = Global.chat_font.get_multiline_string_size(text_content, HORIZONTAL_ALIGNMENT_LEFT, inner_w, Global.font_size)
	
	var line_count = input.get_line_count()
	var extra_spacing = (line_count - 1) * Global.line_spacing
	var total_h = floor(text_size.y + 35 + extra_spacing)
	
	panel.custom_minimum_size = Vector2(target_w, total_h)
	panel.size = panel.custom_minimum_size
	panel.position = Vector2(floor(-target_w / 2.0), floor(-total_h - 18))
	
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY if line_w + 50 >= max_w else TextEdit.LINE_WRAPPING_NONE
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
