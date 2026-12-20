## Quest class, stores status and deadline, as well as
## favor and npc
class_name Promise
extends Resource
enum Status {
	ACTIVE,
	COMPLETED,
	FAILED,
	CANCELLED,
	BETRAYED,
}

@export var favor: Favor
## ID of who gave player the promise
@export var npc_id := -1
## Repeated steps with the same role refer to the same coworker.
@export var targets: Dictionary[Favor.Target, int] = {}
@export var status: Status = Status.ACTIVE
@export var current_step := 0
@export var started_day := 0
@export var deadline_day := 0
@export var resolved_day := -1


static func create(req_favor: Favor, req_id: int, current_day: int) -> Promise:
	var memory := RelationshipManager.get_memory(req_id)
	if memory == null:
		return null
	var promise := Promise.new()
	promise.targets = memory.wanted_targets.duplicate()
	promise.favor = req_favor
	promise.npc_id = req_id
	promise.started_day = current_day
	promise.deadline_day = mini(current_day + req_favor.days_to_complete, Global.total_days - 1)
	return promise


func is_active() -> bool:
	return status == Status.ACTIVE


func is_overdue(day: int) -> bool:
	return is_active() and day > deadline_day


func is_finished() -> bool:
	return current_step >= favor.steps.size()


## checks whether the next action is indeed given action
func expects(action: Favor.Action) -> bool:
	var step := get_current_step()
	if step == null:
		return false

	return step.action == action


func advance(action: Favor.Action, target_id := -1) -> bool:
	if not expects(action) or target_id != get_target_npc_id():
		return false
	current_step += 1
	return true


func resolve(result: Status, current_day: int) -> bool:
	if not is_active() or result == Status.ACTIVE:
		return false
	if result == Status.COMPLETED and not is_finished():
		return false
	status = result
	resolved_day = current_day
	return true


## Returns the current [FavorStep]
func get_current_step() -> FavorStep:
	if not is_active() or is_finished():
		return null
	return favor.steps[current_step]


func get_current_objective() -> String:
	var step := get_current_step()
	if step == null:
		return ""
	var npc := RelationshipManager.get_character(npc_id)
	var coworker_name := "your coworker"
	if targets.has(step.target):
		coworker_name = RelationshipManager.get_character(targets[step.target]).first_name
	return step.objective.format({"npc": npc.first_name, "coworker": coworker_name})


## Returns the current npc necessary to complete the promise's current action
func get_target_npc_id() -> int:
	var step = get_current_step()
	if step == null:
		return -1
	if step.target == Favor.Target.REQUESTER:
		return npc_id
	return targets.get(step.target, -1)


func get_friendship_change() -> int:
	match status:
		Status.COMPLETED:
			return favor.friendship_reward
		Status.FAILED:
			return favor.friendship_failure
		Status.CANCELLED:
			return favor.friendship_cancel
		Status.BETRAYED:
			return favor.friendship_betrayal
	return 0


func get_coworker(target: Favor.Target = Favor.Target.NONE) -> CharacterData:
	if targets.is_empty():
		return null
	if target == Favor.Target.NONE:
		target = targets.keys()[0]
	if not targets.has(target):
		return null
	return RelationshipManager.get_character(targets[target])


func get_requester() -> CharacterData:
	return RelationshipManager.get_character(npc_id)
