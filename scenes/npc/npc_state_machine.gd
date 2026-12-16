extends Node
class_name NPCStateMachine

enum State {
	IDLE,
	MOVING,
	PERFORMING,
}
@export var movement_component: NPCMovementComponent
var state: State = State.IDLE
var memory: NPCMemory
var _active_task: Task


func _ready() -> void:
	movement_component.movement_ended.connect(_on_movement_ended)


func initialize_state_machine(mem: NPCMemory) -> void:
	memory = mem


func begin_move(destination: Vector2) -> bool:
	if memory == null or state != State.IDLE:
		return false

	state = State.MOVING
	movement_component.move_to_position(destination)
	return true


func _on_movement_ended(success: bool) -> void:
	if state != State.MOVING:
		return
	var task := _active_task
	if not success or task == null or not task.perform.is_valid():
		_clear_task()
		return

	state = State.PERFORMING
	task.perform.call()


#region Tasks
class Task:
	var destination: Marker2D
	var perform: Callable

	func _init(target: Marker2D, action: Callable) -> void:
		destination = target
		perform = action


func start_task(task: Task) -> bool:
	if state != State.IDLE or not is_instance_valid(task.destination):
		return false
	if not task.perform.is_valid():
		return false

	_active_task = task
	if not begin_move(task.destination.global_position):
		_active_task = null
		return false
	return true


func finish_task() -> void:
	if state == State.PERFORMING:
		state = State.IDLE


func _clear_task() -> void:
	_active_task = null
	state = State.IDLE
