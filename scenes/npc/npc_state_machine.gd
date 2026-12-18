extends Node
class_name NPCStateMachine

enum State {
	IDLE,
	MOVING,
	PERFORMING,
	WANDERING,
}
@export var movement_component: NPCMovementComponent
var state: State = State.IDLE
var memory: NPCMemory
var _active_task: Task
signal task_ended(task: Task, success: bool)
signal wander_ended(arrived: bool)
signal initialized


func _ready() -> void:
	if movement_component == null:
		push_error("NPCStateMachine %s is missing its movement component." % get_path())
		return
	movement_component.movement_ended.connect(_on_movement_ended)


func initialize_state_machine(mem: NPCMemory) -> void:
	memory = mem
	initialized.emit()


func begin_move(destination: Vector2) -> bool:
	if memory == null or state != State.IDLE:
		return false

	state = State.MOVING
	_log_thinking("Walking to %s." % destination)
	movement_component.move_to_position(destination)
	movement_component.npc.think("walking")
	return true


func start_wander(seconds: float = 8.0, thought_cue: String = "wandering") -> bool:
	if state != State.IDLE or memory == null or seconds <= 0.0:
		return false
	state = State.WANDERING
	_log_thinking("Wandering for %s seconds" % seconds)
	movement_component.wander(seconds)
	movement_component.npc.think(thought_cue)
	return true


## Holds NPC at that position
func hold_movement() -> void:
	if state != State.IDLE:
		movement_component.npc.think("interrupted", true)
	movement_component.hold_position()


## Allows NPC to resume what they were doing
func resume_movement() -> void:
	movement_component.release_hold()


## Stops movement silently, without re-triggering Brain.
## To trigger brain, use stop_movement
func cancel_movement() -> void:
	movement_component.cancel_move()


## Stops movement and retriggers Brain to consider next task
## To avoid triggering Brain, use cancel_movement
func stop_movement() -> void:
	movement_component.stop_move()


func _on_movement_ended(arrived: bool) -> void:
	if state == State.WANDERING:
		state = State.IDLE
		wander_ended.emit(arrived)
		return
	if state != State.MOVING:
		return
	var task := _active_task
	if task == null:
		state = State.IDLE
		return
	if not arrived or not is_instance_valid(task.destination) or not task.perform.is_valid():
		_log_thinking("Could not reach or use the destination.")
		_complete_task(task, false)
		return

	state = State.PERFORMING
	var station := task.destination as NPCStation
	if station != null:
		movement_component.set_anchor(station)
		if station.station_type == NPCStation.Type.PRINTER:
			movement_component.npc.think("printer", true)
	_log_thinking("Arrived at %s." % task.destination.name)
	var success: bool = await task.perform.call()
	_complete_task(task, success)


#region Tasks
class Task:
	var destination: Marker2D
	var perform: Callable
	var on_success: Callable

	func _init(target: Marker2D, action: Callable) -> void:
		destination = target
		perform = action


## Starting a task, where if the task destination is
## a NPCStation, the npc will hover there and try to return if
## pushed.
func start_task(task: Task) -> bool:
	if task == null or not is_instance_valid(task.destination):
		push_error("NPCStateMachine %s: Cannot start a task without a valid destination." % get_path())
		return false
	if not task.perform.is_valid():
		push_error("NPCStateMachine %s: Task for %s has no valid action." % [get_path(), task.destination.name])
		return false
	if state != State.IDLE:
		return false

	_active_task = task
	if not begin_move(task.destination.global_position):
		_log_thinking("Could not start movement for the task.")
		_active_task = null
		return false
	return true


func _complete_task(task: Task, success: bool) -> void:
	if task == null or task != _active_task:
		return

	movement_component.set_anchor(null)

	if success and task.on_success.is_valid():
		task.on_success.call()

	_active_task = null
	state = State.IDLE
	_log_thinking("Task completed." if success else "Task failed; waiting idle.")
	task_ended.emit(task, success)


func _log_thinking(message: String) -> void:
	if is_instance_valid(movement_component.npc):
		movement_component.npc.log_thinking(message)
