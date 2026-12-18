extends Resource
## Store for character data and flags
class_name NPCMemory

var character: CharacterData
@export_range(-50, 50, 1) var friendship: int = 0:
	set(val):
		friendship = clampi(val, -50, 50)
@export_group("Promises")
@export var promise_history: Array[Promise] = []
@export var trust_broken := false
@export var has_apologized := false

@export var has_met_player := false
var total_time_worked := 0.0
var total_time_on_break := 0.0


func has_completed_favor(favor: Favor) -> bool:
	for promise in promise_history:
		if promise.favor.id != favor.id:
			continue
		if promise.status == Promise.Status.COMPLETED:
			return true
	return false


func has_betrayed_player_trust() -> bool:
	for promise in promise_history:
		if promise.status == Promise.Status.BETRAYED:
			return true
	return false


func count_promises(status: Promise.Status) -> int:
	var copy = promise_history.duplicate()
	copy.filter(func(p: Promise) -> bool: return p.status == status)
	return copy.size()


func get_las_promise() -> Promise:
	if promise_history.is_empty():
		return null
	return promise_history.back()


func can_request_favor(favor: Favor) -> bool:
	if not favor.enabled or friendship < favor.minimum_friendship:
		return false
	if favor.requires_trust and trust_broken:
		return false
	if not favor.repeatable and has_completed_favor(favor):
		return false
	return true


func get_id() -> int:
	return character.id if character != null else -1
