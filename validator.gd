# validator.gd - 输入验证工具类

extends Node

class_name Validator

# 验证网格位置是否有效
static func is_valid_grid_position(pos: Vector2i, max_coord: int = 10000) -> bool:
    if pos == null:
        push_error("❌ Validator: 网格位置为空")
        return false
    
    var valid = abs(pos.x) < max_coord and abs(pos.y) < max_coord
    if not valid:
        push_warning("⚠️ Validator: 网格位置超出范围: %s (限制: ±%d)" % [str(pos), max_coord])
    return valid

# 验证颜色是否有效
static func validate_color(color: Color, context: String = "") -> bool:
    if color == null:
        push_error("❌ Validator: %s 颜色为空" % context)
        return false
    if color.a == 0:
        push_warning("⚠️ Validator: %s 颜色透明度为0" % context)
    return true

# 验证数组索引
static func is_valid_index(index: int, array_size: int, array_name: String = "") -> bool:
    if index < 0 or index >= array_size:
        push_error("❌ Validator: %s 索引越界: %d (大小: %d)" % [array_name, index, array_size])
        return false
    return true

# 验证对象引用
static func validate_reference(ref: Object, ref_name: String) -> bool:
    if ref == null:
        push_error("❌ Validator: %s 引用为空" % ref_name)
        return false
    return true

# 安全获取值（带默认值）
static func safe_get(dict: Dictionary, key, default_value = null, context: String = ""):
    if not dict.has(key):
        if context:
            push_warning("⚠️ Validator: %s 中不存在键: %s" % [context, str(key)])
        return default_value
    return dict[key]
