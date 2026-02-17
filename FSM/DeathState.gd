extends State

func Enter():
	var actor = get_parent().get_parent()
	# 停止物理处理，但此时角色的 rotation 已经停在了最后一帧的实时状态
	actor.set_physics_process(false) 
	
	# 2s 坠落缩放逻辑
	var tween = actor.create_tween()
	
	# 使用 TRANS_EXPO 或 TRANS_CUBIC 让坠落感先慢后快，更有深度感
	tween.tween_property(actor, "scale", Vector2.ZERO, 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	
	# 动画结束后弹出结算界面
	tween.finished.connect(func():
		var main_node = actor.get_tree().current_scene
		var canvas = CanvasLayer.new()
		canvas.layer = 128
		main_node.add_child(canvas)
		
		var go_screen = ColorRect.new()
		# 确保路径正确
		var go_script = load("res://game_over.gd")
		if go_script:
			go_screen.set_script(go_script)
		canvas.add_child(go_screen)
	)

func Exit(): pass
func Update(_delta): pass
