extends Node
## Class that decides what task to do when
class_name NPCBrain

@export var npc: NPC
var state_machine: NPCStateMachine
var work_seconds_since_break := 0.0
var break_seconds_since_work := 0.0
var on_success: Callable


func _ready() -> void:
	if npc == null:
		npc = get_parent() as NPC
	if npc == null:
		return
	state_machine = npc.state_machine
	if state_machine.memory == null:
		await state_machine.initialized
	state_machine.task_ended.connect(_on_task_ended)
	choose_next_task()


func _on_task_ended(_task: NPCStateMachine.Task, success: bool) -> void:
	if not success:
		pause_before_next_task()
	elif state_machine.state == NPCStateMachine.State.IDLE:
		choose_next_task()


## Takes a random break before trying to decide what task to do next
func pause_before_next_task() -> void:
	# Stagger retries so NPCs blocked by each other don't all restart together.
	await get_tree().create_timer(randf_range(0.5, 1.5), false).timeout
	if state_machine.state == NPCStateMachine.State.IDLE:
		choose_next_task()


func add_timers_to_memory() -> void:
	npc.memory.total_time_worked += work_seconds_since_break
	npc.memory.total_time_on_break += break_seconds_since_work
	work_seconds_since_break = 0.0
	break_seconds_since_work = 0.0


## Choosing a next task to do
func choose_next_task() -> void:
	npc.log_thinking("Choosing a task: looking for a cubicle.")
	if npc.memory.total_time_worked > 2 * npc.memory.total_time_on_break:
		start_break()
	if not try_start_work():
		pause_before_next_task()
	# if has_urgent_work():
	# 	return do_work_task()
	# if break_is_due() and coffee_is_available():
	# 	return make_coffee_task()
	# if has_work():
	# 	return do_work_task()


#region Break Task
var _break_task: NPCStateMachine.Task


func start_break() -> void:
	var break_length = clampf(randfn(15, 3), 5, 25)
	npc.log_thinking("Taking a break for %.0f seconds." % [WORK_CHUNK])
	pass


#region Work task
const WORK_CHUNK := 10.
var _work_task: NPCStateMachine.Task


func try_start_work() -> bool:
	var desk = StationManager.get_station(NPCStation.Type.CUBICLE)
	if desk == null or not is_instance_valid(desk):
		npc.log_thinking("Staying idle: no cubicle available.")
		return false

	var task := NPCStateMachine.Task.new(desk, do_work.bind(desk))
	task.on_success = add_timers_to_memory
	if not state_machine.start_task(task):
		return false

	_work_task = task
	return true


func do_work(desk: NPCStation) -> bool:
	npc.log_thinking("Working at %s for %.0f seconds." % [desk.name, WORK_CHUNK])
	# StationManager.occupy_station(desk)
	await get_tree().create_timer(WORK_CHUNK, false).timeout
	StationManager.occupy_station(desk, false)
	return is_instance_valid(desk)

	# return NPCStateMachine.Task.new(station.global_position, station.interactible_body.interact)
