# mouse_input.gd - 鼠标输入处理器（整合物品栏控制）

extends Node

@export var tile_grid = null
@export var inventory = null  # 添加对物品栏的引用
@export var character = null  # 添加对角色的引用
var zoom_level: float = 1.0
var min_zoom: float = 0.3
var max_zoom: float = 5.0
var zoom_speed: float = 0.1
var grid_offset = Vector2.ZERO
var is_dragging_view: bool = false
var drag_start: Vector2 = Vector2.ZERO
var mouse_pos: Vector2 = Vector2.ZERO
var is_left_mouse_down: bool = false
var left_mouse_start_pos: Vector2 = Vector2.ZERO
var left_mouse_start_time: float = 0.0
var breaking_start_pos: Vector2 = Vector2.ZERO
var is_breaking: bool = false
var last_placed_pos: Vector2i = Vector2i.ZERO
var min_place_distance: float = 0.5

func _ready():
    print("🖱️ 鼠标输入处理器初始化")
    reset_view()

func reset_view():
    zoom_level = 1.0
    var viewport_size = get_viewport().size
    grid_offset = viewport_size / 2.0
    grid_offset.x = floor(grid_offset.x)
    grid_offset.y = floor(grid_offset.y)
    update_tile_grid_view()

func update_tile_grid_view():
    if tile_grid:
        tile_grid.apply_view_settings(grid_offset, zoom_level)
    
    # 通知角色视图已更新
    if character:
        character.call_deferred("update_position_from_grid")

func handle_mouse_click(world_pos: Vector2):
    if not tile_grid:
        return

    var grid_pos = tile_grid.world_to_grid(world_pos)

    if tile_grid.has_tile_at(grid_pos):
        tile_grid.start_breaking(grid_pos)
        breaking_start_pos = world_pos
        is_breaking = true
        print("🔨 开始破坏瓷砖")
    else:
        tile_grid.activate_tile(grid_pos)
        last_placed_pos = grid_pos
        print("🧱 放置瓷砖")

func handle_mouse_drag(world_pos: Vector2):
    if not tile_grid or is_breaking:
        return

    var grid_pos = tile_grid.world_to_grid(world_pos)

    if tile_grid.has_tile_at(grid_pos):
        return

    var distance = Vector2(grid_pos - last_placed_pos).length()
    if distance >= min_place_distance:
        tile_grid.activate_tile(grid_pos)
        last_placed_pos = grid_pos

func check_breaking_cancel(world_pos: Vector2):
    if not is_breaking or not tile_grid:
        return

    var move_distance = world_pos.distance_to(breaking_start_pos)
    var tile_size = tile_grid.get_scaled_tile_size()

    if move_distance > tile_size * 0.3:
        tile_grid.reset_breaking()
        is_breaking = false
        print("❌ 取消破坏（移动太远）")

func _input(event):
    # 物品栏控制
    if event is InputEventKey and event.pressed:
        # 数字键1-9选择槽位
        if event.keycode >= KEY_1 and event.keycode <= KEY_9 and inventory:
            var index = event.keycode - KEY_1
            inventory.select_slot(index)
            get_viewport().set_input_as_handled()
            return
        # Tab键循环切换
        elif event.keycode == KEY_TAB and inventory:
            if Input.is_key_pressed(KEY_SHIFT):
                var prev_index = (inventory.current_selected - 1 + inventory.slots) % inventory.slots
                inventory.select_slot(prev_index)
            else:
                var next_index = (inventory.current_selected + 1) % inventory.slots
                inventory.select_slot(next_index)
            get_viewport().set_input_as_handled()
            return
        # 显示/隐藏物品栏
        elif event.keycode == KEY_F9 and inventory:
            inventory.visible = not inventory.visible
            inventory.queue_redraw()
            get_viewport().set_input_as_handled()
            return

    # 鼠标按钮事件
    if event is InputEventMouseButton:
        if event.pressed:
            if event.button_index == MOUSE_BUTTON_WHEEL_UP:
                zoom_level = clamp(zoom_level * 1.1, min_zoom, max_zoom)
                update_tile_grid_view()
            elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
                zoom_level = clamp(zoom_level * 0.9, min_zoom, max_zoom)
                update_tile_grid_view()
            elif event.button_index == MOUSE_BUTTON_LEFT:
                is_left_mouse_down = true
                left_mouse_start_pos = event.position
                left_mouse_start_time = Time.get_ticks_msec()
                mouse_pos = event.position

                # 先检查是否点击了物品栏
                if inventory and inventory.visible:
                    var slot_index = inventory.get_slot_at_position(event.position)
                    if slot_index >= 0:
                        inventory.select_slot(slot_index)
                        get_viewport().set_input_as_handled()
                        return

                if tile_grid:
                    last_placed_pos = tile_grid.world_to_grid(event.position)

                if tile_grid:
                    var grid_pos = tile_grid.world_to_grid(event.position)
                    if tile_grid.has_tile_at(grid_pos):
                        tile_grid.start_breaking(grid_pos)
                        breaking_start_pos = event.position
                        is_breaking = true
            elif event.button_index == MOUSE_BUTTON_MIDDLE:
                is_dragging_view = true
                drag_start = event.position
        else:
            if event.button_index == MOUSE_BUTTON_LEFT and is_left_mouse_down:
                var current_time = Time.get_ticks_msec()
                var time_diff = current_time - left_mouse_start_time
                var pos_diff = event.position.distance_to(left_mouse_start_pos)

                if time_diff < 300 and pos_diff < 20:
                    if is_breaking:
                        if tile_grid and tile_grid.is_breaking and tile_grid.breaking_timer < tile_grid.breaking_time:
                            tile_grid.reset_breaking()
                            print("❌ 取消破坏（提前释放）")
                    else:
                        handle_mouse_click(event.position)

                is_left_mouse_down = false
                is_breaking = false

            elif event.button_index == MOUSE_BUTTON_MIDDLE:
                is_dragging_view = false

    # 鼠标移动事件
    elif event is InputEventMouseMotion:
        mouse_pos = event.position

        if is_dragging_view:
            var drag_delta = event.position - drag_start
            grid_offset += drag_delta
            drag_start = event.position
            update_tile_grid_view()

        elif is_left_mouse_down:
            if is_breaking:
                check_breaking_cancel(event.position)
            else:
                handle_mouse_drag(event.position)

    # 键盘事件
    elif event is InputEventKey and event.pressed:
        match event.keycode:
            # 缩放控制
            KEY_EQUAL, KEY_PLUS:
                zoom_level = clamp(zoom_level * 1.1, min_zoom, max_zoom)
                update_tile_grid_view()
            KEY_MINUS:
                zoom_level = clamp(zoom_level * 0.9, min_zoom, max_zoom)
                update_tile_grid_view()
            KEY_0:
                zoom_level = 1.0
                update_tile_grid_view()
                print("🔍 重置缩放")

            # 视角控制
            KEY_W, KEY_UP:
                grid_offset.y -= 20
                update_tile_grid_view()
            KEY_S, KEY_DOWN:
                grid_offset.y += 20
                update_tile_grid_view()
            KEY_A, KEY_LEFT:
                grid_offset.x -= 20
                update_tile_grid_view()
            KEY_D, KEY_RIGHT:
                grid_offset.x += 20
                update_tile_grid_view()

            # 功能键
            KEY_F2:
                if tile_grid:
                    tile_grid.clear_all_tiles()
                    print("🧹 清除所有瓷砖")
            KEY_F5:
                reset_view()
                print("🔄 重置视图")
            KEY_F11:
                var window = get_window()
                window.mode = Window.MODE_FULLSCREEN if window.mode != Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
            KEY_ESCAPE:
                get_tree().quit()

            # 其他功能
            KEY_SPACE:
                if tile_grid:
                    var grid_pos = tile_grid.world_to_grid(mouse_pos)
                    tile_grid.activate_tile(grid_pos)
            KEY_BACKSPACE:
                if tile_grid:
                    var grid_pos = tile_grid.world_to_grid(mouse_pos)
                    tile_grid.deactivate_tile(grid_pos, true)

func _on_window_resized():
    reset_view()
