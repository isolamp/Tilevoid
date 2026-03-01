extends CanvasLayer
class_name HudManager

var hud: Control = null

func _ready():
	layer = 110
	hud = load("res://player_hud.gd").new()
	hud.name = "PlayerHUD"
	add_child(hud)

func get_hud() -> Control:
	return hud
