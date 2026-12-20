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
## ID of the target coworker for things like anger a coworker
@export var coworker_id := -1
@export var status: Status = Status.ACTIVE
@export var current_step := 0
@export var started_day := 0
@export var deadline_day := 0
@export var resolved_day := -1


static func create(req_favor: Favor, req_id: int, current_day: int) -> Promise:
	var promise := Promise.new()
	promise.favor = req_favor
	promise.npc_id = req_id
	promise.started_day = current_day
	promise.deadline_day = current_day + req_favor.days_to_complete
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


func advance(action: Favor.Action) -> bool:
	if not expects(action):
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
	var coworker := RelationshipManager.get_character(coworker_id)
	return step.objective.format(
		{"npc": npc.first_name, "coworker": coworker.first_name if coworker else "your coworker"}
	)


## Returns the current npc necessary to complete the promise's current action
func get_target_npc_id() -> int:
	var step = get_current_step()
	if step == null:
		return -1
	match step.action:
		Favor.Action.RETURN_TO_NPC:
			return npc_id
		Favor.Action.ANGER_COWORKER, Favor.Action.DELIVER_TO_COWORKER, Favor.Action.GET_SIGNATURE, Favor.Action.DISTRACT_COWORKER:
			return coworker_id
	return -1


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
