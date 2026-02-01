extends Node
# 物品栏系统 - 修复版本

class_name InventorySystem

# 基础颜色物品（低饱和度）
var base_items = []
# 自定义颜色物品
var custom_items = []
# 快捷栏物品
var hotbar = []
# 当前选中的快捷栏槽位
var selected_slot = 0

func _ready():
	print("🎒 物品栏系统初始化")
	initialize_items()
	initialize_hotbar()
	print("✅ 物品栏系统初始化完成")

func initialize_items():
	# 清空数组
	base_items.clear()
	custom_items.clear()
	
	# 定义8种基础颜色（低饱和度）
	var base_colors = [
		{"item_name": "白色", "color": Color(0.95, 0.95, 0.95, 1.0), "count": 64},
		{"item_name": "浅红色", "color": Color(0.85, 0.6, 0.6, 1.0), "count": 64},
		{"item_name": "浅绿色", "color": Color(0.6, 0.85, 0.6, 1.0), "count": 64},
		{"item_name": "浅蓝色", "color": Color(0.6, 0.6, 0.85, 1.0), "count": 64},
		{"item_name": "浅黄色", "color": Color(0.9, 0.9, 0.6, 1.0), "count": 64},
		{"item_name": "浅紫色", "color": Color(0.8, 0.6, 0.8, 1.0), "count": 64},
		{"item_name": "浅青色", "color": Color(0.6, 0.8, 0.8, 1.0), "count": 64},
		{"item_name": "浅橙色", "color": Color(0.9, 0.7, 0.5, 1.0), "count": 64}
	]
	
	# 初始化基础颜色物品
	for color_data in base_colors:
		base_items.append({
			"item_name": color_data.item_name,
			"color": color_data.color,
			"count": color_data.count,
			"is_custom": false
		})
	
	print("🎨 初始化", base_items.size(), "种基础颜色")

func initialize_hotbar():
	# 创建9个槽位的快捷栏
	hotbar.clear()
	for i in range(9):
		if i < base_items.size():
			# 前8个槽位放入基础颜色
			hotbar.append(base_items[i].duplicate())
		else:
			# 第9个槽位是特殊槽位
			hotbar.append({
				"item_name": "...",
				"color": Color(0.4, 0.4, 0.4, 0.7),
				"is_special": true
			})
	
	print("🎒 初始化快捷栏:", hotbar.size(), "个槽位")
	hotbar_changed.emit()

func get_all_items() -> Array:
	# 返回所有物品：基础颜色 + 自定义颜色
	var all_items = []
	all_items.append_array(base_items)
	all_items.append_array(custom_items)
	return all_items

func get_hotbar() -> Array:
	return hotbar

func get_selected_slot_index() -> int:
	return selected_slot

func get_selected_item():
	if selected_slot >= 0 and selected_slot < hotbar.size():
		return hotbar[selected_slot]
	return null

func get_selected_color() -> Color:
	var item = get_selected_item()
	if item and item.has("color"):
		return item.color
	return Color.WHITE

func select_slot(slot_index: int):
	if slot_index >= 0 and slot_index < hotbar.size():
		# 检查是否是特殊槽位，特殊槽位不能被选中
		if hotbar[slot_index].get("is_special", false):
			print("⚠️ 不能选择特殊槽位")
			return
		
		selected_slot = slot_index
		print("🎯 选择快捷栏槽位", slot_index)
		selected_slot_changed.emit()

func select_next_slot():
	var next_slot = (selected_slot + 1) % hotbar.size()
	# 跳过特殊槽位
	if hotbar[next_slot].get("is_special", false):
		next_slot = (next_slot + 1) % hotbar.size()
	select_slot(next_slot)

func select_previous_slot():
	var prev_slot = (selected_slot - 1 + hotbar.size()) % hotbar.size()
	# 跳过特殊槽位
	if hotbar[prev_slot].get("is_special", false):
		prev_slot = (prev_slot - 1 + hotbar.size()) % hotbar.size()
	select_slot(prev_slot)

func add_to_hotbar(item_index: int, hotbar_slot: int):
	var all_items = get_all_items()
	if item_index >= 0 and item_index < all_items.size():
		if hotbar_slot >= 0 and hotbar_slot < hotbar.size():
			# 检查目标槽位是否是特殊槽位
			if hotbar[hotbar_slot].get("is_special", false):
				print("⚠️ 不能替换特殊槽位")
				return
			
			hotbar[hotbar_slot] = all_items[item_index].duplicate()
			print("✅ 添加到快捷栏槽位", hotbar_slot)
			hotbar_changed.emit()

func add_custom_color(color: Color, color_name: String = "自定义颜色"):
	var custom_item = {
		"item_name": color_name,
		"color": color,
		"is_custom": true
	}
	custom_items.append(custom_item)
	print("🎨 添加自定义颜色:", color_name, color)
	
	# 如果快捷栏有特殊槽位，可以自动添加
	hotbar_changed.emit()

func update_custom_color(item_index: int, new_color: Color):
	var all_items = get_all_items()
	if item_index >= 0 and item_index < all_items.size():
		var item = all_items[item_index]
		if item.get("is_custom", false):
			# 找到在custom_items中的实际索引
			var base_count = base_items.size()
			if item_index >= base_count:
				var custom_index = item_index - base_count
				if custom_index < custom_items.size():
					custom_items[custom_index].color = new_color
					print("🎨 更新自定义颜色:", custom_index, " -> ", new_color)
					
					# 更新快捷栏中对应的物品
					for i in range(hotbar.size()):
						var hotbar_item = hotbar[i]
						if hotbar_item.get("is_custom", false) and hotbar_item.get("item_name") == item.item_name:
							hotbar[i].color = new_color
					
					hotbar_changed.emit()

func remove_item(item_index: int):
	var all_items = get_all_items()
	if item_index >= 0 and item_index < all_items.size():
		var item = all_items[item_index]
		if item.get("is_custom", false):
			# 找到在custom_items中的实际索引
			var base_count = base_items.size()
			if item_index >= base_count:
				var custom_index = item_index - base_count
				if custom_index < custom_items.size():
					var removed_item = custom_items[custom_index]
					custom_items.remove_at(custom_index)
					print("🗑️ 删除自定义颜色:", removed_item.item_name)
					
					# 从快捷栏中移除该物品（如果存在）
					for i in range(hotbar.size()):
						var hotbar_item = hotbar[i]
						if hotbar_item.get("is_custom", false) and hotbar_item.get("item_name") == removed_item.item_name:
							# 替换为第一个基础颜色（白色）
							hotbar[i] = base_items[0].duplicate()
					
					hotbar_changed.emit()

# 信号定义
signal hotbar_changed
signal selected_slot_changed
