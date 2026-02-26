extends Node
class_name State

func Enter(): pass
func Exit(): pass
func Update(_delta:float): pass

func check_void_death(actor: CharacterBody2D, tile_grid) -> bool:
	if not actor.visible or not tile_grid: return false
	
	var cp = actor.global_position
	
	# --- 增加容错度的非对称探测 ---
	# 增大这些数值会让探测点往身体边缘“推”。
	# 点离中心越远，角色就需要位移更多才会让所有点落入虚空。
	var off = {
		"up":    50.0,  # 增大：让头顶更靠近边缘才死
		"down":  55.0,  # 增大：让脚底更踩实
		"left":  40.0,  # 增大：解决左右太窄的问题
		"right": 35.0   # 增大：针对你说的右边死太快，稍微往外扩
	}
	
	# 采样矩阵
	var check_points = [
		cp,                                             # 中心
		cp + Vector2(0, -off.up),                       # 正上
		cp + Vector2(0, off.down),                      # 正下
		cp + Vector2(-off.left, 0),                     # 正左
		cp + Vector2(off.right, 0),                     # 正右
		cp + Vector2(off.right * 0.8, -off.up * 0.8),   # 右上
		cp + Vector2(-off.left * 0.8, -off.up * 0.8),   # 左上
		cp + Vector2(off.right * 0.8, off.down * 0.8),  # 右下
		cp + Vector2(-off.left * 0.8, off.down * 0.8)   # 左下
	]
	
	for p in check_points:
		var g_pos = tile_grid.world_to_grid(p)
		if tile_grid.has_tile_at(g_pos):
			# 只要有一个探测点还在砖上，就判定存活
			return false
	
	# 所有点都离开瓷砖，判定死亡
	return true
