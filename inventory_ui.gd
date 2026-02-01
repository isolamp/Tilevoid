extends CanvasLayer
# MC风格快捷栏UI - 优化性能版本

class_name InventoryUI

@onready var inventory_system = $"../InventorySystem"
@onready var hotbar_container = $HotbarContainer

var hotbar_slots = []  # 存储实际的槽位UI
var selected_slot_indicator = null
var hotbar_rect: Rect2 = Rect2()
var is_resizing = false  # 防抖标志

func _ready():
	print("🎒 MC风格快捷栏UI初始化")
	layer = 10  # 降低层级，避免性能问题
	
	# 初始化组件
	initialize_hotbar()
	
	# 连接信号
	if inventory_system:
		if inventory_system.has_signal("hotbar_changed"):
			inventory_system.hotbar_changed.connect(_on_hotbar_changed)
		if inventory_system.has_signal("selected_slot_changed"):
			inventory_system.selected_slot_changed.connect(_on_selected_slot_changed)
	
	print("✅ MC风格快捷栏UI初始化完成")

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
	
	# 创建选中指示器
	create_selection_indicator()
	
	# 初始调整位置
	adjust_hotbar_position()
	
	print("🎒 快捷栏UI初始化完成: 9个槽位")
	
	# 强制刷新显示
	_on_hotbar_changed()

func create_hotbar_slot(slot_index: int) -> Control:
	# 创建槽位容器 - 使用固定大小
	var slot_container = Control.new()
	slot_container.custom_minimum_size = Vector2(44, 44)
	slot_container.size = Vector2(44, 44)
	slot_container.name = "HotbarSlot_%d" % slot_index
	
	# 外部边框 - 深灰色
	var border = ColorRect.new()
	border.color = Color(0.15, 0.15, 0.15, 1.0)
	border.size = Vector2(44, 44)
	border.position = Vector2(0, 0)
	border.name = "Border"
	slot_container.add_child(border)
	
	# 内部背景 - 浅灰色
	var bg = ColorRect.new()
	bg.color = Color(0.25, 0.25, 0.25, 0.9)
	bg.size = Vector2(40, 40)
	bg.position = Vector2(2, 2)
	bg.name = "Background"
	slot_container.add_child(bg)
	
	# 颜色显示方块
	var color_display = ColorRect.new()
	color_display.name = "ColorDisplay"
	color_display.size = Vector2(36, 36)
	color_display.position = Vector2(4, 4)
	color_display.visible = false
	slot_container.add_child(color_display)
	
	# 特殊槽位的"..."标记
	if slot_index == 8:
		var dots_label = Label.new()
		dots_label.text = "..."
		dots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dots_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dots_label.size = Vector2(36, 36)
		dots_label.position = Vector2(4, 4)
		dots_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		dots_label.add_theme_font_size_override("font_size", 20)
		dots_label.name = "DotsLabel"
		slot_container.add_child(dots_label)
		
		# 特殊槽位样式
		bg.color = Color(0.3, 0.3, 0.3, 0.9)
		color_display.visible = true
		color_display.color = Color(0.35, 0.35, 0.35, 0.7)
	
	# 透明触摸区域
	var touch_area = ColorRect.new()
	touch_area.color = Color(0, 0, 0, 0)
	touch_area.size = Vector2(44, 44)
	touch_area.position = Vector2(0, 0)
	touch_area.name = "TouchArea"
	touch_area.mouse_filter = Control.MOUSE_FILTER_STOP
	slot_container.add_child(touch_area)
	
	# 连接点击事件
	touch_area.gui_input.connect(func(event): _on_hotbar_slot_input(slot_index, event))
	
	return slot_container

func create_selection_indicator():
	if selected_slot_indicator:
		selected_slot_indicator.queue_free()
	
	# 使用StyleBoxFlat创建边框
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color(0, 0, 0, 0)
	stylebox.border_color = Color(1, 1, 1, 1.0)
	stylebox.border_width_left = 2
	stylebox.border_width_top = 2
	stylebox.border_width_right = 2
	stylebox.border_width_bottom = 2
	
	selected_slot_indicator = Panel.new()
	selected_slot_indicator.name = "SelectionIndicator"
	selected_slot_indicator.size = Vector2(48, 48)
	selected_slot_indicator.add_theme_stylebox_override("panel", stylebox)
	selected_slot_indicator.visible = false
	
	hotbar_container.add_child(selected_slot_indicator)
	hotbar_container.move_child(selected_slot_indicator, 0)

func adjust_hotbar_position():
	if is_resizing:
		return
	
	is_resizing = true
	
	# 延迟执行，避免频繁调用
	await get_tree().create_timer(0.1).timeout
	
	if not get_viewport() or not is_inside_tree():
		is_resizing = false
		return
	
	var viewport_size = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0 or viewport_size.y <= 0:
		is_resizing = false
		return
	
	# 计算快捷栏总宽度
	var hotbar_width = 44 * 9
	var hotbar_height = 44
	
	# 计算位置：屏幕底部中央，上移一些
	var x_pos = (viewport_size.x - hotbar_width) / 2
	var y_pos = viewport_size.y - hotbar_height - 60
	
	# 确保不会超出屏幕
	x_pos = clamp(x_pos, 10, viewport_size.x - hotbar_width - 10)
	y_pos = clamp(y_pos, 10, viewport_size.y - hotbar_height - 10)
	
	hotbar_container.position = Vector2(x_pos, y_pos)
	
	# 重新计算触摸区域
	calculate_hotbar_rect()
	
	# 更新选中框位置
	update_selection_indicator()
	
	is_resizing = false

func calculate_hotbar_rect():
	if hotbar_slots.size() == 0:
		return
	
	var container_global_pos = hotbar_container.get_global_position()
	hotbar_rect = Rect2(
		container_global_pos,
		Vector2(44 * 9, 44)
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
				bg.color = Color(0.3, 0.3, 0.3, 0.9)
				if color_display:
					color_display.visible = true
					color_display.color = Color(0.35, 0.35, 0.35, 0.7)
				if dots_label:
					dots_label.visible = true
			else:
				if color_display:
					var item_color = item.get("color")
					if item_color:
						color_display.color = item_color
						color_display.visible = true
				bg.color = Color(0.25, 0.25, 0.25, 0.9)
				if dots_label:
					dots_label.visible = false
		else:
			if color_display:
				color_display.visible = false
			bg.color = Color(0.25, 0.25, 0.25, 0.9)
			if dots_label:
				dots_label.visible = false

func update_selection_indicator():
	if not selected_slot_indicator or not inventory_system:
		return
	
	var selected_index = inventory_system.get_selected_slot_index()
	if selected_index < hotbar_slots.size():
		var slot_container = hotbar_slots[selected_index]
		selected_slot_indicator.position = slot_container.position - Vector2(2, 2)
		selected_slot_indicator.visible = true

func _on_hotbar_changed():
	update_hotbar_display()

func _on_selected_slot_changed():
	update_selection_indicator()

func _on_hotbar_slot_input(slot_index: int, event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_show_touch_feedback(slot_index)
		_process_slot_click(slot_index)
		get_viewport().set_input_as_handled()
	
	if event is InputEventScreenTouch and event.pressed:
		_show_touch_feedback(slot_index)
		_process_slot_click(slot_index)
		get_viewport().set_input_as_handled()

func _show_touch_feedback(slot_index: int):
	if slot_index < hotbar_slots.size():
		var slot_container = hotbar_slots[slot_index]
		var border = slot_container.get_node("Border") as ColorRect
		
		if not border:
			return
		
		# 简单的点击反馈，不使用tween避免累积
		var original_color = border.color
		border.color = Color(0.4, 0.4, 0.4, 1.0)
		
		# 0.2秒后恢复颜色
		get_tree().create_timer(0.2).timeout.connect(func():
			if border and is_instance_valid(border):
				border.color = original_color
		)

func _process_slot_click(slot_index: int):
	emit_signal("hotbar_slot_clicked", slot_index)
	
	if slot_index != 8 and inventory_system:
		inventory_system.select_slot(slot_index)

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
				return true
			KEY_E:
				inventory_system.select_next_slot()
				return true
			KEY_Q:
				inventory_system.select_previous_slot()
				return true
	return false

# 屏幕大小变化时调整位置（带防抖）
func _notification(what):
	if what == NOTIFICATION_WM_SIZE_CHANGED and not is_resizing:
		call_deferred("adjust_hotbar_position")

# 信号定义
signal hotbar_slot_clicked(slot_index: int)
