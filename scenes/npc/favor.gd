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
	DO_PRESENTATION,
	WIPE_BOARD,
}
enum Target {
	NONE,
	REQUESTER,
	COWORKER_ANY,
	COWORKER_RIVAL,
	COWORKER_CRUSH,
	COWORKER_BOSS,
}

@export var id: StringName
@export var display_name: String
# @export_multiline var description: String
## Leave off until all required interactions are implemented.
@export var enabled := true

@export_group("Requirements")
@export var friendship_required: int = 0
@export var requires_trust := false
@export var repeatable := false

@export_group("objective")
@export var steps: Array[FavorStep] = []
@export var days_to_complete := 1

@export_group("consequences")
@export var friendship_reward := 9
@export var friendship_failure := -5
@export var friendship_cancel := -2
@export var friendship_betrayal := -15


static func is_coworker(target: Target) -> bool:
	return target != Target.REQUESTER and target != Target.NONE


func needs_coworker() -> bool:
	return not get_coworker_targets().is_empty()


func get_coworker_targets() -> Array[Target]:
	var targets: Array[Target] = []
	for step in steps:
		if is_coworker(step.target) and not targets.has(step.target):
			targets.append(step.target)
	return targets


func has_action(action: Action) -> bool:
	for step in steps:
		if step.action == action:
			return true
	return false
