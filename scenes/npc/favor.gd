## A quest shell, instantiated to make Promises!
class_name Favor
extends Resource

enum Action {
	# These values are serialized in .tres files. Keep existing IDs stable.
	GET_COFFEE = 0,
	GET_PRINT = 1,
	SEARCH_TRASH = 2,
	DISPOSE_PRINT = 3,
	RETURN_TO_NPC = 4,
	GET_BOOK = 5,
	GET_WATER = 6,
	DO_DESK_WORK = 7,
	ANGER_COWORKER = 8,
	DELIVER_TO_COWORKER = 9,
	GET_SIGNATURE = 10,
	REPAIR_PRINTER = 11,
	DISTRACT_COWORKER = 12,
}
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Leave off until all required interactions are implemented.
@export var enabled := true

@export_group("Requirements")
@export var minimum_friendship: int = 0
@export var requires_trust := false
@export var repeatable := false

@export_group("objective")
@export var actions: Array[Action] = []
@export var days_to_complete := 1

@export_group("consequences")
@export var friendship_reward := 8
@export var friendship_failure := -5
@export var friendship_cancel := -2
@export var friendship_betrayal := -15
