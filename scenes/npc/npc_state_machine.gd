extends Node
class_name NPCStateMachine

enum State {
	WANDER,
	GET_AWAY,
	PRINTER,
	COFFEE,
	TRASH,
	WORK_COMPUTER,
	WORK_MEETING,
	FOLLOW_PLAYER,
	MEET_NPC,
}
@export var movement_component: NPCMovementComponent


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass  # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
