extends ColorRect

var tile_types = null
var inventory_ref = null
var grid_container: GridContainer
var scroll_container: ScrollContainer
var slot_size = 72

func _ready():
    # 1. 背景层：全屏半透明磨砂感
    color = Color(0, 0, 0, 0.4)
    anchors_preset = Control.PRESET_FULL_RECT
    visible = false
    
    # 2. 主面板：居中的 UI 框
    var main_panel = PanelContainer.new()
    var sb = StyleBoxFlat.new()
    sb.bg_color = Color(0.12, 0.12, 0.14, 0.95) # 深灰色背景
    sb.set_corner_radius_all(12) # 圆角
    sb.set_border_width_all(2)
    sb.border_color = Color(0.3, 0.3, 0.3) # 边框
    sb.shadow_size = 20
    sb.shadow_color = Color(0, 0, 0, 0.5)
    main_panel.add_theme_stylebox_override("panel", sb)
    
    # 设置面板大小和位置
    main_panel.custom_minimum_size = Vector2(500, 450)
    main_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    add_child(main_panel)

    # 3. 内部边距容器
    var margin_container = MarginContainer.new()
    margin_container.add_theme_constant_override("margin_top", 20)
    margin_container.add_theme_constant_override("margin_bottom", 20)
    margin_container.add_theme_constant_override("margin_left", 20)
    margin_container.add_theme_constant_override("margin_right", 20)
    main_panel.add_child(margin_container)

    # 4. 垂直布局（标题 + 滚动列表）
    var vbox = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 15)
    margin_container.add_child(vbox)

    # 标题
    var label = Label.new()
    label.text = "SELECT BLOCK"
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 20)
    label.add_theme_color_override("font_color", Color.GOLD)
    vbox.add_child(label)

    # 5. 滚动区域
    scroll_container = ScrollContainer.new()
    scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
    # 隐藏横向滚动条
    scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vbox.add_child(scroll_container)
    
    # 6. 网格布局
    grid_container = GridContainer.new()
    grid_container.columns = 5 # 默认 5 列
    grid_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    grid_container.add_theme_constant_override("h_separation", 12)
    grid_container.add_theme_constant_override("v_separation", 12)
    scroll_container.add_child(grid_container)

func update_menu(tt, inv):
    tile_types = tt
    inventory_ref = inv
    
    # 动态调整列数
    var view_width = get_viewport_rect().size.x
    grid_container.columns = 4 if view_width < 800 else 6

    for child in grid_container.get_children():
        child.queue_free()
        
    var all_ids = tile_types.get_all_tile_ids()
    
    for id in all_ids:
        var btn = Button.new()
        btn.custom_minimum_size = Vector2(slot_size, slot_size)
        
        # 自定义按钮样式
        var normal_sb = StyleBoxFlat.new()
        normal_sb.bg_color = Color(0.2, 0.2, 0.22)
        normal_sb.set_corner_radius_all(6)
        normal_sb.set_border_width_all(1)
        normal_sb.border_color = Color(0.4, 0.4, 0.4)
        
        var hover_sb = normal_sb.duplicate()
        hover_sb.bg_color = Color(0.3, 0.3, 0.35)
        hover_sb.border_color = Color.GOLD
        
        btn.add_theme_stylebox_override("normal", normal_sb)
        btn.add_theme_stylebox_override("hover", hover_sb)
        btn.add_theme_stylebox_override("pressed", hover_sb)

        # 图标渲染
        var icon_margin = MarginContainer.new()
        icon_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        icon_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon_margin.add_theme_constant_override("margin_all", 8)
        btn.add_child(icon_margin)

        var icon = ColorRect.new()
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.color = tile_types.get_color_by_id(id)
        icon_margin.add_child(icon)
        
        # 边框装饰
        var border = ReferenceRect.new()
        border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        border.border_color = tile_types.get_border_by_id(id)
        border.border_width = 2
        border.editor_only = false
        icon.add_child(border)

        btn.pressed.connect(_on_item_selected.bind(id))
        grid_container.add_child(btn)

func _on_item_selected(id):
    if inventory_ref and inventory_ref.tile_grid:
        inventory_ref.tile_grid.set_current_tile_type_id(id)
        print("📋 已选: ", id)
    visible = false

# 解决小窗点击背景不关闭菜单的问题（点击背景关闭）
func _gui_input(event):
    if event is InputEventMouseButton and event.pressed:
        visible = false
