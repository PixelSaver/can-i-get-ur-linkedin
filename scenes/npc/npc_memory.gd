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
@export_group("Favors")
@export var wanted_targets: Dictionary[Favor.Target, int] = {}
@export var wanted_favor: Favor:
	set(val):
		if wanted_favor == val:
			return
		wanted_favor = val
		wanted_targets.clear()
		if val != null:
			for target in val.get_coworker_targets():
				wanted_targets[target] = pick_target(target)
@export var last_favor_day := -1
@export var last_favor_declined_day := -1
@export var rivals: Array[int] = []
@export var crushes: Array[int] = []
@export var boss: int = -1
var total_time_worked := 0.0
var total_time_on_break := 0.0


func can_offer_favor() -> bool:
	return (
		wanted_favor == null
		and not PromiseManager.has_promise_for(get_id())
		and last_favor_day != PromiseManager.current_day
		and last_favor_declined_day != PromiseManager.current_day
	)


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
	return promise_history.filter(func(p: Promise) -> bool: return p.status == status).size()


func get_last_promise() -> Promise:
	if promise_history.is_empty():
		return null
	return promise_history.back()


#region Favors
func choose_favor() -> Favor:
	if wanted_favor != null:
		return wanted_favor
	var available: Array[Favor] = character.possible_favors.filter(
		func(f: Favor) -> bool: return can_request_favor(f) and has_favor_targets(f)
	)

	if available.is_empty():
		return null
	return available.pick_random()


func has_wanted_favor() -> bool:
	return wanted_favor != null


func wants(favor_id: StringName) -> bool:
	return wanted_favor != null and wanted_favor.id == favor_id


## answers if favor is askable depending on friendship,
## trust, and repeatability. no checks for if it's possible
func can_request_favor(favor: Favor) -> bool:
	if not favor.enabled or friendship < favor.friendship_required:
		return false
	if favor.requires_trust and trust_broken:
		return false
	if not favor.repeatable and has_completed_favor(favor):
		return false
	if PromiseManager.current_day + favor.days_to_complete >= Global.total_days:
		return false
	return true


#endregion


func get_id() -> int:
	return character.id if character != null else -1


## Fills in rivals, crushes, and boss
func populate_relationships() -> void:
	var candidates = RelationshipManager.memory_by_id.keys()
	candidates.erase(get_id())
	candidates.shuffle()
	if candidates.is_empty():
		return
	boss = candidates.pop_back()
	if candidates.is_empty():
		return
	for i in range(randi_range(1, 3)):
		rivals.append(candidates.pop_back())
		if candidates.is_empty():
			return
	for i in range(randi_range(1, 2)):
		crushes.append(candidates.pop_back())
		if candidates.is_empty():
			return


func has_favor_targets(favor: Favor) -> bool:
	for target in favor.get_coworker_targets():
		if _coworker_candidates(target).is_empty():
			return false
	return true


func _coworker_candidates(target: Favor.Target) -> Array[int]:
	var candidates: Array[int] = []
	match target:
		Favor.Target.COWORKER_RIVAL:
			candidates = rivals
		Favor.Target.COWORKER_CRUSH:
			candidates = crushes
		Favor.Target.COWORKER_BOSS:
			candidates.append(boss)
		Favor.Target.COWORKER_ANY:
			candidates.assign(RelationshipManager.memory_by_id.keys())
	return candidates.filter(
		func(id: int) -> bool: return id != get_id() and RelationshipManager.memory_by_id.has(id)
	)


func pick_target(target: Favor.Target) -> int:
	if target == Favor.Target.REQUESTER:
		return get_id()
	var candidates := _coworker_candidates(target)
	return -1 if candidates.is_empty() else candidates.pick_random()


## returns the chosen targets
func get_coworker(target: Favor.Target = Favor.Target.NONE) -> CharacterData:
	if wanted_targets.is_empty():
		return null
	if target == Favor.Target.NONE:
		target = wanted_targets.keys()[0]
	var id: int = wanted_targets.get(target, -1)
	if id == get_id() or not RelationshipManager.memory_by_id.has(id):
		return null
	return RelationshipManager.get_character(id)


func get_rival_id() -> int:
	return -1 if rivals.is_empty() else rivals.pick_random()


func get_crush_id() -> int:
	return -1 if crushes.is_empty() else crushes.pick_random()


func get_boss_id() -> int:
	return boss
