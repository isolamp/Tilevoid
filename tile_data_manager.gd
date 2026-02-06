# tile_data_manager.gd - 瓷砖数据管理模块（修复版）

extends Node

class_name TileDataManager

# 瓷砖数据
var active_tiles = {}
var broken_tiles = {}

# 瓷砖类型
var tile_types_node = null
var current_tile_type_id: String = "tile_0"

# 配置
var max_tiles = 10000
var debug_enabled = true

func _init():
	print("📦 瓷砖数据管理器初始化")

func setup(tile_types_ref, config_max_tiles: int = 10000):
	tile_types_node = tile_types_ref
	max_tiles = config_max_tiles
	print("✅ 瓷砖数据管理器设置完成 (最大瓷砖数: %d)" % max_tiles)

# === 瓷砖管理 ===

func has_tile_at(grid_pos: Vector2i) -> bool:
	var key = _pos_to_key(grid_pos)
	return active_tiles.has(key)

func activate_tile(grid_pos: Vector2i, tile_type_id: String = "") -> bool:
	# 验证位置
	if not Validator.is_valid_grid_position(grid_pos):
		return false
	
	# 检查数量限制
	if active_tiles.size() >= max_tiles:
		push_warning("⚠️ 达到最大瓷砖数量限制 (%d)" % max_tiles)
		return false
	
	# 使用传入的瓷砖类型或当前默认的
	var type_id = tile_type_id if tile_type_id else current_tile_type_id
	var key = _pos_to_key(grid_pos)
	
	if not active_tiles.has(key):
		active_tiles[key] = type_id
		if debug_enabled:
			print("✅ 放置瓷砖 %s 在位置 %s" % [type_id, str(grid_pos)])
		return true
	
	return false

func deactivate_tile(grid_pos: Vector2i) -> Dictionary:
	var key = _pos_to_key(grid_pos)
	
	if active_tiles.has(key):
		var tile_data = {
			"type_id": active_tiles[key],
			"position": grid_pos,
			"key": key
		}
		active_tiles.erase(key)
		
		if debug_enabled:
			print("🗑️ 移除位置 %s 的瓷砖" % str(grid_pos))
		
		return tile_data
	
	return {}

func clear_all_tiles():
	active_tiles.clear()
	broken_tiles.clear()
	print("🧹 清除所有瓷砖")

func get_active_tile_count() -> int:
	return active_tiles.size()

func get_tile_type_at(grid_pos: Vector2i) -> String:
	var key = _pos_to_key(grid_pos)
	return active_tiles.get(key, "")

func get_tile_color_at(grid_pos: Vector2i) -> Color:
	var key = _pos_to_key(grid_pos)
	if active_tiles.has(key):
		var type_id = active_tiles[key]
		if tile_types_node and tile_types_node.has_method("get_color_by_id"):
			return tile_types_node.get_color_by_id(type_id)
	return Color.WHITE

# === 破碎动画管理 ===

func create_broken_animation(tile_data: Dictionary, tile_center_world: Vector2, tile_size: float):
	# tile_data 应该包含: type_id, position, key
	# tile_center_world 是瓷砖中心的世界坐标
	# tile_size 是瓷砖的实际大小（考虑缩放后）
	
	var key = tile_data.get("key", "")
	var tile_type_id = tile_data.get("type_id", "")
	var grid_pos = tile_data.get("position", Vector2i.ZERO)
	
	if key == "" or tile_type_id == "":
		push_error("❌ 创建破碎动画失败: 数据不完整")
		return
	
	# 获取瓷砖颜色
	var tile_color = Color.WHITE
	if tile_types_node:
		for tile in tile_types_node.tile_colors:
			if tile.id == tile_type_id:
				tile_color = tile.color
				break
	
	# 创建碎片 - 使用正确的瓷砖中心坐标
	broken_tiles[key] = {
		"pieces": _create_pieces(tile_center_world, tile_color, tile_size),
		"timer": 0.0,
		"position": grid_pos,
		"world_center": tile_center_world,
		"tile_size": tile_size
	}
	
	if debug_enabled:
		print("💥 创建破碎动画在网格位置 %s，世界中心 %s" % [str(grid_pos), str(tile_center_world)])

func update_broken_animations(delta: float) -> bool:
	var needs_redraw = false
	var to_remove = []
	
	for key in broken_tiles:
		var broken_tile = broken_tiles[key]
		broken_tile.timer += delta
		
		for piece in broken_tile.pieces:
			# 更新速度（考虑重力）
			piece.velocity.y += piece.gravity * delta
			# 更新位置
			piece.position += piece.velocity * delta
			
			# 淡出效果
			if broken_tile.timer > 0.3:
				var fade_progress = (broken_tile.timer - 0.3) / 0.7
				piece.alpha = 1.0 - fade_progress
				piece.scale = 1.0 - fade_progress * 0.5
		
		# 动画结束后移除
		if broken_tile.timer >= 1.0:
			to_remove.append(key)
		else:
			needs_redraw = true
	
	for key in to_remove:
		broken_tiles.erase(key)
		if debug_enabled:
			print("🗑️ 移除破碎动画: %s" % key)
	
	return needs_redraw

func clear_broken_tiles():
	broken_tiles.clear()
	print("🧹 清除所有破碎动画")

func get_broken_tiles() -> Dictionary:
	return broken_tiles.duplicate()

# === 工具函数 ===

func _pos_to_key(grid_pos: Vector2i) -> String:
	return "%d,%d" % [grid_pos.x, grid_pos.y]

func _key_to_pos(key: String) -> Vector2i:
	var parts = key.split(",")
	if parts.size() == 2:
		return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO

func _create_pieces(center: Vector2, color: Color, tile_size: float) -> Array:
	var pieces = []
	var base_speed = 150.0 + tile_size * 0.5  # 速度根据瓷砖大小调整
	
	for i in range(6):  # 增加碎片数量
		# 随机角度，不是均匀分布，更自然
		var angle = randf_range(0, PI * 2)
		var direction = Vector2(cos(angle), sin(angle))
		
		# 碎片大小基于瓷砖大小
		var piece_size = randf_range(tile_size * 0.08, tile_size * 0.15)
		
		# 速度方向加上随机偏移
		var speed = randf_range(base_speed * 0.8, base_speed * 1.2)
		var velocity = direction * speed
		
		# 随机偏移和重力
		velocity.x += randf_range(-40, 40)
		velocity.y -= randf_range(30, 80)  # 向上抛射
		
		pieces.append({
			"position": center,  # 从瓷砖中心开始
			"velocity": velocity,
			"scale": 1.0,
			"alpha": 1.0,
			"gravity": 400 + randf_range(-50, 100),  # 随机重力
			"timer": 0.0,
			"size": piece_size,
			"color": color,
			"rotation": randf_range(0, PI * 2),
			"rotation_speed": randf_range(-5, 5)
		})
	
	return pieces

func cleanup_old_tiles(target_count: int = 5000):
	if active_tiles.size() <= target_count:
		return
	
	var keys_to_remove = []
	var count = 0
	
	for key in active_tiles:
		if count >= active_tiles.size() - target_count:
			keys_to_remove.append(key)
		count += 1
	
	for key in keys_to_remove:
		active_tiles.erase(key)
	
	print("🧹 清理了 %d 个旧瓷砖，剩余 %d 个" % [keys_to_remove.size(), active_tiles.size()])

func clear_half_broken_tiles():
	var keys = broken_tiles.keys()
	var half = int(keys.size() / 2.0)  # 修复整数除法
	
	for i in range(min(half, keys.size())):
		broken_tiles.erase(keys[i])
	
	print("🚨 清理了 %d 个破碎动画" % min(half, keys.size()))
