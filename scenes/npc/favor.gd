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
@export var steps: Array[FavorStep] = []
@export var days_to_complete := 1

@export_group("consequences")
@export var friendship_reward := 8
@export var friendship_failure := -5
@export var friendship_cancel := -2
@export var friendship_betrayal := -15
