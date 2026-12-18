@tool
extends InteractibleBody
class_name NPC

const LOG_NPC_THINKING := true

@export var npc_id := -1
@export var nav_agent: NavigationAgent2D
@export var state_machine: NPCStateMachine
var memory: NPCMemory
var _last_direction := Vector2.DOWN


func _ready() -> void:
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_instance_valid(animated_sprite):
		return
	animated_sprite.animation_changed.connect(_sync_sprite_shader)
	animated_sprite.frame_changed.connect(_sync_sprite_shader)


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_sync_animation(linear_velocity)
	super(delta)


func _sync_animation(velocity: Vector2) -> void:
	var animated_sprite := sprite as AnimatedSprite2D
	if not is_instance_valid(animated_sprite):
		return

	var moving := velocity.length_squared() >= 0.25
	if moving:
		_last_direction = velocity.normalized()

	var angle := absf(_last_direction.angle_to(Vector2.DOWN))
	var facing: String
	if angle < PI / 8.0:
		facing = "front"
	elif angle < 3.0 * PI / 8.0:
		facing = "front-right"
	elif angle < 5.0 * PI / 8.0:
		facing = "right"
	elif angle < 7.0 * PI / 8.0:
		facing = "back-right"
	else:
		facing = "back"

	animated_sprite.flip_h = facing.ends_with("right") and _last_direction.x < 0.0
	var animation_name := StringName(("walk-" if moving else "idle-") + facing)
	if animated_sprite.animation != animation_name or not animated_sprite.is_playing():
		animated_sprite.play(animation_name)
	animated_sprite.speed_scale = maxf(1.0, self.linear_velocity.length() / 50.0)


func initialize_npc(mem: NPCMemory) -> void:
	if mem == null:
		push_warning("No registered NPC memory for character id")
		return
	if state_machine == null:
		push_error("NPC %s is missing it's state machine" % self.name)
		return
	memory = mem
	log_thinking("Ready to choose a task.")
	state_machine.initialize_state_machine(mem)


func log_thinking(message: String) -> void:
	if LOG_NPC_THINKING and OS.is_debug_build() and not Engine.is_editor_hint():
		print("[NPC %s | %s] %s" % [npc_id, name, message])


func interact() -> void:
	super()
	var balloon = Global.start_npc_dialogue(npc_id, Global.SMALL_TALK_DIALOG)
	if balloon == null:
		return
	state_machine.hold_movement()
	balloon.dialogue_ended.connect(
		func(res: DialogueResource) -> void: state_machine.resume_movement()
	)
