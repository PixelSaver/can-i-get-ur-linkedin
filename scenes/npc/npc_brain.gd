extends Node
## Class that decides what task to do when
class_name NPCBrain


## Choosing a next task to do
func choose_next_task() -> NPCStateMachine.Task:
	# if has_urgent_work():
	# 	return do_work_task()
	# if break_is_due() and coffee_is_available():
	# 	return make_coffee_task()
	# if has_work():
	# 	return do_work_task()
	return null


func do_work_task() -> NPCStateMachine.Task:
	var station = StationManager.get_station(NPCStation.Type.CUBICLE)
	if station == null:
		return null
	return NPCStateMachine.Task.new(station.global_position, station.interactible_body.interact)
