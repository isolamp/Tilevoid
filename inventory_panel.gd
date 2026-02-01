extends CanvasLayer
# 物品面板UI - 大触摸区域版本

class_name InventoryPanel

@onready var inventory_system = $"../InventorySystem"
@onready var full_inventory_panel = $"../InventoryUI/FullInventoryPanel"
@onready var panel_background = $"../InventoryUI/PanelBackground"

var is_open = false

func _ready():
	print("📦 物品面板UI初始化")
	layer = 200
	
	if full_inventory_panel:
		# 确保面板初始隐藏
		full_inventory_panel.visible = false
		
		# 确保背景初始隐藏
		panel_background.visible = false
		
		# 连接关闭按钮信号
		var close_button_container = full_inventory_panel.get_node_or_null("CloseButtonContainer")
		if close_button_container:
			var close_button = close_button_container.get_node_or_null("CloseButton")
			if close_button:
				close_button.pressed.connect(_on_close_button_pressed)
				print("🔗 关闭按钮已连接")
		
		# 连接背景点击事件
		panel_background.gui_input.connect(_on_background_input)
		
		print("📦 初始隐藏FullInventoryPanel")
	else:
		print("❌ 找不到FullInventoryPanel")
	
	print("✅ 物品面板UI初始化完成")

func toggle_panel() -> bool:
	if not full_inventory_panel or not panel_background:
		print("❌ 无法打开面板：找不到必要节点")
		return false
	
	is_open = not is_open
	full_inventory_panel.visible = is_open
	panel_background.visible = is_open
	
	if is_open:
		print("📦 打开物品面板")
		# 打开时更新物品显示
		update_items_display()
	else:
		print("📦 关闭物品面板")
	
	return is_open

func _on_background_input(event):
	# 当点击背景时关闭面板
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("🖱️ 点击背景，关闭面板")
		toggle_panel()
		get_viewport().set_input_as_handled()
	
	if event is InputEventScreenTouch and event.pressed:
		print("👆 触摸背景，关闭面板")
		toggle_panel()
		get_viewport().set_input_as_handled()

func update_items_display():
	if not full_inventory_panel or not inventory_system:
		return
	
	var scroll_container = full_inventory_panel.get_node_or_null("ScrollContainer")
	if not scroll_container:
		print("⚠️ 找不到ScrollContainer")
		return
	
	var vbox = scroll_container.get_node_or_null("VBoxContainer")
	if not vbox:
		print("⚠️ 找不到VBoxContainer")
		return
	
	# 清空现有内容
	for child in vbox.get_children():
		child.queue_free()
	
	# 获取所有物品
	var all_items = inventory_system.get_all_items()
	print("📦 显示所有物品，共", all_items.size(), "个")
	
	# 创建网格容器
	var grid_container = GridContainer.new()
	grid_container.columns = 4  # 每行4个物品，因为面板更宽了
	grid_container.custom_minimum_size = Vector2(480, 0)
	grid_container.add_theme_constant_override("h_separation", 15)
	grid_container.add_theme_constant_override("v_separation", 15)
	vbox.add_child(grid_container)
	
	# 显示每个物品
	for i in range(all_items.size()):
		var item = all_items[i]
		var item_slot = create_item_slot(i, item)
		grid_container.add_child(item_slot)
	
	# 如果物品数量不是4的倍数，添加空位使布局美观
	var remainder = all_items.size() % 4
	if remainder > 0:
		for i in range(4 - remainder):
			var empty_slot = Control.new()
			empty_slot.custom_minimum_size = Vector2(100, 100)
			grid_container.add_child(empty_slot)

func create_item_slot(item_index: int, item_data: Dictionary) -> Control:
	# 创建物品槽位容器
	var slot_container = Control.new()
	slot_container.custom_minimum_size = Vector2(100, 120)
	slot_container.name = "ItemSlot_%d" % item_index
	
	# 槽位背景
	var slot_bg = ColorRect.new()
	slot_bg.color = Color(0.3, 0.3, 0.3, 0.9)
	slot_bg.size = Vector2(96, 96)
	slot_bg.position = Vector2(2, 2)
	slot_bg.name = "SlotBackground"
	slot_container.add_child(slot_bg)
	
	# 槽位边框
	var slot_border = ColorRect.new()
	slot_border.color = Color(0.5, 0.5, 0.5, 1.0)
	slot_border.size = Vector2(100, 100)
	slot_border.position = Vector2(0, 0)
	slot_border.name = "SlotBorder"
	slot_container.add_child(slot_border)
	
	# 颜色方块（物品图标）
	var color_block = ColorRect.new()
	color_block.color = item_data.color
	color_block.size = Vector2(80, 80)
	color_block.position = Vector2(10, 10)
	color_block.name = "ColorBlock"
	slot_container.add_child(color_block)
	
	# 物品名称标签
	var name_label = Label.new()
	name_label.text = item_data.item_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.size = Vector2(100, 20)
	name_label.position = Vector2(0, 100)
	name_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.name = "ItemName"
	slot_container.add_child(name_label)
	
	# 扩大触摸区域
	var touch_area = ColorRect.new()
	touch_area.color = Color(0, 0, 0, 0)
	touch_area.size = Vector2(120, 120)  # 比视觉区域大20像素
	touch_area.position = Vector2(-10, -10)  # 向外扩展
	touch_area.name = "TouchArea"
	touch_area.mouse_filter = Control.MOUSE_FILTER_STOP
	slot_container.add_child(touch_area)
	
	# 连接点击事件
	touch_area.gui_input.connect(func(event): _on_item_slot_input(item_index, event))
	
	return slot_container

func _on_item_slot_input(item_index: int, event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("🖱️ 点击物品:", item_index)
		_on_add_to_hotbar_pressed(item_index)
		get_viewport().set_input_as_handled()
	
	if event is InputEventScreenTouch and event.pressed:
		print("👆 触摸物品:", item_index)
		_on_add_to_hotbar_pressed(item_index)
		get_viewport().set_input_as_handled()

func _on_add_to_hotbar_pressed(item_index: int):
	print("🎒 请求添加物品到快捷栏:", item_index)
	emit_signal("add_item_to_hotbar", item_index)

func _on_close_button_pressed():
	print("❌ 关闭按钮被点击")
	toggle_panel()

# 处理面板输入
func process_panel_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE and is_open:
			toggle_panel()
			return true
	return false

# 信号定义
signal add_item_to_hotbar(item_index: int)
