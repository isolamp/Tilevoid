extends Node
# MC式物品栏系统

class_name InventorySystem

# 基础颜色瓷砖类型
enum TileType {
	WHITE,
	RED,
	ORANGE,
	YELLOW,
	GREEN,
	CYAN,
	BLUE,
	PURPLE,
	PINK,
	CUSTOM
}

# 基础颜色映射
var base_colors = {
	TileType.WHITE: Color(0.95, 0.95, 0.95, 1.0),    # 白色
	TileType.RED: Color(0.95, 0.5, 0.5, 1.0),       # 红色
	TileType.ORANGE: Color(0.95, 0.7, 0.4, 1.0),    # 橙色
	TileType.YELLOW: Color(0.95, 0.95, 0.5, 1.0),   # 黄色
	TileType.GREEN: Color(0.5, 0.95, 0.5, 1.0),     # 绿色
	TileType.CYAN: Color(0.5, 0.95, 0.95, 1.0),     # 青色
	TileType.BLUE: Color(0.5, 0.6, 0.95, 1.0),      # 蓝色
	TileType.PURPLE: Color(0.7, 0.5, 0.95, 1.0),    # 紫色
	TileType.PINK: Color(0.95, 0.5, 0.8, 1.0),      # 粉色
}

# 自定义颜色存储
var custom_colors = []  # 数组存储自定义颜色

# 快捷栏（9个槽位）
var hotbar_slots = []
var hotbar_selected_index = 0  # 当前选中的快捷栏槽位

# 所有物品的完整列表
var all_items = []

# 信号
signal hotbar_changed
signal inventory_changed
signal selected_slot_changed

func _ready():
	print("🎒 物品栏系统初始化")
	
	# 初始化快捷栏
	initialize_hotbar()
	
	# 初始化所有物品列表
	initialize_all_items()

func initialize_hotbar():
	# 快捷栏有9个槽位
	hotbar_slots = []
	
	# 前8个槽位填充8种基础颜色
	for i in range(8):
		var tile_type = TileType.values()[i]
		var item = {
			"type": tile_type,
			"item_name": TileType.keys()[i].to_lower(),  # 改名避免冲突
			"color": base_colors[tile_type],
			"count": 64,  # MC标准堆叠数量
			"is_custom": false
		}
		hotbar_slots.append(item)
	
	# 第9个槽位设置为"..."特殊槽位，用于打开全部物品面板
	hotbar_slots.append({
		"type": null,
		"item_name": "...",
		"color": Color(0.3, 0.3, 0.3, 0.5),
		"count": 0,
		"is_custom": false,
		"is_special": true
	})
	
	print("🎒 快捷栏初始化完成:", hotbar_slots.size(), "个槽位")

func initialize_all_items():
	all_items = []
	
	# 添加所有基础颜色
	for tile_type in TileType.values():
		if tile_type != TileType.CUSTOM:
			var item = {
				"type": tile_type,
				"item_name": TileType.keys()[tile_type].to_lower(),  # 改名避免冲突
				"color": base_colors[tile_type],
				"count": 64,
				"is_custom": false,
				"in_hotbar": tile_type < 8  # 前8个在快捷栏中
			}
			all_items.append(item)
	
	print("🎒 所有物品列表初始化完成:", all_items.size(), "种物品")

# 获取当前选中的物品
func get_selected_item():
	if hotbar_selected_index < hotbar_slots.size():
		return hotbar_slots[hotbar_selected_index]
	return null

# 获取当前选中的颜色
func get_selected_color():
	var item = get_selected_item()
	if item and not item.get("is_special", false):
		return item.color
	return Color(0.95, 0.95, 0.95, 1.0)  # 默认白色

# 切换快捷栏选中槽位
func select_slot(index: int):
	if index >= 0 and index < hotbar_slots.size():
		hotbar_selected_index = index
		var item = get_selected_item()
		print("🎒 切换到槽位", index, ":", item.item_name if item else "空")
		selected_slot_changed.emit()
		return true
	return false

# 切换下一个槽位
func select_next_slot():
	var new_index = (hotbar_selected_index + 1) % hotbar_slots.size()
	return select_slot(new_index)

# 切换上一个槽位
func select_previous_slot():
	var new_index = (hotbar_selected_index - 1 + hotbar_slots.size()) % hotbar_slots.size()
	return select_slot(new_index)

# 添加自定义颜色（修复参数名冲突）
func add_custom_color(color: Color, custom_name: String = "custom"):
	var item = {
		"type": TileType.CUSTOM,
		"item_name": custom_name,  # 使用不同的参数名
		"color": color,
		"count": 64,
		"is_custom": true,
		"in_hotbar": false
	}
	
	all_items.append(item)
	custom_colors.append(color)
	
	print("🎨 添加自定义颜色:", custom_name, color)
	inventory_changed.emit()
	
	return all_items.size() - 1  # 返回物品索引

# 删除物品
func remove_item(item_index: int):
	if item_index >= 0 and item_index < all_items.size():
		var item = all_items[item_index]
		
		# 从快捷栏中移除（如果存在）
		for i in range(hotbar_slots.size()):
			if hotbar_slots[i] == item:
				# 如果是特殊槽位，不清空
				if not hotbar_slots[i].get("is_special", false):
					hotbar_slots[i] = null
		
		# 从所有物品中移除
		all_items.remove_at(item_index)
		
		print("🗑️ 删除物品:", item.item_name)
		inventory_changed.emit()
		hotbar_changed.emit()
		
		return true
	return false

# 将物品添加到快捷栏
func add_to_hotbar(item_index: int, slot_index: int):
	if item_index >= 0 and item_index < all_items.size() and slot_index >= 0 and slot_index < hotbar_slots.size():
		# 检查目标槽位是否是特殊槽位
		if hotbar_slots[slot_index].get("is_special", false):
			print("⚠️ 不能将物品放置在特殊槽位")
			return false
		
		hotbar_slots[slot_index] = all_items[item_index]
		print("🎒 添加物品到快捷栏槽位", slot_index)
		hotbar_changed.emit()
		return true
	return false

# 从快捷栏移除物品
func remove_from_hotbar(slot_index: int):
	if slot_index >= 0 and slot_index < hotbar_slots.size():
		# 检查目标槽位是否是特殊槽位
		if hotbar_slots[slot_index].get("is_special", false):
			print("⚠️ 不能从特殊槽位移除物品")
			return false
		
		hotbar_slots[slot_index] = null
		print("🎒 从快捷栏移除槽位", slot_index)
		hotbar_changed.emit()
		return true
	return false

# 交换快捷栏物品
func swap_hotbar_items(slot_a: int, slot_b: int):
	if slot_a >= 0 and slot_a < hotbar_slots.size() and slot_b >= 0 and slot_b < hotbar_slots.size():
		# 检查是否涉及特殊槽位
		if hotbar_slots[slot_a].get("is_special", false) or hotbar_slots[slot_b].get("is_special", false):
			print("⚠️ 不能交换特殊槽位")
			return false
		
		var temp = hotbar_slots[slot_a]
		hotbar_slots[slot_a] = hotbar_slots[slot_b]
		hotbar_slots[slot_b] = temp
		print("🔄 交换快捷栏槽位", slot_a, "和", slot_b)
		hotbar_changed.emit()
		return true
	return false

# 获取所有物品（用于完整物品面板）
func get_all_items():
	return all_items

# 获取快捷栏
func get_hotbar():
	return hotbar_slots

# 获取当前选中槽位索引
func get_selected_slot_index():
	return hotbar_selected_index

# 获取特殊槽位索引（最后一个槽位）
func get_special_slot_index():
	return hotbar_slots.size() - 1
