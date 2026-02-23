extends Node

var _player_a: AudioStreamPlayer
var _player_b: AudioStreamPlayer
var _current_player: AudioStreamPlayer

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

    var next_player = _player_b if _current_player == _player_a else _player_a
    next_player.stream = stream
    next_player.volume_db = -80.0
    
    if next_player.stream is AudioStreamOggVorbis:
        next_player.stream.loop = true

    # 创建顺序执行的 Tween
    var tw = create_tween()
    
    # 1. 先淡出当前音乐 (淡出时间 fade_duration)
    tw.tween_property(_current_player, "volume_db", -80.0, fade_duration)
    tw.tween_callback(_current_player.stop)
    
    # 2. 留白间隔 0.5 秒
    tw.tween_interval(0.5)
    
    # 3. 再淡入下一首音乐 (淡入时间 fade_duration)
    tw.tween_callback(next_player.play)
    tw.tween_property(next_player, "volume_db", 0.0, fade_duration)
    
    _current_player = next_player
