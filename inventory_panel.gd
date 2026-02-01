extends CanvasLayer
# 完整物品面板UI - 独立的物品管理界面

class_name InventoryPanel

@onready var inventory_system = $"../InventorySystem"
@onready var full_inventory_panel = $"../InventoryUI/FullInventoryPanel"
@onready var all_items_container = $"../InventoryUI/FullInventoryPanel/ScrollContainer/VBoxContainer"
@onready var color_picker_panel = $"../InventoryUI/ColorPickerPanel"
@onready var add_color_button = $"../InventoryUI/FullInventoryPanel/AddColorButton"

var all_item_slots = []
var is_open = false

func _ready():
	print("📦 完整物品面板UI初始化")
	layer = 200  # 在快捷栏之上
	
	# 默认隐藏面板
	if full_inventory_panel:
		full_inventory_panel.visible = false
	if color_picker_panel:
		color_picker_panel.visible = false
	is_open = false
	
	# 连接信号
	if inventory_system:
		inventory_system.inventory_changed.connect(_on_inventory_changed)
	
	# 连接添加颜色按钮
	if add_color_button:
		add_color_button.pressed.connect(_on_add_color_button_pressed)
	
	print("✅ 完整物品面板UI初始化完成")

func _on_inventory_changed():
	# 如果面板是打开的，更新显示
	if is_open:
		update_all_items_display()
		print("📦 物品列表已更新")

func update_all_items_display():
	if not all_items_container or not inventory_system:
		return
	
	# 清空现有显示
	for child in all_items_container.get_children():
		child.queue_free()
	
	all_item_slots.clear()
	
	# 获取所有物品
	var all_items = inventory_system.get_all_items()
	
	print("📦 正在更新所有物品显示", all_items.size(), "个物品")
	
	# 显示每个物品
	for i in range(all_items.size()):
		var item = all_items[i]
		var item_slot = create_item_slot(i, item)
		all_items_container.add_child(item_slot)
		all_item_slots.append(item_slot)

func create_item_slot(item_index: int, item_data: Dictionary) -> Control:
	var slot = HBoxContainer.new()
	slot.custom_minimum_size = Vector2(200, 50)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	
	# 数量标签（如果是自定义物品不显示数量）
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
	add_button.custom_minimum_size = Vector2(30, 30)
	add_button.pressed.connect(func(): _on_add_to_hotbar_pressed(item_index))
	button_container.add_child(add_button)
	
	# 删除按钮（仅限自定义物品）
	if item_data.get("is_custom", false):
		var delete_button = Button.new()
		delete_button.text = "×"
		delete_button.custom_minimum_size = Vector2(30, 30)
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

func _on_add_color_button_pressed():
	print("🎨 添加颜色按钮被点击")
	toggle_color_picker()

func toggle_panel():
	if not full_inventory_panel:
		print("⚠️ 完整物品面板UI: 找不到FullInventoryPanel节点")
		return false
	
	is_open = not is_open
	full_inventory_panel.visible = is_open
	
	if is_open:
		# 显示时更新所有物品列表
		update_all_items_display()
		print("📦 打开完整物品面板")
	else:
		print("📦 关闭完整物品面板")
	
	return is_open

func toggle_color_picker():
	if not color_picker_panel:
		print("⚠️ 完整物品面板UI: 找不到ColorPickerPanel节点")
		return
	
	color_picker_panel.visible = not color_picker_panel.visible
	print("🎨 颜色选择器", "显示" if color_picker_panel.visible else "隐藏")

func is_panel_open() -> bool:
	return is_open

func close_panel():
	is_open = false
	if full_inventory_panel:
		full_inventory_panel.visible = false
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
