extends Node2D

# 游戏主节点
@onready var tile_grid = $TileGrid
@onready var background = $Background
@onready var stars = $Stars

func _ready():
	print("🎮 游戏启动")
	print("🧱 当前瓷砖数量: ", tile_grid.get_active_tile_count())
	
	# 设置背景和星星的引用（如果需要）
	if background and background.has_method("set_tile_grid"):
		background.tile_grid = tile_grid
	if stars and stars.has_method("set_tile_grid"):
		stars.tile_grid = tile_grid

func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F2:
				# 清除所有瓷砖
				tile_grid.clear_all_tiles()
				print("🧹 清除所有瓷砖")
			KEY_F3:
				# 重置缩放
				tile_grid.reset_zoom()
			KEY_PLUS, KEY_EQUAL:
				# 放大
				tile_grid.zoom_in()
			KEY_MINUS:
				# 缩小
				tile_grid.zoom_out()
