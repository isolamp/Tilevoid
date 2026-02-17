extends Node
class_name State

func Enter(): pass
func Exit(): pass
func Update(_delta:float): pass

func check_void_death(actor: CharacterBody2D, tile_grid) -> bool:
	if not actor.visible or not tile_grid: return false
	
	# cp 是角色中心（屏幕中心）
	var cp = actor.global_position
	
	# 调小 r 到 75px：这会让探测点更贴近角色视觉中心。
	# 当 160px 的瓷砖完全被 150px (r*2) 的探测范围移出时，才会判定死亡。
	var r = 75.0 
	
	# 9 点采样：形成一个紧凑的检测矩阵
	var check_points = [
		cp,                                     # 中心点
		cp + Vector2(r, r), cp + Vector2(-r, -r),  # 四角
		cp + Vector2(r, -r), cp + Vector2(-r, r),
		cp + Vector2(r, 0), cp + Vector2(-r, 0),   # 四边中点
		cp + Vector2(0, r), cp + Vector2(0, -r)
	]
	
	# 只要有一个采样点还在瓷砖范围内，就认为角色还没“彻底踩空”
	for p in check_points:
		var g_pos = tile_grid.world_to_grid(p)
		if tile_grid.has_tile_at(g_pos):
			return false 
	
	# 只有当贴图范围内所有探测点都进入虚空时，执行死亡逻辑
	return true
