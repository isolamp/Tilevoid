extends Node

signal resources_fully_loaded

var chat_font: FontFile
var type_sound: AudioStream
var bubble_scene: PackedScene

var font_size: int = 32
var _is_loaded: bool = false
var is_restarting: bool = false # 新增：标记是否为死亡重启

const FONT_PATH = "res://fonts/unifont.ttf"
const SOUND_PATH = "res://sounds/parky.ogg"
const BUBBLE_PATH = "res://Bubble.tscn"

func _ready():
	ResourceLoader.load_threaded_request(FONT_PATH)
	ResourceLoader.load_threaded_request(SOUND_PATH)
	ResourceLoader.load_threaded_request(BUBBLE_PATH)
	_check_loading.call_deferred()

func _check_loading():
	var f_s = ResourceLoader.load_threaded_get_status(FONT_PATH)
	var s_s = ResourceLoader.load_threaded_get_status(SOUND_PATH)
	var b_s = ResourceLoader.load_threaded_get_status(BUBBLE_PATH)

	if f_s == ResourceLoader.THREAD_LOAD_LOADED and \
	   s_s == ResourceLoader.THREAD_LOAD_LOADED and \
	   b_s == ResourceLoader.THREAD_LOAD_LOADED:

		chat_font = ResourceLoader.load_threaded_get(FONT_PATH)
		type_sound = ResourceLoader.load_threaded_get(SOUND_PATH)
		bubble_scene = ResourceLoader.load_threaded_get(BUBBLE_PATH)
		
		chat_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		chat_font.generate_mipmaps = false
		chat_font.hinting = TextServer.HINTING_NONE
		chat_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

		var l = Label.new()
		l.modulate.a = 0
		l.add_theme_font_override("font", chat_font)
		l.text = "warmup"
		add_child(l)
		await get_tree().process_frame
		l.queue_free()

		_is_loaded = true
		resources_fully_loaded.emit()
		print("✅ Global: All resources hot and ready.")
	else:
		get_tree().process_frame.connect(_check_loading, CONNECT_ONE_SHOT)
