extends CharacterBody2D
class_name Player

const SPEED = 6000.0
@export var interaction_range: Area2D
var focused: InteractibleBody

var interactibles: Array[InteractibleBody] = []


func _ready() -> void:
	Global.player = self


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("a", "d", "w", "s")
	if direction:
		velocity = direction * SPEED * delta
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED * delta)

	move_and_slide()
	update_interaction_focus()


func _input(event: InputEvent) -> void:
	if focused != null and event.is_action_pressed("interact"):
		focused.interact()


func add_or_remove_interactible(i: InteractibleBody, add: bool = true) -> void:
	if add and not interactibles.has(i):
		interactibles.push_back(i)
	elif not add and interactibles.has(i):
		interactibles.erase(i)


func update_interaction_focus() -> void:
	var closest: InteractibleBody = null
	var best_distance := INF

	var candidates := interaction_range.get_overlapping_bodies()
	if is_instance_valid(focused) and candidates.has(focused):
		closest = focused
		best_distance = global_position.distance_squared_to(focused.global_position)

	for body in candidates:
		if not body is InteractibleBody:
			continue
		var distance := global_position.distance_squared_to(body.global_position)
		if distance < best_distance:
			closest = body
			best_distance = distance

	if is_instance_valid(focused) and focused == closest:
		return

	if is_instance_valid(focused):
		focused.set_highlight(false)
	focused = closest
	if is_instance_valid(focused):
		focused.set_highlight(true)
		print("Focused on %s" % focused.name)
