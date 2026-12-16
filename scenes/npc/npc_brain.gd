extends Node
## Class that decides what task to do when
class_name NPCBrain

@export var npc: NPC
@onready var state_machine := npc.state_machine
var work_seconds_since_break := 0.0
var break_seconds_since_work := 0.0


func _reset_timers() -> void:
	work_seconds_since_break = 0.0
	break_seconds_since_work = 0.0


func add_timers_to_memory() -> void:
	_reset_timers()


## Choosing a next task to do
func choose_next_task() -> NPCStateMachine.Task:
	# if has_urgent_work():
	# 	return do_work_task()
	# if break_is_due() and coffee_is_available():
	# 	return make_coffee_task()
	# if has_work():
	# 	return do_work_task()
	return null


#region Work task
const WORK_CHUNK := 30.
var _work_task: NPCStateMachine.Task


func try_start_work() -> bool:
	var desk = StationManager.get_station(NPCStation.Type.CUBICLE)
	if desk == null or not is_instance_valid(desk):
		return false

	var task := NPCStateMachine.Task.new(desk, do_work.bind(desk))
	if not state_machine.start_task(task):
		return false

	_work_task = task
	return true


func do_work(desk: NPCStation) -> void:
	await get_tree().create_timer(WORK_CHUNK, false).timeout
	return is_instance_valid(desk)


func do_work_task() -> NPCStateMachine.Task:
	var station = StationManager.get_station(NPCStation.Type.CUBICLE)
	if station == null:
		return null
	return NPCStateMachine.Task.new(station.global_position, station.interactible_body.interact)
