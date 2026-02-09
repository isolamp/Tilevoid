extends Node

var chat_font: FontFile = preload("res://fonts/unifont.ttf")
# 这里的 preload 如果还报错，请手动在编辑器里重新导入 parky.wav
var type_sound: AudioStream = preload("res://sounds/parky.wav")

var font_size: int = 32
var line_spacing: int = 8
var char_spacing: int = 2

func _ready():
	chat_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	chat_font.generate_mipmaps = false
	chat_font.hinting = TextServer.HINTING_NONE
	chat_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	
	chat_font.get_char_size(65, font_size)
	chat_font.get_char_size(22909, font_size)
