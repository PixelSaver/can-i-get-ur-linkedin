extends RigidBody2D
class_name Player

const SPEED = 500.0

@export var interaction_range: Area2D
signal focused_changed(new_focus: InteractibleBody)
var focused: InteractibleBody:
	set(val):
		if focused == val:
			return
		focused = val
		focused_changed.emit(val)

var interactibles: Array[InteractibleBody] = []

#animation stuff
@export var animated_sprite: AnimatedSprite2D
var facing := "front"
var facing_left := false


func _ready() -> void:
	Global.player = self
	update_animation(Vector2.ZERO)


func _physics_process(_delta: float) -> void:
	if not Global.has_dialog:
		var direction := Input.get_vector("a", "d", "w", "s")
		if direction:
			self.apply_central_force(direction * SPEED)
		update_animation(direction)
	else:
		update_animation(Vector2.ZERO)

	# move_and_slide()
	update_interaction_focus()


func _input(event: InputEvent) -> void:
	if Global.has_dialog or not is_instance_valid(focused) or not focused.can_interact:
		return
	if event.is_action_pressed("interact"):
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


#update animation (such an illustrious comment ive left for u ik)
func update_animation(dir: Vector2) -> void:
	var is_moving := dir != Vector2.ZERO

	if is_moving:
		facing_left = dir.x < 0.0

		if dir.y < 0.0:
			facing = "back-right" if dir.x != 0.0 else "back"
		elif dir.y > 0.0:
			facing = "front-right" if dir.x != 0.0 else "front"
		else:
			facing = "right"

	var prefix := "walk-" if is_moving else "idle-"
	animated_sprite.flip_h = facing_left
	animated_sprite.play(prefix + facing)
	animated_sprite.speed_scale = maxf(1.0, self.linear_velocity.length() / 50.0)
