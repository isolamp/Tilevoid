extends Node

signal resources_fully_loaded

const PATHS = {
	"FONT": "res://fonts/unifont.ttf",
	"SOUND_TYPE": "res://sounds/parky.ogg",
	"SOUND_MUSIC_START": "res://musics/beginning.ogg",
	"SOUND_MUSIC_MAIN": "res://musics/starfield.ogg"
}

var font_size: int = 24
var chat_font: FontFile
var type_sound: AudioStream
var music_beginning: AudioStream
var music_main: AudioStream

# 加载脚本类，名字改为 terminal_script 对应 character.gd 里的 new()
var terminal_script = load("res://terminal.gd")

var _is_loaded: bool = false
var is_restarting: bool = false

func _ready():
	for path in PATHS.values():
		ResourceLoader.load_threaded_request(path)
	_check_loading.call_deferred()

func _check_loading():
	var all_loaded = true
	for path in PATHS.values():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			all_loaded = false
			break
	
	if all_loaded:
		chat_font = ResourceLoader.load_threaded_get(PATHS.FONT)
		type_sound = ResourceLoader.load_threaded_get(PATHS.SOUND_TYPE)
		music_beginning = ResourceLoader.load_threaded_get(PATHS.SOUND_MUSIC_START)
		music_main = ResourceLoader.load_threaded_get(PATHS.SOUND_MUSIC_MAIN)
		
		if chat_font:
			chat_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			chat_font.generate_mipmaps = false
			chat_font.hinting = TextServer.HINTING_NONE
			chat_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		
		_is_loaded = true
		resources_fully_loaded.emit()
	else:
		get_tree().process_frame.connect(_check_loading, CONNECT_ONE_SHOT)
