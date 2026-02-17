extends Node
class_name FiniteStateMachine

var states : Dictionary = {}
var current_state : State
@export var initial_state : State

func _ready():
	await get_tree().process_frame
	for child in get_children():
		if child is State:
			states[child.name.to_lower()] = child
			if not child.state_transition.is_connected(change_state):
				child.state_transition.connect(change_state)

	if initial_state:
		initial_state.Enter()
		current_state = initial_state

func _physics_process(delta):
	if current_state:
		current_state.Update(delta)

func force_change_state(new_state : String):
	var newState = states.get(new_state.to_lower())
	if !newState or current_state == newState: return
	if current_state:
		current_state.Exit()
	newState.Enter()
	current_state = newState

func change_state(source_state : State, new_state_name : String):
	if source_state != current_state: return
	var new_state = states.get(new_state_name.to_lower())
	if !new_state: return
	if current_state: current_state.Exit()
	new_state.Enter()
	current_state = new_state
