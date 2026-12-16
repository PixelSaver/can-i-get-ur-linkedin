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


func finish_task() -> void:
	if state == State.PERFORMING:
		state = State.IDLE


func _on_movement_ended(success: bool) -> void:
	if state != State.MOVING:
		return
	state = State.PERFORMING if success else State.IDLE
