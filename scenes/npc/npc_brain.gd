extends Node
## Class that decides what task to do when
class_name NPCBrain

@export var npc: NPC
var state_machine: NPCStateMachine
var on_success: Callable
var _pending_break_seconds := 0.0
@onready var hour_favor_roll := randi_range(1, 23)


func _ready() -> void:
	if npc == null:
		npc = get_parent() as NPC
	if npc == null:
		push_error("NPCBrain %s has no NPC assigned and its parent is not an NPC." % name)
		return
	state_machine = npc.state_machine
	if state_machine == null:
		push_error("NPCBrain: NPC %s has no state machine." % npc.name)
		return
	if state_machine.memory == null:
		await state_machine.initialized
	state_machine.task_ended.connect(_on_task_ended)
	state_machine.wander_ended.connect(_on_wander_ended)
	choose_next_task()
	SignalBus.hour_changed.connect(_on_hour_changed)
	if is_instance_valid(Global.hud):
		_on_hour_changed(Global.hud.current_hour, PromiseManager.current_day)


func _on_hour_changed(hour: int, _day: int) -> void:
	if hour == hour_favor_roll:
		consider_favor()


func _on_wander_ended(completed: bool) -> void:
	if completed and _pending_break_seconds > 0.0:
		_credit_break(_pending_break_seconds)
	_pending_break_seconds = 0.0
	pause_before_next_task()


func _on_task_ended(task: NPCStateMachine.Task, success: bool) -> void:
	if task.destination is NPCStation:
		StationManager.occupy_station(task.destination, false)
	if task == _coffee_task:
		_coffee_task = null
		if success and start_break():
			return
	if not success:
		pause_before_next_task()
	elif state_machine.state == NPCStateMachine.State.IDLE:
		choose_next_task()


## Takes a random break before trying to decide what task to do next
func pause_before_next_task() -> void:
	# Stagger retries so NPCs blocked by each other don't all restart together.
	await get_tree().create_timer(randf_range(0.5, 1.5), false).timeout
	if state_machine.state == NPCStateMachine.State.IDLE:
		choose_next_task()


## Rolls a favor each day at a certain time
func consider_favor() -> void:
	var m := npc.memory
	var p := m.character.personality

	if not m.can_offer_favor():
		return
	var chance := 0.25

	chance += p.busyness * 0.2
	chance += p.extraversion * 0.15
	chance += p.impulsiveness * 0.1
	if randf() < chance:
		m.wanted_favor = m.choose_favor()
		if m.wanted_favor == null:
			return
		Global.bubble(
			npc,
			(
				[
					"kinda need something",
					"someone should talk to me",
					"wish someone woudl help me",
					"help would be nice"
				]
				. pick_random()
			)
		)


func _credit_work(seconds: float) -> void:
	npc.memory.total_time_worked += seconds


func _credit_break(seconds: float) -> void:
	npc.memory.total_time_on_break += seconds


## Choosing a next task to do
func choose_next_task() -> void:
	if state_machine.state != NPCStateMachine.State.IDLE:
		return

	npc.log_thinking("Choosing a task")
	var memory := npc.memory
	var break_due := memory.total_time_worked > 2.0 * memory.total_time_on_break
	var p := memory.character.personality
	if break_due and p.busyness >= 0.7:
		if (
			memory.can_offer_favor()
			and memory.character.possible_favors.has(FavorDatabase.COFFEE)
			and memory.can_request_favor(FavorDatabase.COFFEE)
		):
			memory.wanted_favor = FavorDatabase.COFFEE

	if break_due:
		if try_grab_coffee():
			return
		if start_break():
			return

	if try_start_work():
		return
	if start_break():
		return
	pause_before_next_task()


#region Break Task
# var _break_task := NPCStateMachine.Task.new(Marker2D.new(), func(): return)


func start_break() -> bool:
	var break_length = clampf(randfn(15, 3), 5, 25)
	npc.log_thinking("Taking a break for %.0f seconds." % [break_length])
	var cue: String = (
		["taking_a_break", "taking_a_break", "wandering", "shower_thoughts"].pick_random()
	)
	if not state_machine.start_wander(break_length, cue):
		return false
	_pending_break_seconds = break_length
	return true


#endregion

#region Coffee Task
var _coffee_task: NPCStateMachine.Task


func try_grab_coffee() -> bool:
	var coffee_station := StationManager.get_station(NPCStation.Type.COFFEE)
	if coffee_station == null or not is_instance_valid(coffee_station):
		return false
	var task := NPCStateMachine.Task.new(
		coffee_station, brew_coffee.bind(coffee_station.interactible_body)
	)
	if not state_machine.start_task(task):
		StationManager.occupy_station(coffee_station, false)
		return false
	_coffee_task = task
	npc.log_thinking("Grabbing a coffee")
	return true


func brew_coffee(coffee: CoffeeMachine) -> bool:
	if not is_instance_valid(coffee):
		push_error(
			"NPCBrain.brew_coffee: NPC %s has no valid coffee machine for this task." % npc.name
		)
		return false
	npc.think("coffee", true)
	# Only take a cup this NPC brewed; a waiting cup belongs to the player.
	if not coffee.brew_coffee():
		return false
	await coffee.coffee_brewed
	if coffee.grab_coffee():
		npc.log_thinking("Coffee grabbed")
		return true
	else:
		return false


#region Work task
const WORK_CHUNK := 10.



func try_start_work() -> bool:
	var desk = StationManager.get_station(NPCStation.Type.CUBICLE)
	if desk == null or not is_instance_valid(desk):
		npc.log_thinking("Staying idle: no cubicle available.")
		return false

	var task := NPCStateMachine.Task.new(desk, do_work.bind(desk))
	task.on_success = _credit_work.bind(WORK_CHUNK)
	if not state_machine.start_task(task):
		StationManager.occupy_station(desk, false)
		return false


	npc.log_thinking("Going to work")
	return true


func do_work(desk: NPCStation) -> bool:
	npc.log_thinking("Working at %s for %.0f seconds." % [desk.name, WORK_CHUNK])
	npc.think("working", true)
	await get_tree().create_timer(WORK_CHUNK, false).timeout
	return is_instance_valid(desk)

	# return NPCStateMachine.Task.new(station.global_position, station.interactible_body.interact)
#endregion
