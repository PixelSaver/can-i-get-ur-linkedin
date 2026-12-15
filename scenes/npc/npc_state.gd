extends Resource
class_name NPCState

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
@export var state: State = State.WANDER
