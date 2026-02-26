extends Node

var _player_a: AudioStreamPlayer
var _player_b: AudioStreamPlayer
var _current_player: AudioStreamPlayer
var _active_tween: Tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player_a = AudioStreamPlayer.new()
	_player_b = AudioStreamPlayer.new()
	for p in [_player_a, _player_b]:
		p.bus = "Music"
		add_child(p)
	_current_player = _player_a

func play_track(track_key: String, fade_duration: float = 2.0):
	var stream: AudioStream

	if track_key == "beginning":
		stream = Global.music_beginning
	elif track_key == "main_theme":
		stream = Global.music_main

	if not stream:
		push_error("MusicManager: Stream not found for " + track_key)
		return

	if _current_player.playing and _current_player.stream == stream:
		return

	if _active_tween:
		_active_tween.kill()

	var next_player = _player_b if _current_player == _player_a else _player_a
	next_player.stream = stream
	
	# 从 -60.0 开始淡入听感更自然，-80 往往太深了
	next_player.volume_db = -60.0
	
	if next_player.stream is AudioStreamOggVorbis:
		next_player.stream.loop = true

	# 使用 TRANS_EXPO 或 TRANS_QUART，并在 EASE_OUT 下让结束端更平缓
	_active_tween = create_tween().set_parallel(false)

	if _current_player.playing:
		# 淡出：使用较快的曲线
		_active_tween.tween_property(_current_player, "volume_db", -80.0, fade_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_active_tween.tween_callback(_current_player.stop)
		_active_tween.tween_interval(0.1)
		
		# 淡入：使用 EXPO 曲线，让音量增加的过程在听感上线性化
		_active_tween.tween_callback(next_player.play)
		_active_tween.tween_property(next_player, "volume_db", 0.0, fade_duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	else:
		# 初始启动
		next_player.play()
		_active_tween.tween_property(next_player, "volume_db", 0.0, fade_duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	_current_player = next_player
