extends Node

var protoset: RefCounted
var tile_colors: Array = []

func load_protoset_data():
	var script_path = "res://addons/gloot/core/prototree/proto_tree.gd"
	if FileAccess.file_exists(script_path):
		protoset = load(script_path).new()

	var file_path = "res://tile_protoset.json"
	if not FileAccess.file_exists(file_path): 
		print("❌ 找不到配置文件: ", file_path)
		return
		
	var file = FileAccess.open(file_path, FileAccess.READ)
	var json_text = file.get_as_text()
	file.close()

	var json = JSON.new()
	if json.parse(json_text) == OK:
		tile_colors.clear()
		for item in json.data:
			var id = item.get("id", "")
			if protoset:
				# 兼容 GLoot 的不同版本属性名
				if "_prototypes" in protoset: protoset._prototypes[id] = item
				elif "prototypes" in protoset: protoset.prototypes[id] = item

			tile_colors.append({
				"id": id,
				"color": Color("#" + str(item.get("color", "ffffff"))),
				"border": Color("#" + str(item.get("border", "000000"))),
				"hardness": float(item.get("hardness", 1.0))
			})
		print("✅ 瓷砖库加载成功，共 ", tile_colors.size(), " 种类型")
	else:
		print("❌ JSON 解析错误")

func get_all_tile_ids() -> Array:
	var ids = []
	for t in tile_colors:
		ids.append(t.id)
	return ids

func get_color_by_id(id: String) -> Color:
	for t in tile_colors:
		if t.id == id: return t.color
	return Color.WHITE

func get_border_by_id(id: String) -> Color:
	for t in tile_colors:
		if t.id == id: return t.border
	return Color.BLACK

func get_hardness_by_id(id: String) -> float:
	for t in tile_colors:
		if t.id == id: return t.hardness
	return 1.0
