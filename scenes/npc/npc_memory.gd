extends Resource
## Store for character data and flags
class_name NPCMemory

# enum State {
# 	WANDER,
# 	GET_AWAY,
# 	PRINTER,
# 	COFFEE,
# 	TRASH,
# 	WORK_COMPUTER,
# 	WORK_MEETING,
# 	FOLLOW_PLAYER,
# 	MEET_NPC,
# }
# @export var state: State = State.WANDER
#
var character: CharacterData
@export_range(-50, 50, 1) var friendship: int = 0:
	set(val):
		friendship = clampi(val, -50, 50)

@export var has_met_player := false
var total_time_worked := 0.0
var total_time_on_break := 0.0


func get_id() -> int:
	return character.id if character != null else -1
