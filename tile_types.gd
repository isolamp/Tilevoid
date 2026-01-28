extends Node

# 瓷砖类型定义，与物品栏颜色匹配
class TileColor:
    var id: String
    var color: Color
    var border: Color
    
    func _init(id_: String, color_: Color, border_: Color = Color.BLACK):
        id = id_
        color = color_
        border = border_

var tile_colors = []

func _ready():
    print("🎨 瓷砖颜色系统初始化")
    
    # 定义与物品栏匹配的颜色（白色第一，灰色第二，然后彩虹七色）
    var colors = [
        TileColor.new("tile_0", Color("FFFFFF"), Color("999999")),  # 白色 (1)
        TileColor.new("tile_1", Color("CCCCCC"), Color("666666")),  # 灰色 (2)
        TileColor.new("tile_2", Color("FF9999"), Color("990000")),  # 红色 (3)
        TileColor.new("tile_3", Color("FFCC99"), Color("994C00")),  # 橙色 (4)
        TileColor.new("tile_4", Color("FFFF99"), Color("999900")),  # 黄色 (5)
        TileColor.new("tile_5", Color("99FF99"), Color("009900")),  # 绿色 (6)
        TileColor.new("tile_6", Color("99FFFF"), Color("009999")),  # 青色 (7)
        TileColor.new("tile_7", Color("9999FF"), Color("000099")),  # 蓝色 (8)
        TileColor.new("tile_8", Color("FF99FF"), Color("990099"))   # 紫色 (9)
    ]
    
    tile_colors = colors
    print("✅ 已加载 ", tile_colors.size(), " 种瓷砖颜色")
    print("🎨 颜色顺序: 白色 → 灰色 → 红 → 橙 → 黄 → 绿 → 青 → 蓝 → 紫")

func get_color_by_id(id: String) -> Color:
    for tile in tile_colors:
        if tile.id == id:
            return tile.color
    return Color.WHITE

func get_border_by_id(id: String) -> Color:
    for tile in tile_colors:
        if tile.id == id:
            return tile.border
    return Color.BLACK

func get_all_colors():
    return tile_colors
