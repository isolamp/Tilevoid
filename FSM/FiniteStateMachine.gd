@icon("res://Art/Icons/FSMSprite.png")
extends Node
class_name FiniteStateMachine

var states : Dictionary = {}
var current_state : State
@export var initial_state : State

# NOTE: 这是一个通用的有限状态机，它处理所有状态。
# 这里的改动会影响所有使用该状态机的对象！

func _ready():
	# 强制等待一帧，确保子节点 Moving/Idle 的脚本已完全加载
	await get_tree().process_frame
	
	print("FSM 诊断: 正在查找子节点...")
	for child in get_children():
		if child is State:
			states[child.name.to_lower()] = child
			if not child.state_transition.is_connected(change_state):
				child.state_transition.connect(change_state)
			print("FSM 诊断: 成功加载状态 -> ", child.name.to_lower())

	if initial_state:
		initial_state.Enter()
		current_state = initial_state
		print("FSM 诊断: 初始状态已设定为 -> ", initial_state.name)
	else:
		print("FSM 警告: 你忘记在编辑器里给 initial_state 赋值了！")

# 关键修正：为了让 CharacterBody2D 的移动生效，
# 状态机的 Update 必须在 _physics_process 中运行。
func _physics_process(delta):
	if current_state:
		current_state.Update(delta)

#region 状态管理

# 谨慎使用 force_change_state，它会无视任何条件立即切换。
# 常用于处理“死亡状态”。
func force_change_state(new_state : String):
	var newState = states.get(new_state.to_lower())
	
	if !newState:
		print(new_state + " 不存在于状态字典中")
		return
	
	if current_state == newState:
		return
		
	if current_state:
		# 使用 call_deferred 是为了防止在清理对象（如敌人死亡）时产生警告。
		var exit_callable = Callable(current_state, "Exit")
		exit_callable.call_deferred()
	
	newState.Enter()
	current_state = newState
	
func change_state(source_state : State, new_state_name : String):
	if source_state != current_state:
		return
	
	var new_state = states.get(new_state_name.to_lower())
	if !new_state:
		print("FSM 错误: 目标状态名不存在 -> ", new_state_name)
		return
		
	if current_state:
		current_state.Exit()
		
	new_state.Enter()
	current_state = new_state
	print("FSM 诊断: 切换成功 -> ", new_state.name)

#endregion