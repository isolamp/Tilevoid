# validator.gd - 输入验证工具类（消除警告版）
extends Node
class_name Validator

static func is_valid_grid_position(pos: Vector2i, max_coord: int = 1000000) -> bool:
	if pos == null: return false
	return abs(pos.x) < max_coord and abs(pos.y) < max_coord

static func validate_color(color: Color, _context: String = "") -> bool:
	if color == null: return false
	return true

static func is_valid_index(index: int, array_size: int, _array_name: String = "") -> bool:
	return index >= 0 and index < array_size

static func validate_reference(ref: Object, _ref_name: String) -> bool:
	return ref != null

static func safe_get(dict: Dictionary, key, default_value = null, _context: String = ""):
	if not dict.has(key): return default_value
	return dict[key]
