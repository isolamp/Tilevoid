# camera_controller.gd - 简单出界回中相机控制器
# 只做一件事：当角色离开屏幕时，用匀速动画移回中心

extends Node

@export var tile_grid = null
@export var character = null
@export var margin_offset: float = 100.0  # 超出屏幕多少像素算"出界"

var is_adjusting: bool = false
var adjust_start_pos: Vector2 = Vector2.ZERO
var adjust_target_pos: Vector2 = Vector2.ZERO
var adjust_start_time: float = 0.0
var adjust_duration: float = 0.5  # 固定0.5秒完成调整

func _ready():
	print("📷 简单出界回中相机控制器初始化")
	call_deferred("setup_references")

func setup_references():
	if not tile_grid:
		tile_grid = get_tree().root.find_child("TileGrid", true, false)
	if not character:
		character = get_tree().root.find_child("Character", true, false)
	
	print("✅ 相机控制器设置完成")

func _process(_delta):
	if not tile_grid or not character:
		return
	
	# 只有在不调整时才检查是否需要调整
	if not is_adjusting:
		check_if_out_of_screen()
	else:
		execute_adjustment()

func check_if_out_of_screen():
	var viewport = get_viewport()
	var viewport_size = viewport.size
	
	# 角色在屏幕上的位置
	var char_pos = character.position
	
	# 检查角色是否在屏幕外（加上边界偏移）
	var out_of_screen = (
		char_pos.x < -margin_offset or
		char_pos.x > viewport_size.x + margin_offset or
		char_pos.y < -margin_offset or
		char_pos.y > viewport_size.y + margin_offset
	)
	
	if out_of_screen:
		print("🚨 角色离开屏幕，开始调整")
		start_adjustment()

func start_adjustment():
	is_adjusting = true
	adjust_start_time = Time.get_ticks_msec()
	
	# 获取当前视图设置
	var current_offset = Vector2.ZERO
	var current_zoom = 1.0
	
	if tile_grid.has_method("get_view_offset"):
		current_offset = tile_grid.get_view_offset()
	
	if tile_grid.has_method("get_view_zoom"):
		current_zoom = tile_grid.get_view_zoom()
	
	# 屏幕中心
	var viewport = get_viewport()
	var viewport_size = viewport.size
	var viewport_center = viewport_size / 2.0
	
	# 角色在屏幕上的位置
	var char_pos = character.position
	
	# 计算需要移动地图的量（让角色回到中心）
	# 注意：地图移动方向与角色移动方向相反
	var to_center = viewport_center - char_pos
	
	# 起始位置
	adjust_start_pos = current_offset
	
	# 目标位置（考虑缩放）
	adjust_target_pos = current_offset + (to_center / current_zoom)

func execute_adjustment():
	var current_time = Time.get_ticks_msec()
	var elapsed = (current_time - adjust_start_time) / 1000.0  # 转换为秒
	
	# 计算进度（0-1），确保匀速
	var progress = min(elapsed / adjust_duration, 1.0)
	
	# 获取当前缩放
	var current_zoom = 1.0
	if tile_grid.has_method("get_view_zoom"):
		current_zoom = tile_grid.get_view_zoom()
	
	# 计算当前偏移（线性插值，匀速移动）
	var current_offset = adjust_start_pos.lerp(adjust_target_pos, progress)
	
	# 应用新的视图设置
	if tile_grid.has_method("apply_view_settings"):
		tile_grid.apply_view_settings(current_offset, current_zoom)
	
	# 如果调整完成，重置状态
	if progress >= 1.0:
		is_adjusting = false
		print("✅ 调整完成，角色已回到屏幕中心")

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F8:
				var viewport = get_viewport()
				var viewport_size = viewport.size
				var char_pos = character.position if character else Vector2.ZERO
				
				print("📷 相机调试信息:")
				print("  角色位置:", char_pos)
				print("  屏幕尺寸:", viewport_size)
				print("  出界偏移:", margin_offset)
				print("  正在调整:", is_adjusting)
				if is_adjusting:
					var current_time = Time.get_ticks_msec()
					var elapsed = (current_time - adjust_start_time) / 1000.0
					var progress = min(elapsed / adjust_duration, 1.0)
					print("  调整进度:", int(progress * 100), "%")
