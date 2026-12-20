extends Node

signal promise_started(p: Promise)
signal promise_progressed(p: Promise)
signal promise_resolved(p: Promise)

var active_promise: Promise
var current_day := 0


func _ready() -> void:
	SignalBus.day_changed.connect(_on_day_changed)


func _on_day_changed(new_day: int) -> void:
	current_day = new_day
	for memory in RelationshipManager.memory_by_id.values():
		if memory.wanted_favor and not memory.can_request_favor(memory.wanted_favor):
			memory.wanted_favor = null
	if active_promise == null:
		return
	if active_promise.is_overdue(new_day):
		resolve(Promise.Status.FAILED)


func reset_run() -> void:
	active_promise = null
	current_day = 0


## check if npc can accept favor, and accept if can
func accept_favor(npc_id: int, favor: Favor) -> bool:
	if active_promise != null:
		return false
	if favor == null or favor.steps.is_empty():
		return false
	var memory := RelationshipManager.get_memory(npc_id)

	if memory == null or memory.wanted_favor != favor or not memory.can_request_favor(favor):
		return false
	for role in favor.get_coworker_targets():
		if memory.get_coworker(role) == null:
			return false
	active_promise = Promise.create(favor, npc_id, current_day)
	if active_promise == null:
		return false
	memory.wanted_favor = null
	memory.last_favor_day = current_day
	promise_started.emit(active_promise)
	return true


func decline_favor(npc_id: int) -> bool:
	var m := RelationshipManager.get_memory(npc_id)
	if m == null or m.wanted_favor == null:
		return false
	m.wanted_favor = null
	m.last_favor_declined_day = current_day
	return true


## performs action if it's next in the list, otherwise nothing
func perform_action(action: Favor.Action, target_id: int = -1) -> bool:
	if active_promise == null:
		return false
	if not active_promise.advance(action, target_id):
		return false
	promise_progressed.emit(active_promise)
	return true


func cancel_active_promise() -> bool:
	return resolve(Promise.Status.CANCELLED)


func betray_active_promise() -> bool:
	return resolve(Promise.Status.BETRAYED)


## end a promise with a status
func resolve(status: Promise.Status) -> bool:
	if active_promise == null:
		return false
	var promise := active_promise
	var memory := RelationshipManager.get_memory(promise.npc_id)
	if memory == null or not promise.resolve(status, current_day):
		return false

	active_promise = null
	memory.promise_history.append(promise)
	if status == Promise.Status.BETRAYED:
		memory.trust_broken = true
	var delta = promise.get_friendship_change()
	RelationshipManager.change_friendship(promise.npc_id, delta)
	promise_resolved.emit(promise)
	return true


func deliver(npc_id: int) -> bool:
	if active_promise == null:
		return false
	if active_promise.npc_id != npc_id:
		return false
	if not perform_action(Favor.Action.RETURN_TO_NPC, npc_id):
		return false
	return resolve(Promise.Status.COMPLETED)


#region Convenience stuff
## Accepts the npc's current wanted favor
func accept_wanted_favor(npc_id: int) -> bool:
	var m = RelationshipManager.get_memory(npc_id)
	if not m or not m.wanted_favor:
		return false

	var favor: Favor = m.wanted_favor
	if not accept_favor(npc_id, favor):
		return false
	if favor.has_action(Favor.Action.WIPE_BOARD):
		SignalBus.fill_whiteboard.emit()
	return true


func is_coworker_target(npc_id: int) -> bool:
	if active_promise == null or npc_id < 0 or active_promise.npc_id == npc_id:
		return false
	return active_promise.get_target_npc_id() == npc_id


func complete_coworker_step(npc_id: int) -> bool:
	if not is_coworker_target(npc_id):
		return false
	return perform_action(active_promise.get_current_step().action, npc_id)


func has_promise_for(npc_id: int) -> bool:
	return active_promise != null and active_promise.npc_id == npc_id


func can_deliver(npc_id: int) -> bool:
	return (
		has_promise_for(npc_id)
		and active_promise.expects(Favor.Action.RETURN_TO_NPC)
		and active_promise.get_target_npc_id() == npc_id
	)


func is_doing(favor: Favor) -> bool:
	return active_promise != null and active_promise.favor.id == favor.id
#endregion
