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
signal task_ended(task: Task, success: bool)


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


func _on_movement_ended(arrived: bool) -> void:
	if state != State.MOVING:
		return
	var task := _active_task
	if not arrived or task == null or not task.perform.is_valid():
		_clear_task()
		return

	state = State.PERFORMING
	var success: bool = await task.perform.call()
	_complete_task(_active_task, success)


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


func _complete_task(task: Task, success: bool) -> void:
	if task != null or task != _active_task:
		return

	_active_task = null
	state = State.IDLE
	task_ended.emit(task, success)


func _clear_task() -> void:
	_active_task = null
	state = State.IDLE
