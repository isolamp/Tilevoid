extends CanvasLayer
# 快捷栏UI - 修复第9槽位和面板问题

class_name InventoryUI

@onready var inventory_system = $"../InventorySystem"
@onready var hotbar_container = $HotbarContainer

var hotbar_slots = []
var hotbar_rect: Rect2 = Rect2()
var current_selected_index = -1

func _ready():
	print("🎒 快捷栏UI初始化")
	layer = 10
	
	# 初始化组件
	initialize_hotbar()
	
	# 连接信号
	if inventory_system:
		if inventory_system.has_signal("hotbar_changed"):
			inventory_system.hotbar_changed.connect(_on_hotbar_changed)
		if inventory_system.has_signal("selected_slot_changed"):
			inventory_system.selected_slot_changed.connect(_on_selected_slot_changed)
	
	print("✅ 快捷栏UI初始化完成")

func initialize_hotbar():
	# 清空现有槽位
	for child in hotbar_container.get_children():
		child.queue_free()
	
	hotbar_slots.clear()
	
	# 设置HBoxContainer为无间隔
	hotbar_container.add_theme_constant_override("separation", 0)
	
	# 创建9个快捷栏槽位
	for i in range(9):
		var slot = create_hotbar_slot(i)
		hotbar_container.add_child(slot)
		hotbar_slots.append(slot)
	
	# 初始调整位置
	adjust_hotbar_position()
	
	print("🎒 快捷栏UI初始化完成: 9个槽位")
	
	# 强制刷新显示
	_on_hotbar_changed()

func create_hotbar_slot(slot_index: int) -> Control:
	# 创建槽位容器
	var slot_container = Control.new()
	slot_container.custom_minimum_size = Vector2(48, 48)
	slot_container.size = Vector2(48, 48)
	slot_container.name = "HotbarSlot_%d" % slot_index
	
	# 外部边框 - 默认深灰色
	var border = ColorRect.new()
	border.color = Color(0.2, 0.2, 0.2, 1.0)
	border.size = Vector2(48, 48)
	border.position = Vector2(0, 0)
	border.name = "Border"
	slot_container.add_child(border)
	
	# 内部背景
	var bg = ColorRect.new()
	bg.color = Color(0.3, 0.3, 0.3, 0.9)
	bg.size = Vector2(44, 44)
	bg.position = Vector2(2, 2)
	bg.name = "Background"
	slot_container.add_child(bg)
	
	# 颜色显示方块
	var color_display = ColorRect.new()
	color_display.name = "ColorDisplay"
	color_display.size = Vector2(40, 40)
	color_display.position = Vector2(4, 4)
	color_display.visible = false
	slot_container.add_child(color_display)
	
	# 特殊槽位的"..."标记
	if slot_index == 8:
		var dots_label = Label.new()
		dots_label.text = "..."
		dots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dots_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dots_label.size = Vector2(40, 40)
		dots_label.position = Vector2(4, 4)
		dots_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		dots_label.add_theme_font_size_override("font_size", 24)
		dots_label.name = "DotsLabel"
		slot_container.add_child(dots_label)
		
		# 特殊槽位样式
		bg.color = Color(0.35, 0.35, 0.35, 0.9)
		color_display.visible = true
		color_display.color = Color(0.4, 0.4, 0.4, 0.7)
	
	# 透明触摸区域
	var touch_area = ColorRect.new()
	touch_area.color = Color(0, 0, 0, 0)
	touch_area.size = Vector2(48, 48)
	touch_area.position = Vector2(0, 0)
	touch_area.name = "TouchArea"
	touch_area.mouse_filter = Control.MOUSE_FILTER_STOP
	slot_container.add_child(touch_area)
	
	# 连接点击事件
	touch_area.gui_input.connect(func(event): _on_hotbar_slot_input(slot_index, event))
	
	return slot_container

func adjust_hotbar_position():
	# 获取视口大小
	var viewport = get_viewport()
	if not viewport:
		return
	
	var viewport_size = viewport.get_visible_rect().size
	if viewport_size.x <= 0 or viewport_size.y <= 0:
		return
	
	# 计算快捷栏总宽度（9个槽位 * 48像素）
	var hotbar_width = 48 * 9
	var hotbar_height = 48
	
	# 计算位置：屏幕底部中央
	var x_pos = (viewport_size.x - hotbar_width) / 2
	var y_pos = viewport_size.y - hotbar_height - 40
	
	# 确保不会超出屏幕
	x_pos = clamp(x_pos, 10, viewport_size.x - hotbar_width - 10)
	y_pos = clamp(y_pos, 10, viewport_size.y - hotbar_height - 10)
	
	hotbar_container.position = Vector2(x_pos, y_pos)
	
	# 重新计算触摸区域
	calculate_hotbar_rect()

func calculate_hotbar_rect():
	if hotbar_slots.size() == 0:
		return
	
	var container_global_pos = hotbar_container.get_global_position()
	hotbar_rect = Rect2(
		container_global_pos,
		Vector2(48 * 9, 48)
	)
	
	# 扩展触摸区域
	hotbar_rect = hotbar_rect.grow(10)

func update_hotbar_display():
	if not inventory_system:
		return
	
	var hotbar_items = inventory_system.get_hotbar()
	
	for i in range(min(hotbar_slots.size(), hotbar_items.size())):
		var slot_container = hotbar_slots[i]
		var color_display = slot_container.get_node("ColorDisplay") as ColorRect
		var bg = slot_container.get_node("Background") as ColorRect
		var dots_label = slot_container.get_node_or_null("DotsLabel") as Label
		
		var item = hotbar_items[i]
		
		if item:
			if item.get("is_special", false):
				# 特殊槽位
				bg.color = Color(0.35, 0.35, 0.35, 0.9)
				if color_display:
					color_display.visible = true
					color_display.color = Color(0.4, 0.4, 0.4, 0.7)
				if dots_label:
					dots_label.visible = true
			else:
				# 正常物品槽位 - 显示颜色
				if color_display:
					var item_color = item.get("color")
					if item_color:
						color_display.color = item_color
						color_display.visible = true
				bg.color = Color(0.3, 0.3, 0.3, 0.9)
				if dots_label:
					dots_label.visible = false
		else:
			# 空槽位
			if color_display:
				color_display.visible = false
			bg.color = Color(0.3, 0.3, 0.3, 0.9)
			if dots_label:
				dots_label.visible = false

func update_selection_indicator():
	if not inventory_system:
		return
	
	var selected_index = inventory_system.get_selected_slot_index()
	
	# 如果选中索引没有变化，直接返回
	if selected_index == current_selected_index:
		return
	
	print("🔄 更新选中槽位: 从", current_selected_index, " 到", selected_index)
	
	# 重置之前选中的槽位边框颜色
	if current_selected_index >= 0 and current_selected_index < hotbar_slots.size():
		var previous_slot = hotbar_slots[current_selected_index]
		var previous_border = previous_slot.get_node("Border") as ColorRect
		if previous_border:
			previous_border.color = Color(0.2, 0.2, 0.2, 1.0)  # 恢复默认深灰色
			print("🔄 恢复槽位", current_selected_index, "的边框颜色")
	
	# 更新当前选中的槽位边框颜色
	if selected_index >= 0 and selected_index < hotbar_slots.size():
		var current_slot = hotbar_slots[selected_index]
		var current_border = current_slot.get_node("Border") as ColorRect
		if current_border:
			current_border.color = Color(1, 1, 1, 1.0)  # 设置为白色边框
			print("✅ 设置槽位", selected_index, "的边框为白色")
			
			# 检查是否是第9个槽位
			if selected_index == 8:
				print("🎯 第9个槽位(特殊槽位)已被选中")
	
	# 更新当前选中索引
	current_selected_index = selected_index

func _on_hotbar_changed():
	update_hotbar_display()

func _on_selected_slot_changed():
	update_selection_indicator()

func _on_hotbar_slot_input(slot_index: int, event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("🖱️ 点击槽位:", slot_index)
		_process_slot_click(slot_index)
		get_viewport().set_input_as_handled()
	
	if event is InputEventScreenTouch and event.pressed:
		print("👆 触摸槽位:", slot_index)
		_process_slot_click(slot_index)
		get_viewport().set_input_as_handled()

func _process_slot_click(slot_index: int):
	print("🎯 处理槽位点击:", slot_index)
	emit_signal("hotbar_slot_clicked", slot_index)
	
	# 对于所有槽位（包括第9个），都调用select_slot来触发选中反馈
	if inventory_system:
		print("📞 调用inventory_system.select_slot(", slot_index, ")")
		inventory_system.select_slot(slot_index)

# 窗口大小变化时调整位置
func _notification(what):
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		call_deferred("adjust_hotbar_position")

# 外部接口
func is_point_in_hotbar_area(point: Vector2) -> bool:
	return hotbar_rect.has_point(point)

func get_hotbar_global_rect() -> Rect2:
	return hotbar_rect

func process_hotbar_input(event: InputEvent) -> bool:
	if not inventory_system:
		return false
	
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				var slot_index = event.keycode - KEY_1
				inventory_system.select_slot(slot_index)
				return true
			KEY_9:
				emit_signal("hotbar_slot_clicked", 8)
				inventory_system.select_slot(8)  # 也选择第9个槽位
				return true
			KEY_E:
				inventory_system.select_next_slot()
				return true
			KEY_Q:
				inventory_system.select_previous_slot()
				return true
	return false

# 信号定义
signal hotbar_slot_clicked(slot_index: int)
