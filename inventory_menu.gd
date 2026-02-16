extends ColorRect

var tile_types = null
var inventory_ref = null
var grid_container: GridContainer
var scroll_container: ScrollContainer
var slot_size = 72

func _ready():
    color = Color(0, 0, 0, 0.4)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visible = false
    mouse_filter = MOUSE_FILTER_STOP
    
    var main_panel = PanelContainer.new()
    var sb = StyleBoxFlat.new()
    sb.bg_color = Color(0.12, 0.12, 0.14, 0.95)
    sb.set_corner_radius_all(12)
    sb.set_border_width_all(2)
    sb.border_color = Color(0.3, 0.3, 0.3)
    main_panel.add_theme_stylebox_override("panel", sb)
    
    main_panel.custom_minimum_size = Vector2(500, 450)
    main_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    add_child(main_panel)

    var margin_container = MarginContainer.new()
    for side in ["top", "bottom", "left", "right"]:
        margin_container.add_theme_constant_override("margin_" + side, 20)
    main_panel.add_child(margin_container)

    var vbox = VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 15)
    margin_container.add_child(vbox)

    var label = Label.new()
    label.text = "SELECT BLOCK"
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 20)
    label.add_theme_color_override("font_color", Color.GOLD)
    vbox.add_child(label)

    scroll_container = ScrollContainer.new()
    scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vbox.add_child(scroll_container)
    
    grid_container = GridContainer.new()
    grid_container.columns = 5
    grid_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    grid_container.add_theme_constant_override("h_separation", 12)
    grid_container.add_theme_constant_override("v_separation", 12)
    scroll_container.add_child(grid_container)

func update_menu(tt, inv):
    tile_types = tt
    inventory_ref = inv
    
    for child in grid_container.get_children():
        child.queue_free()
        
    var all_ids = tile_types.get_all_tile_ids()
    for id in all_ids:
        var btn = Button.new()
        btn.custom_minimum_size = Vector2(slot_size, slot_size)
        
        var icon = ColorRect.new()
        icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        icon.grow_horizontal = Control.GROW_DIRECTION_BOTH
        icon.grow_vertical = Control.GROW_DIRECTION_BOTH
        icon.offset_left = 8
        icon.offset_right = -8
        icon.offset_top = 8
        icon.offset_bottom = -8
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon.color = tile_types.get_color_by_id(id)
        btn.add_child(icon)

        btn.pressed.connect(_on_item_selected.bind(id))
        grid_container.add_child(btn)

func _on_item_selected(id):
    if inventory_ref and inventory_ref.tile_grid:
        inventory_ref.tile_grid.set_current_tile_type_id(id)
    visible = false

func _gui_input(event):
    if event is InputEventScreenTouch and event.pressed:
        visible = false # 点击背景关闭
