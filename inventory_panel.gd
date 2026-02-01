extends CanvasLayer
# 物品面板UI - 直接修复版本

class_name InventoryPanel

@onready var inventory_system = $"../InventorySystem"

# 直接存储节点路径字符串，而不是引用
var full_inventory_panel_path = "../InventoryUI/FullInventoryPanel"
var color_picker_panel_path = "../InventoryUI/ColorPickerPanel"

var all_item_slots = []
var is_open = false

func _ready():
	print("📦 物品面板UI初始化 - 直接版本")
	layer = 200
	
	# 连接信号
	if inventory_system:
		inventory_system.inventory_changed.connect(_on_inventory_changed)
	
	print("✅ 物品面板UI初始化完成")
	
	# 确保面板初始隐藏
	var panel = get_node_or_null(full_inventory_panel_path)
	if panel:
		panel.visible = false
		print("📦 隐藏FullInventoryPanel")
	
	var color_picker = get_node_or_null(color_picker_panel_path)
	if color_picker:
		color_picker.visible = false
		print("🎨 隐藏ColorPickerPanel")

func _on_inventory_changed():
	# 如果面板是打开的，更新显示
	if is_open:
		update_all_items_display()

func update_all_items_display():
	var all_items_container = get_node_or_null(full_inventory_panel_path + "/ScrollContainer/VBoxContainer")
	if not all_items_container or not inventory_system:
		print("⚠️ 无法更新物品显示: 缺少容器或系统")
		return

	# 清空现有显示
	for child in all_items_container.get_children():
		child.queue_free()

	all_item_slots.clear()

	# 获取所有物品
	var all_items = inventory_system.get_all_items()
	print("📦 更新物品显示，共", all_items.size(), "个物品")

	# 显示每个物品
	for i in range(all_items.size()):
		var item = all_items[i]
		var item_slot = create_item_slot(i, item)
		all_items_container.add_child(item_slot)
		all_item_slots.append(item_slot)

func create_item_slot(item_index: int, item_data: Dictionary) -> Control:
	var slot = HBoxContainer.new()
	slot.custom_minimum_size = Vector2(380, 50)
	slot.name = "ItemSlot_%d" % item_index
	
	# 颜色预览
	var color_preview = ColorRect.new()
	color_preview.size = Vector2(40, 40)
	color_preview.color = item_data.color
	slot.add_child(color_preview)

	# 物品名称
	var name_label = Label.new()
	name_label.text = item_data.item_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(name_label)

	# 数量标签
	var count_label = Label.new()
	if not item_data.get("is_custom", false):
		count_label.text = str(item_data.count)
	else:
		count_label.text = "-"
	count_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(count_label)

	# 操作按钮容器
	var button_container = HBoxContainer.new()
	button_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	# 添加到快捷栏按钮
	var add_button = Button.new()
	add_button.text = "+"
	add_button.custom_minimum_size = Vector2(40, 40)
	add_button.pressed.connect(func(): _on_add_to_hotbar_pressed(item_index))
	button_container.add_child(add_button)

	# 删除按钮（仅限自定义物品）
	if item_data.get("is_custom", false):
		var delete_button = Button.new()
		delete_button.text = "×"
		delete_button.custom_minimum_size = Vector2(40, 40)
		delete_button.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
		delete_button.pressed.connect(func(): _on_delete_item_pressed(item_index))
		button_container.add_child(delete_button)

	slot.add_child(button_container)

	return slot

func _on_add_to_hotbar_pressed(item_index: int):
	print("🎒 请求添加物品到快捷栏", item_index)
	emit_signal("add_item_to_hotbar", item_index)

func _on_delete_item_pressed(item_index: int):
	print("🗑️ 请求删除物品", item_index)
	emit_signal("delete_item_requested", item_index)

func toggle_panel():
	var panel = get_node_or_null(full_inventory_panel_path)
	if not panel:
		print("⚠️ 物品面板: 找不到FullInventoryPanel节点")
		print("🔍 尝试的路径:", full_inventory_panel_path)
		# 尝试其他可能的路径
		var alternative_paths = [
			"../InventoryUI/FullInventoryPanel",
			"FullInventoryPanel",
			"../FullInventoryPanel"
		]
		
		for path in alternative_paths:
			panel = get_node_or_null(path)
			if panel:
				print("✅ 使用替代路径找到:", path)
				full_inventory_panel_path = path
				break
		
		if not panel:
			print("❌ 所有路径都找不到FullInventoryPanel")
			return false

	is_open = not is_open
	panel.visible = is_open

	if is_open:
		# 显示时更新所有物品列表
		update_all_items_display()
		print("📦 打开物品面板")
	else:
		print("📦 关闭物品面板")
	
	return is_open

func toggle_color_picker():
	var color_picker = get_node_or_null(color_picker_panel_path)
	if not color_picker:
		print("⚠️ 物品面板: 找不到ColorPickerPanel节点")
		return

	color_picker.visible = not color_picker.visible
	print("🎨 颜色选择器", "显示" if color_picker.visible else "隐藏")

func is_panel_open() -> bool:
	return is_open

func close_panel():
	is_open = false
	var panel = get_node_or_null(full_inventory_panel_path)
	if panel:
		panel.visible = false
	print("📦 关闭面板")

# 处理面板特定的输入
func process_panel_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				if is_open:
					close_panel()
					return true
	return false

# 信号定义
signal add_item_to_hotbar(item_index: int)
signal delete_item_requested(item_index: int)
