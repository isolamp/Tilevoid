extends Node

@export var tile_grid = null
@export var character = null
@export var inventory = null

var is_active: bool = false
var drag_mode: int = 0
var last_handled_grid_pos: Vector2i = Vector2i(-999, -999)

func set_active(val: bool):
    is_active = val

func _unhandled_input(event):
    if not is_active or not tile_grid: return
    
    # 终端模式拦截
    if character and character.terminal_instance and character.terminal_instance.visible:
        if character.terminal_instance.get("_is_input_mode"):
            return

    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
                var grid_pos = tile_grid.world_to_grid(world_pos)
                
                if character and character.visible and grid_pos == character.current_grid_pos:
                    character._toggle_terminal()
                    return
                
                drag_mode = 2 if tile_grid.has_tile_at(grid_pos) else 1
                _do_action(grid_pos)
            else:
                drag_mode = 0
                
    elif event is InputEventMouseMotion:
        if drag_mode == 0: return
        var world_pos = get_viewport().get_canvas_transform().affine_inverse() * event.position
        var grid_pos = tile_grid.world_to_grid(world_pos)
        if grid_pos != last_handled_grid_pos:
            _do_action(grid_pos)

func _do_action(grid_pos: Vector2i):
    if drag_mode == 1: tile_grid.activate_tile(grid_pos)
    elif drag_mode == 2: tile_grid.deactivate_tile(grid_pos, true)
    last_handled_grid_pos = grid_pos
