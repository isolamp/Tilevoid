extends Node2D
# 密集星空效果 - 大量星星，适中大小

class_name StaticStars

@export var star_density: float = 0.0005  # 大幅增加星星密度
@export var min_star_size: float = 0.7    # 保持较小的最小星星大小
@export var max_star_size: float = 2.0    # 保持适中的最大星星大小
@export var max_random_offset: float = 40.0  # 减小随机偏移距离
@export var min_twinkle_speed: float = 1.5  # 适当的闪烁速度
@export var max_twinkle_speed: float = 3.0  # 适当的闪烁速度
@export var twinkle_intensity: float = 0.6  # 闪烁强度

var stars = []
var time = 0.0
var star_area_size = Vector2(4000, 4000)  # 4000x4000像素区域

func _ready():
	print("✨ 星空初始化 - 密集版")
	z_index = -50
	
	# 生成星星
	generate_stars()
	print("✨ 生成了", stars.size(), "颗星星 (高密度)")
	print("✨ 星星大小:", min_star_size, "-", max_star_size)

func generate_stars():
	stars.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = 12345  # 固定种子确保星星位置不变
	
	# 根据密度计算星星数量
	var area = star_area_size.x * star_area_size.y
	var star_count = int(area * star_density)  # 大约8000颗星星
	
	print("✨ 目标星星数:", star_count)
	
	# 增加网格行列数以容纳更多星星
	var columns = int(sqrt(float(star_count) * (float(star_area_size.x) / float(star_area_size.y)))) * 2
	var rows = int(ceil(float(star_count) / float(columns)))
	
	print("✨ 密集网格: ", columns, "列 × ", rows, "行")
	
	# 计算每个网格单元的大小
	var cell_width = float(star_area_size.x) / float(columns)
	var cell_height = float(star_area_size.y) / float(rows)
	
	# 在网格中均匀分布星星
	var star_index = 0
	for col in range(columns):
		for row in range(rows):
			# 如果已经达到目标星星数，停止生成
			if star_index >= star_count:
				break
			
			# 计算网格中心位置
			var cell_center_x = -float(star_area_size.x)/2.0 + cell_width * (float(col) + 0.5)
			var cell_center_y = -float(star_area_size.y)/2.0 + cell_height * (float(row) + 0.5)
			
			# 添加较小的随机偏移，使星星更密集但仍有自然感
			var random_offset_x = rng.randf_range(-max_random_offset, max_random_offset)
			var random_offset_y = rng.randf_range(-max_random_offset, max_random_offset)
			
			# 大多数星星都是小到中等大小
			var size_rand = rng.randf()
			var size = 0.0
			
			if size_rand < 0.7:  # 70%是小星星
				size = rng.randf_range(min_star_size, min_star_size * 1.3)
			elif size_rand < 0.95:  # 25%是中等星星
				size = rng.randf_range(min_star_size * 1.3, max_star_size * 0.8)
			else:  # 5%是大星星
				size = rng.randf_range(max_star_size * 0.8, max_star_size)
			
			# 亮度范围更集中，使大部分星星都可见
			var brightness = rng.randf_range(0.5, 0.95)
			
			# 闪烁速度分布
			var twinkle_speed = rng.randf_range(min_twinkle_speed, max_twinkle_speed)
			
			var star = {
				"position": Vector2(
					cell_center_x + random_offset_x,
					cell_center_y + random_offset_y
				),
				"size": size,
				"brightness": brightness,
				"twinkle_speed": twinkle_speed,
				"twinkle_phase": rng.randf_range(0, 6.28),
				"twinkle_pattern": rng.randi_range(0, 2)
			}
			stars.append(star)
			star_index += 1
		
		# 外层循环也检查
		if star_index >= star_count:
			break

func _process(delta):
	time += delta
	queue_redraw()

func _draw():
	# 绘制所有星星
	for star in stars:
		var pos = star.position
		var size = star.size
		var brightness = star.brightness
		var twinkle_speed = star.twinkle_speed
		var twinkle_phase = star.twinkle_phase
		var twinkle_pattern = star.twinkle_pattern
		
		# 根据闪烁模式计算闪烁值
		var twinkle = 0.0
		var time_factor = time * twinkle_speed + twinkle_phase
		
		match twinkle_pattern:
			0:  # 正弦波
				twinkle = sin(time_factor) * 0.5 + 0.5
				twinkle = twinkle * twinkle_intensity + (1.0 - twinkle_intensity) * 0.7
			1:  # 快速脉冲
				var pulse = sin(time_factor * 2.0) * 0.7 + 0.3
				twinkle = pulse * twinkle_intensity + (1.0 - twinkle_intensity) * 0.6
			2:  # 随机闪烁
				var cycle = fmod(time_factor, 6.28) > 3.14
				twinkle = 1.0 if cycle else 0.7
				twinkle = twinkle * twinkle_intensity + (1.0 - twinkle_intensity) * 0.8
		
		var final_brightness = brightness * twinkle
		
		# 星星颜色（轻微变化）
		var color_variation = 0.8 + brightness * 0.2
		var star_color = Color(
			color_variation,
			color_variation * (0.9 + brightness * 0.1),
			1.0,
			final_brightness
		)
		
		# 绘制星星主体（更小的像素以确保密集）
		var pixel_size = max(1, int(size))
		var pixel_rect = Rect2(
			pos.x - pixel_size/2.0,
			pos.y - pixel_size/2.0,
			pixel_size,
			pixel_size
		)
		
		draw_rect(pixel_rect, star_color, true)
		
		# 只对较大的星星添加非常轻微的光晕
		if pixel_size >= 2:
			var glow_color = star_color
			glow_color.a = final_brightness * 0.15
			var glow_size = pixel_size * 1.2
			var glow_rect = Rect2(
				pos.x - glow_size/2.0,
				pos.y - glow_size/2.0,
				glow_size,
				glow_size
			)
			draw_rect(glow_rect, glow_color, false, 0.5)
