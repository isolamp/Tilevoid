extends Node

var chat_font: FontFile = preload("res://fonts/unifont.ttf")
var type_sound: AudioStream = preload("res://sounds/parky.ogg")
var font_size: int = 32

var _bubble_scene = preload("res://Bubble.tscn")
var _pool: Array[Control] = []

func _ready():
	chat_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	chat_font.generate_mipmaps = false
	chat_font.hinting = TextServer.HINTING_NONE
	chat_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	
	# 强制在后台渲染一帧进行预热
	_gpu_warmup.call_deferred()

func _gpu_warmup():
	var canvas = Control.new()
	canvas.modulate.a = 0.01 # 近乎透明
	add_child(canvas)
	
	# 绘制一大段文字，强制显存生成字形纹理
	var label = Label.new()
	label.add_theme_font_override("font", chat_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.text = "预热文字: ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 1234567890 你好世界！"
	canvas.add_child(label)
	
	# 播放一下声音
	var p = AudioStreamPlayer.new()
	add_child(p)
	p.stream = type_sound
	p.volume_db = -80
	p.play()
	
	# 预加载对象池
	for i in range(3):
		var b = _bubble_scene.instantiate()
		b.hide()
		add_child(b)
		_pool.append(b)
	
	# 等待一帧后删除预热画布
	await get_tree().process_frame
	canvas.queue_free()

func get_bubble() -> Control:
	for b in _pool:
		if not b.is_visible_in_tree():
			b.show()
			return b
	var new_b = _bubble_scene.instantiate()
	add_child(new_b)
	return new_b

func recycle_bubble(b: Control):
	b.hide()
	if b.has_method("reset"): b.reset()
