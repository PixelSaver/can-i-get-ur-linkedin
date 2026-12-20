## A quest shell, instantiated to make Promises!
class_name Favor
extends Resource

enum Action {
	GET_COFFEE,
	GET_PRINT,
	SEARCH_TRASH,
	DISPOSE_PRINT,
	RETURN_TO_NPC,
	GET_BOOK,
	GET_WATER,
	DO_DESK_WORK,
	ANGER_COWORKER,
	DELIVER_TO_COWORKER,
	GET_SIGNATURE,
	REPAIR_PRINTER,
	DISTRACT_COWORKER,
}
enum Target {
	NONE,
	REQUESTER,
	COWORKER,
}

@export var id: StringName
@export var display_name: String
# @export_multiline var description: String
## Leave off until all required interactions are implemented.
@export var enabled := true

@export_group("Requirements")
@export var minimum_friendship: int = 0
@export var requires_trust := false
@export var repeatable := false

@export_group("objective")
@export var steps: Array[FavorStep] = []
@export var days_to_complete := 1

@export_group("consequences")
@export var friendship_reward := 8
@export var friendship_failure := -5
@export var friendship_cancel := -2
@export var friendship_betrayal := -15


func needs_coworker() -> bool:
	for step in steps:
		if get_action_target(step.action):
			return true
	return false


static func get_action_target(action: Action) -> Target:
	match action:
		Action.RETURN_TO_NPC:
			return Target.REQUESTER
		Action.DELIVER_TO_COWORKER, Action.GET_SIGNATURE, Action.DISTRACT_COWORKER, Action.ANGER_COWORKER:
			return Target.COWORKER
		_:
			return Target.NONE
