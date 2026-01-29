extends Node2D

class_name PixelMeteors

@export var min_meteor_per_wave: int = 4
@export var max_meteor_per_wave: int = 6
@export var min_travel_time: float = 3.0  # 最短穿越时间
@export var max_travel_time: float = 5.0  # 最长穿越时间
@export var min_length: float = 180.0
@export var max_length: float = 300.0
@export var wave_interval: float = 4.0
@export var intra_wave_delay: float = 0.8
@export var spawn_offset: float = 300.0  # 出生时距离屏幕右侧的距离

# 美学出生高度比例
var spawn_height_ratios = [0.2, 0.35, 0.5, 0.65, 0.8]

var meteors = []
var pending_wave_meteors = []
var viewport_size = Vector2.ZERO
var time = 0.0
var next_wave_time = 0.0
var next_meteor_in_wave_time = 0.0
var wave_active = false
var current_wave_index = 0

class PixelMeteor:
	var head_pos: Vector2
	var speed: float
	var length: float
	var life: float
	var travel_time: float
	var base_height: float
	var wave_index: int
	
	func _init(viewport_width: float, spawn_y: float, wave_idx: int, travel_time_range: Vector2, length_range: Vector2, spawn_offset: float):
		respawn(viewport_width, spawn_y, wave_idx, travel_time_range, length_range, spawn_offset)
	
	func respawn(viewport_width: float, spawn_y: float, wave_idx: int, travel_time_range: Vector2, length_range: Vector2, spawn_offset: float):
		# 从屏幕右侧外开始
		var start_x = viewport_width + spawn_offset
		
		base_height = spawn_y
		wave_index = wave_idx
		head_pos = Vector2(start_x, base_height)
		
		length = randf_range(length_range.x, length_range.y)
		travel_time = randf_range(travel_time_range.x, travel_time_range.y)
		
		# 计算速度：总路程 = 屏幕宽度 + 出生偏移 + 流星长度（确保完全离开）
		var total_distance = viewport_width + spawn_offset + length
		speed = total_distance / travel_time
		
		life = 0.0
	
	func update(delta: float) -> bool:
		life += delta
		head_pos.x -= speed * delta
		
		if life > travel_time:
			return false
		return true
	
	func get_progress() -> float:
		return life / travel_time

func _ready():
	z_index = -4
	viewport_size = get_viewport_rect().size
	start_new_wave()
	print("✅ 像素流星系统初始化完成")
	print("🌠 流星穿越时间: ", min_travel_time, " - ", max_travel_time, " 秒")

func get_meteors_per_wave() -> int:
	return randi() % (max_meteor_per_wave - min_meteor_per_wave + 1) + min_meteor_per_wave

func generate_wave_heights(meteor_count: int):
	var heights = []
	
	# 确保均匀分布
	var available_ratios = spawn_height_ratios.duplicate()
	
	for i in range(meteor_count):
		var idx = randi() % available_ratios.size()
		var ratio = available_ratios[idx]
		available_ratios.remove_at(idx)
		
		var base_height = viewport_size.y * ratio
		var variation = randf_range(-40.0, 40.0)
		var height = base_height + variation
		height = clamp(height, 80.0, viewport_size.y - 80.0)
		heights.append(height)
		
		# 如果可用比例用完了，重新填充
		if available_ratios.size() == 0:
			available_ratios = spawn_height_ratios.duplicate()
	
	# 对高度进行排序
	heights.sort()
	return heights

func start_new_wave():
	wave_active = true
	current_wave_index += 1
	var meteor_count = get_meteors_per_wave()
	var wave_heights = generate_wave_heights(meteor_count)
	
	# 创建待生成的流星队列
	pending_wave_meteors.clear()
	for i in range(meteor_count):
		pending_wave_meteors.append({
			"height": wave_heights[i],
			"delay": i * intra_wave_delay + randf_range(-0.1, 0.1)
		})
	
	# 立即生成第一个流星
	spawn_next_meteor_in_wave()
	next_meteor_in_wave_time = intra_wave_delay
	
	print("🌠 开始第", current_wave_index, "波流星，共", meteor_count, "颗")

func spawn_next_meteor_in_wave():
	if pending_wave_meteors.size() > 0:
		var meteor_data = pending_wave_meteors[0]
		pending_wave_meteors.remove_at(0)
		
		var travel_time_range = Vector2(min_travel_time, max_travel_time)
		var length_range = Vector2(min_length, max_length)
		var meteor = PixelMeteor.new(viewport_size.x, meteor_data["height"], current_wave_index, 
									travel_time_range, length_range, spawn_offset)
		meteors.append(meteor)

func _process(delta):
	time += delta
	
	# 更新现有流星
	var active_meteors = []
	var current_wave_meteors = []
	var wave_progress = 0.0
	
	for meteor in meteors:
		if meteor.update(delta):
			active_meteors.append(meteor)
			if meteor.wave_index == current_wave_index:
				current_wave_meteors.append(meteor)
				var progress = meteor.get_progress()
				if progress > wave_progress:
					wave_progress = progress
	
	meteors = active_meteors
	
	# 处理波次内流星生成
	if wave_active:
		if pending_wave_meteors.size() > 0:
			next_meteor_in_wave_time -= delta
			if next_meteor_in_wave_time <= 0:
				spawn_next_meteor_in_wave()
				next_meteor_in_wave_time = intra_wave_delay
		else:
			if current_wave_meteors.size() == 0:
				wave_active = false
	
	# 判断是否需要开始新的波次
	next_wave_time -= delta
	
	var should_start_new_wave = false
	if not wave_active:
		if next_wave_time <= 0:
			should_start_new_wave = true
	else:
		if wave_progress >= 0.75 and next_wave_time <= 0:
			should_start_new_wave = true
	
	if should_start_new_wave:
		start_new_wave()
		next_wave_time = wave_interval
	
	queue_redraw()

func _draw():
	for meteor in meteors:
		var life_alpha = max(0.6, 1.0 - meteor.get_progress() * 0.4)
		var segment_count = 16
		var head_x = floor(meteor.head_pos.x)
		var head_y = floor(meteor.head_pos.y)
		
		for i in range(segment_count):
			var t_start = float(i) / segment_count
			var t_end = float(i + 1) / segment_count
			
			var segment_start_x = head_x + t_start * meteor.length
			var segment_end_x = head_x + t_end * meteor.length
			var segment_alpha = (1.0 - t_start * 0.85) * life_alpha
			var segment_color = Color(1.0, 1.0, 1.0, segment_alpha)
			
			var segment_start = Vector2(segment_start_x, head_y)
			var segment_end = Vector2(segment_end_x, head_y)
			draw_line(segment_start, segment_end, segment_color, 1.2, true)
		
		# 头部亮点
		var head_glow_size = 3
		var head_glow_color = Color(1.0, 1.0, 1.0, life_alpha * 0.9)
		var head_glow_rect = Rect2(
			head_x - head_glow_size/2.0, 
			head_y - head_glow_size/2.0, 
			head_glow_size, 
			head_glow_size
		)
		draw_rect(head_glow_rect, head_glow_color, true)

func _on_window_resized():
	viewport_size = get_viewport_rect().size
	# 重新计算所有流星的速度
	for meteor in meteors:
		var total_distance = viewport_size.x + spawn_offset + meteor.length
		meteor.speed = total_distance / meteor.travel_time
	
	queue_redraw()
