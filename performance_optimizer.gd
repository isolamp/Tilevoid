extends Node

# 性能优化器 - 修复未使用参数警告
class_name PerformanceOptimizer

var target_fps: int = 60
var last_frame_time: int = 0
var frame_counter: int = 0
var fps: float = 0.0

func _ready():
	print("⚡ 性能优化器启动")
	
	# 设置目标FPS
	Engine.max_fps = target_fps
	print("🎯 目标FPS:", target_fps)
	
	# 启用物理插值
	Engine.physics_ticks_per_second = 60
	
	# 记录开始时间
	last_frame_time = Time.get_ticks_msec()

func _process(_delta):  # 修复：添加下划线表示参数未使用
	# 计算FPS
	frame_counter += 1
	
	var current_time = Time.get_ticks_msec()
	if current_time - last_frame_time >= 1000:  # 每秒更新一次
		fps = float(frame_counter) * 1000.0 / float(current_time - last_frame_time)
		frame_counter = 0
		last_frame_time = current_time
		
		# 如果FPS过低，输出警告
		if fps < target_fps * 0.8:
			print("⚠️ 低FPS警告:", round(fps), "FPS (目标:", target_fps, ")")

func adjust_for_performance():
	var platform = OS.get_name()
	
	# 根据平台调整设置
	match platform:
		"Android", "iOS":
			print("📱 移动端性能优化")
			Engine.max_fps = 60
		"Windows", "Linux", "macOS":
			print("💻 桌面端性能优化")
			Engine.max_fps = 144
		_:
			Engine.max_fps = 60

func get_current_fps() -> float:
	return fps
