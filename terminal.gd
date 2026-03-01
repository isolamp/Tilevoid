extends Node

signal text_updated(lines: Array)

var _pages_dict: Dictionary = {}
var _current_page_num: int = 1
var _total_pages: int = 0

func _ready():
	_load_from_json()

func _load_from_json():
	if FileAccess.file_exists("res://lines.json"):
		var file = FileAccess.open("res://lines.json", FileAccess.READ)
		var json = JSON.parse_string(file.get_as_text())
		if json and json.has("pages"):
			_pages_dict = json.get("pages")
			_total_pages = _pages_dict.keys().size()
	_send_current_page()

func switch_to_next_page():
	if _total_pages == 0: return
	_current_page_num = (_current_page_num % _total_pages) + 1
	_send_current_page()

func _send_current_page():
	var key = "page" + str(_current_page_num)
	if _pages_dict.has(key):
		text_updated.emit(Array(_pages_dict[key]))

func get_initial_page() -> Array:
	if _pages_dict.has("page1"):
		return Array(_pages_dict["page1"])
	return []
