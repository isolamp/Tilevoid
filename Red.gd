extends Node2D

# 敌人实例存储：grid_pos_key -> Catto_instance
var active_enemies = {}
var tile_grid = null

func _ready():
	name = "EnemyManager"
	# 等待一会确保 TileGrid 已经准备好
	call_deferred("_setup_reference")

func _setup_reference():
	tile_grid = get_tree().root.find_child("TileGrid", true, false)
	if not tile_grid:
		push_error("Red.gd: 找不到 TileGrid!")

func _process(_delta):
	if not tile_grid or not tile_grid.data_manager: return
	
	var active_tiles = tile_grid.data_manager.active_tiles
	
	# 1. 检查新增：遍历数据管理器中的所有瓷砖
	for key in active_tiles:
		if active_tiles[key] == "tile_1": # 红色瓷砖 ID
			if not active_enemies.has(key):
				_spawn_enemy_at(key)
	
	# 2. 检查删除：遍历当前敌人，看对应的瓷砖还在不在
	var to_remove = []
	for key in active_enemies:
		if not active_tiles.has(key) or active_tiles[key] != "tile_1":
			to_remove.append(key)
	
	for key in to_remove:
		_despawn_enemy(key)

func _spawn_enemy_at(key: String):
	var parts = key.split(",")
	var g_pos = Vector2i(int(parts[0]), int(parts[1]))
	
	var catto = CharacterBody2D.new()
	catto.set_script(load("res://Catto.gd"))
	catto.name = "Catto_" + key
	
	# 传递必要的引用
	add_child(catto)
	active_enemies[key] = catto
	
	# 初始位置对齐
	var world_pos = tile_grid.grid_to_world(g_pos) + (Vector2(16, 16) * tile_grid.scale.x)
	catto.global_position = world_pos
	catto.current_grid_pos = g_pos

func _despawn_enemy(key: String):
	if active_enemies.has(key):
		var enemy = active_enemies[key]
		if is_instance_valid(enemy):
			# 可以在这里加个消失特效
			enemy.queue_free()
		active_enemies.erase(key)
