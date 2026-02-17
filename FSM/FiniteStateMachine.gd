extends Node
class_name FiniteStateMachine

var states : Dictionary = {}
var current_state : State = null
var initial_state : State = null

func init_fsm():
	states.clear()
	for child in get_children():
		if child is State:
			states[child.name.to_lower()] = child
	
	if initial_state:
		current_state = initial_state
		current_state.Enter()

func _physics_process(delta):
	if current_state:
		current_state.Update(delta)

func force_change_state(new_state_name : String):
	var n_state = states.get(new_state_name.to_lower())
	if !n_state or current_state == n_state: return
	if current_state: current_state.Exit()
	current_state = n_state
	current_state.Enter()
